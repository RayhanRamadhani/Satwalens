import 'dart:io';
import 'dart:ui' show Rect, Size;

import 'package:camera/camera.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

/// Kotak hasil deteksi ML Kit. Koordinat mengikuti gambar tegak (upright).
class DetectedBox {
  const DetectedBox({required this.box, this.trackingId});

  final Rect box;
  final int? trackingId;
}

abstract class FrameDetector {
  Future<List<DetectedBox>> detectFrame(CameraImage frame, int rotationDeg);
}

/// ML Kit dipakai hanya untuk kotak + trackingId (classifyObjects: false).
/// Jenis hewan ditentukan oleh backend FastAPI.
class AnimalDetector implements FrameDetector {
  final ObjectDetector _stream = ObjectDetector(
    options: ObjectDetectorOptions(
      mode: DetectionMode.stream,
      classifyObjects: false,
      multipleObjects: true,
    ),
  );

  final ObjectDetector _single = ObjectDetector(
    options: ObjectDetectorOptions(
      mode: DetectionMode.single,
      classifyObjects: false,
      multipleObjects: true,
    ),
  );

  @override
  Future<List<DetectedBox>> detectFrame(
    CameraImage frame,
    int rotationDeg,
  ) async {
    final input = _toInputImage(frame, rotationDeg);
    if (input == null) return const [];
    final objects = await _stream.processImage(input);
    return [
      for (final o in objects)
        DetectedBox(box: o.boundingBox, trackingId: o.trackingId),
    ];
  }

  Future<List<DetectedBox>> detectFile(String path) async {
    final objects =
        await _single.processImage(InputImage.fromFilePath(path));
    return [
      for (final o in objects)
        DetectedBox(box: o.boundingBox, trackingId: o.trackingId),
    ];
  }

  InputImage? _toInputImage(CameraImage f, int rotationDeg) {
    final rotation = InputImageRotationValue.fromRawValue(rotationDeg);
    final format = InputImageFormatValue.fromRawValue(f.format.raw);
    if (rotation == null || format == null) return null;
    if (Platform.isAndroid && format != InputImageFormat.nv21) return null;
    if (Platform.isIOS && format != InputImageFormat.bgra8888) return null;
    if (f.planes.length != 1) return null;
    final plane = f.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(f.width.toDouble(), f.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> dispose() async {
    await _stream.close();
    await _single.close();
  }
}
