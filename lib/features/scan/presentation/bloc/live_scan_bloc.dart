import 'dart:async';
import 'dart:ui' show Rect, Size;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config.dart';
import '../../../../core/image_utils.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../data/animal_detector.dart';
import '../../data/scan_remote_data_source.dart';
import '../../domain/animal_info.dart';
import '../../domain/detection.dart';
import '../../domain/prediction.dart';

sealed class LiveScanEvent {
  const LiveScanEvent();
}

final class FrameReceived extends LiveScanEvent {
  const FrameReceived(this.frame, this.rotationDeg);

  final CameraImage frame;
  final int rotationDeg;
}

final class _UploadFinished extends LiveScanEvent {
  const _UploadFinished(
    this.trackId,
    this.response, {
    this.error,
    this.unauthorized = false,
  });

  final int trackId;
  final PredictionResponse? response;
  final String? error;
  final bool unauthorized;
}

class CropInput {
  const CropInput({
    required this.frame,
    required this.rotationDeg,
    required this.box,
  });

  final CameraImage frame;
  final int rotationDeg;
  final Rect box;
}

typedef CropEncoder = Future<Uint8List?> Function(CropInput input);

class LiveScanState extends Equatable {
  const LiveScanState({
    this.detections = const [],
    this.imageSize = Size.zero,
    this.frameMs = 0,
    this.error,
  });

  final List<Detection> detections;
  final Size imageSize; // ukuran gambar tegak
  final int frameMs; // waktu proses satu frame (untuk testing FPS)
  final String? error;

  @override
  List<Object?> get props => [detections, imageSize, frameMs, error];
}

class _Track {
  _Track(this.id, this.firstSeen, this.lastBox, this.trackingId)
      : lastSeen = firstSeen;

  final int id;
  final DateTime firstSeen;
  DateTime lastSeen;
  Rect lastBox;
  int? trackingId;

  DateTime lastAttempt = DateTime.fromMillisecondsSinceEpoch(0);
  int uploadAttempts = 0;
  int failedRetries = 0;

  bool uploading = false;
  bool failed = false;
  bool notRecognized = false;
  bool permanentlyFailed = false;

  String? label;
  double? confidence;
  AnimalInfo? info;
  CancelToken? cancelToken;
}

class LiveScanBloc extends Bloc<LiveScanEvent, LiveScanState> {
  LiveScanBloc(
    this._detector,
    this._scan,
    this._settings, {
    CropEncoder? cropEncoder,
    Duration stableDuration = AppConfig.stableDuration,
  })  : _cropEncoder = cropEncoder ??
            ((input) => encodeCameraCrop(
                  input.frame,
                  input.rotationDeg,
                  input.box,
                )),
        _stableDuration = stableDuration,
        super(const LiveScanState()) {
    on<FrameReceived>(_onFrame, transformer: droppable());
    on<_UploadFinished>(_onUploadFinished);
  }

  final FrameDetector _detector;
  final ScanPredictor _scan;
  final SettingsRepository _settings;
  final CropEncoder _cropEncoder;
  final Duration _stableDuration;

  final Map<int, _Track> _tracks = {};
  final List<Future<void> Function()> _pendingUploads = [];
  int _nextId = 1;
  int _activeUploads = 0;
  Size _lastImageSize = Size.zero;

  Future<void> _onFrame(
    FrameReceived e,
    Emitter<LiveScanState> emit,
  ) async {
    final sw = Stopwatch()..start();
    try {
      final objects = await _detector.detectFrame(e.frame, e.rotationDeg);

      final swap = e.rotationDeg % 180 != 0;
      final w = e.frame.width.toDouble();
      final h = e.frame.height.toDouble();
      _lastImageSize = swap ? Size(h, w) : Size(w, h);

      final now = DateTime.now();
      final touched = <_Track>{};

      for (final o in objects) {
        final track = _resolveTrack(o, touched);
        touched.add(track);
        track.lastSeen = now;
        track.lastBox = o.box;
        track.trackingId = o.trackingId;

        if (track.label != null) continue;

        final canTry = !track.uploading &&
            !track.permanentlyFailed &&
            track.label == null &&
            track.uploadAttempts < AppConfig.maxUnsureAttempts &&
            now.difference(track.firstSeen) >= _stableDuration &&
            now.difference(track.lastAttempt) >= AppConfig.attemptGap &&
            (!track.failed ||
                now.difference(track.lastAttempt) >= AppConfig.retryGap);
        if (!canTry) continue;
        if (!_settings.isConfigured) continue;

        track.failed = false;
        track.notRecognized = false;
        track.uploading = true;
        track.uploadAttempts++;
        track.lastAttempt = now;

        _enqueueUpload(
          track,
          CropInput(frame: e.frame, rotationDeg: e.rotationDeg, box: o.box),
        );
      }

      // Batalkan upload yang track-nya sudah lama hilang.
      for (final t in _tracks.values) {
        if (t.uploading &&
            !touched.contains(t) &&
            now.difference(t.lastSeen) > AppConfig.uploadCancelGrace) {
          _cancel(t);
        }
      }

      _tracks.removeWhere((_, t) {
        final gone = !touched.contains(t) &&
            now.difference(t.lastSeen) > AppConfig.trackGrace;
        if (gone) _cancel(t);
        return gone;
      });

      emit(LiveScanState(
        detections: _detections(),
        imageSize: _lastImageSize,
        frameMs: sw.elapsedMilliseconds,
      ));
    } catch (err, st) {
      debugPrint('[SatwaLens] frame error: $err\n$st');
      emit(LiveScanState(
        detections: _detections(),
        imageSize: _lastImageSize,
        error: 'Gagal memproses frame. Coba lagi.',
      ));
    }
  }

  _Track _resolveTrack(DetectedBox o, Set<_Track> touched) {
    if (o.trackingId != null) {
      for (final t in _tracks.values) {
        if (!touched.contains(t) && t.trackingId == o.trackingId) return t;
      }
    }

    _Track? best;
    var bestIou = AppConfig.reassocIou;
    for (final t in _tracks.values) {
      if (touched.contains(t)) continue;
      final iou = _iou(t.lastBox, o.box);
      if (iou > bestIou) {
        bestIou = iou;
        best = t;
      }
    }
    if (best != null) return best;

    final track = _Track(_nextId++, DateTime.now(), o.box, o.trackingId);
    _tracks[track.id] = track;
    return track;
  }

  void _enqueueUpload(_Track track, CropInput input) {
    _pendingUploads.add(() => _performUpload(track, input));
    _drainQueue();
  }

  void _drainQueue() {
    while (_activeUploads < AppConfig.maxConcurrentUploads &&
        _pendingUploads.isNotEmpty) {
      final task = _pendingUploads.removeAt(0);
      _activeUploads++;
      unawaited(
        task().whenComplete(() {
          _activeUploads--;
          _drainQueue();
        }),
      );
    }
  }

  Future<void> _performUpload(_Track track, CropInput input) async {
    Uint8List? bytes;
    try {
      bytes = await _cropEncoder(input);
    } catch (_) {
      bytes = null;
    }

    if (isClosed) return;
    if (bytes == null || bytes.isEmpty) {
      add(_UploadFinished(track.id, null, error: 'Crop gagal'));
      return;
    }

    final cancelToken = CancelToken();
    track.cancelToken = cancelToken;
    try {
      final response = await _scan.predict(
        bytes,
        useYolo: false,
        fallback: true,
        cancelToken: cancelToken,
      );
      if (!isClosed) add(_UploadFinished(track.id, response));
    } on DioException catch (e) {
      if (!isClosed && e.type != DioExceptionType.cancel) {
        add(_UploadFinished(track.id, null, error: 'Gagal mengunggah. Coba lagi.'));
      }
    } on ApiException catch (e) {
      if (!isClosed) {
        add(_UploadFinished(
          track.id,
          null,
          error: e.message,
          unauthorized: e.unauthorized,
        ));
      }
    } catch (_) {
      if (!isClosed) {
        add(_UploadFinished(track.id, null, error: 'Gagal mengunggah. Coba lagi.'));
      }
    }
  }

  void _onUploadFinished(
    _UploadFinished e,
    Emitter<LiveScanState> emit,
  ) {
    final track = _tracks[e.trackId];
    if (track == null) return;
    track.uploading = false;
    track.cancelToken = null;

    if (e.error != null) {
      track.failed = true;
      track.failedRetries++;
      if (track.failedRetries >= 2) track.permanentlyFailed = true;
    } else {
      final best = e.response?.bestResult;
      if (best == null) {
        track.notRecognized = true;
      } else {
        track.confidence = best.confidence;
        if (best.isYakin && best.info != null) {
          track.label = best.label;
          track.info = best.info;
          track.failed = false;
          track.notRecognized = false;
        } else {
          track.label = null;
          track.info = null;
          track.notRecognized = true;
        }
      }
    }

    emit(LiveScanState(
      detections: _detections(),
      imageSize: _lastImageSize,
      frameMs: state.frameMs,
    ));
  }

  void _cancel(_Track track) {
    final token = track.cancelToken;
    track.cancelToken = null;
    if (token != null && !token.isCancelled) token.cancel();
  }

  List<Detection> _detections() => [
        for (final t in _tracks.values) _toDetection(t, t.lastBox),
      ];

  Detection _toDetection(_Track t, Rect box) {
    final DetectionStatus status;
    if (t.label != null) {
      status = DetectionStatus.recognized;
    } else if (t.uploading) {
      status = DetectionStatus.uploading;
    } else if (t.failed && t.permanentlyFailed) {
      status = DetectionStatus.failed;
    } else if (t.notRecognized) {
      status = DetectionStatus.notRecognized;
    } else if (t.failed) {
      status = DetectionStatus.failed;
    } else {
      status = DetectionStatus.detecting;
    }

    return Detection(
      id: t.id,
      box: box,
      status: status,
      rawLabel: t.label,
      confidence: t.confidence,
      info: t.info,
      trackingId: t.trackingId,
    );
  }

  double _iou(Rect a, Rect b) {
    final inter = a.intersect(b);
    if (inter.width <= 0 || inter.height <= 0) return 0;
    final interArea = inter.width * inter.height;
    final union = a.width * a.height + b.width * b.height - interArea;
    return union <= 0 ? 0 : interArea / union;
  }

  @override
  Future<void> close() async {
    for (final t in _tracks.values) {
      _cancel(t);
    }
    _pendingUploads.clear();
    return super.close();
  }
}
