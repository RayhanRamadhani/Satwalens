import 'dart:io';
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

/// ML Kit dipakai hanya untuk kotak + trackingId (classifyObjects: false).
/// Jenis hewan ditentukan oleh MobileNetV3.
class AnimalDetector {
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

  Future<List<DetectedObject>> detectFrame(InputImage input) =>
      _stream.processImage(input);

  Future<List<DetectedObject>> detectFile(String path) =>
      _single.processImage(InputImage.fromFilePath(path));

  InputImage? toInputImage(CameraImage f, int rotationDeg) {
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
