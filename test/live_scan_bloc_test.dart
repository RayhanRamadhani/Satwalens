import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:bloc_test/bloc_test.dart';
import 'package:camera/camera.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart'
    as platform;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/core/settings/settings_repository.dart';
import 'package:satwalens/features/scan/data/animal_detector.dart';
import 'package:satwalens/features/scan/data/scan_remote_data_source.dart';
import 'package:satwalens/features/scan/domain/detection.dart';
import 'package:satwalens/features/scan/domain/prediction.dart';
import 'package:satwalens/features/scan/presentation/bloc/live_scan_bloc.dart';

class _FakeDetector implements FrameDetector {
  int calls = 0;

  @override
  Future<List<DetectedBox>> detectFrame(
    CameraImage frame,
    int rotationDeg,
  ) async {
    calls++;
    return const [
      DetectedBox(box: Rect.fromLTWH(10, 10, 100, 100), trackingId: 7),
    ];
  }
}

class _FakeScan implements ScanPredictor {
  int calls = 0;
  final completer = Completer<PredictionResponse>();

  @override
  Future<PredictionResponse> predict(
    List<int> bytes, {
    bool useYolo = true,
    bool fallback = true,
    bool includeProbs = false,
    CancelToken? cancelToken,
  }) {
    calls++;
    return completer.future;
  }
}

CameraImage _frame() {
  return CameraImage.fromPlatformInterface(
    platform.CameraImageData(
      format: const platform.CameraImageFormat(
        platform.ImageFormatGroup.nv21,
        raw: 17,
      ),
      planes: [
        platform.CameraImagePlane(
          bytes: Uint8List(16),
          bytesPerRow: 4,
        ),
      ],
      width: 4,
      height: 4,
    ),
  );
}

PredictionResponse _singleResponse() {
  final raw = File('test/fixtures/predict_single.json').readAsStringSync();
  return PredictionResponse.fromJson(
    jsonDecode(raw) as Map<String, dynamic>,
  );
}

void main() {
  late _FakeDetector detector;
  late _FakeScan scan;

  blocTest<LiveScanBloc, LiveScanState>(
    'upload yang masih berjalan tidak memblokir frame berikutnya dan hanya '
    'satu upload per track',
    build: () {
      detector = _FakeDetector();
      scan = _FakeScan();
      return LiveScanBloc(
        detector,
        scan,
        SettingsRepository.memory(baseUrl: 'https://contoh.com'),
        cropEncoder: (_) async => Uint8List.fromList([1, 2, 3]),
        stableDuration: Duration.zero,
      );
    },
    act: (bloc) async {
      for (var i = 0; i < 3; i++) {
        bloc.add(FrameReceived(_frame(), 90));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }

      // Frame tetap diproses walau upload belum selesai.
      expect(detector.calls, greaterThanOrEqualTo(3));
      expect(bloc.state.detections, isNotEmpty);
      expect(bloc.state.detections.single.status, DetectionStatus.uploading);

      // Satu track tidak boleh memicu upload kedua saat upload masih jalan.
      expect(scan.calls, 1);

      scan.completer.complete(_singleResponse());
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(bloc.state.detections.single.status, DetectionStatus.recognized);
      expect(bloc.state.detections.single.info?.nameId, 'Ayam');
    },
    expect: () => isNotEmpty,
  );
}
