import 'dart:ui' show Rect, Size;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;

import '../../../../core/config.dart';
import '../../../../core/image_utils.dart';
import '../../data/animal_classifier.dart';
import '../../data/animal_detector.dart';
import '../../data/animal_info_repository.dart';
import '../../domain/detection.dart';

sealed class LiveScanEvent {
  const LiveScanEvent();
}

final class FrameReceived extends LiveScanEvent {
  const FrameReceived(this.frame, this.rotationDeg);
  final CameraImage frame;
  final int rotationDeg;
}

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
  _Track(this.id, this.firstSeen);
  final int id;
  final DateTime firstSeen;
  DateTime lastAttempt = DateTime.fromMillisecondsSinceEpoch(0);
  final List<List<double>> probs = [];
  int attempts = 0;
  String? label;
  double? confidence;
  bool failed = false;
}

class LiveScanBloc extends Bloc<LiveScanEvent, LiveScanState> {
  LiveScanBloc(this._detector, this._classifier, this._info)
      : super(const LiveScanState()) {
    on<FrameReceived>(_onFrame, transformer: droppable());
  }

  final AnimalDetector _detector;
  final AnimalClassifier _classifier;
  final AnimalInfoRepository _info;
  final Map<int, _Track> _tracks = {};

  Future<void> _onFrame(FrameReceived e, Emitter<LiveScanState> emit) async {
    final sw = Stopwatch()..start();
    try {
      final input = _detector.toInputImage(e.frame, e.rotationDeg);
      if (input == null) {
        emit(const LiveScanState(error: 'Format frame kamera tidak didukung'));
        return;
      }
      final objects = await _detector.detectFrame(input);

      final swap = e.rotationDeg % 180 != 0;
      final w = e.frame.width.toDouble();
      final h = e.frame.height.toDouble();
      final upright = swap ? Size(h, w) : Size(w, h);

      final now = DateTime.now();
      final seen = <int>{};
      final boxes = <int, Rect>{};
      img.Image? raw;
      var classifiedThisFrame = false;
      var n = 0;

      for (final o in objects) {
        n++;
        final id = o.trackingId ?? -n;
        seen.add(id);
        final t = _tracks.putIfAbsent(id, () => _Track(id, now));
        boxes[id] = o.boundingBox;

        final canTry = !classifiedThisFrame &&
            t.label == null &&
            !t.failed &&
            now.difference(t.firstSeen) >= AppConfig.stableDuration &&
            now.difference(t.lastAttempt) >= AppConfig.attemptGap;
        if (!canTry) continue;

        raw ??= cameraImageToImage(e.frame);
        if (raw == null) continue;
        final crop = cropUpright(raw, e.rotationDeg, o.boundingBox);
        if (crop == null) continue;

        classifiedThisFrame = true;
        t.lastAttempt = now;
        t.attempts++;
        t.probs.add(_classifier.classify(crop));

        // Rata-ratakan probabilitas semua crop pada track yang sama (proposal 4.3 poin 5).
        final avg = List<double>.filled(t.probs.first.length, 0);
        for (final p in t.probs) {
          for (var i = 0; i < p.length; i++) {
            avg[i] += p[i] / t.probs.length;
          }
        }
        final top = _classifier.top(avg);
        if (top.confidence >= AppConfig.confidenceThreshold) {
          t.label = top.label;
          t.confidence = top.confidence;
        } else if (t.attempts >= AppConfig.maxAttemptsPerTrack) {
          t.failed = true;
        }
      }

      _tracks.removeWhere((id, _) => !seen.contains(id));

      final detections = <Detection>[
        for (final entry in boxes.entries)
          _toDetection(_tracks[entry.key]!, entry.value),
      ];
      emit(LiveScanState(
        detections: detections,
        imageSize: upright,
        frameMs: sw.elapsedMilliseconds,
      ));
    } catch (err, st) {
      debugPrint('[SatwaLens] frame error: $err\n$st');
      emit(LiveScanState(error: '$err'));
    }
  }

  Detection _toDetection(_Track t, Rect box) {
    final status = t.label != null
        ? DetectionStatus.recognized
        : (t.failed ? DetectionStatus.notRecognized : DetectionStatus.detecting);
    return Detection(
      id: t.id,
      box: box,
      status: status,
      rawLabel: t.label,
      confidence: t.confidence,
      info: t.label == null ? null : _info.lookup(t.label!),
    );
  }
}
