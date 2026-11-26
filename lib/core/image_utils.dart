import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

import 'config.dart';

/// Ubah frame kamera (NV21 di Android, BGRA di iOS) menjadi img.Image (orientasi sensor, belum diputar).
/// Mahal (~puluhan-ratusan ms), jadi hanya dipanggil saat butuh crop untuk klasifikasi.
img.Image? cameraImageToImage(CameraImage frame) {
  final plane = frame.planes.first;
  switch (frame.format.group) {
    case ImageFormatGroup.nv21:
      return _nv21ToImage(plane.bytes, frame.width, frame.height);
    case ImageFormatGroup.bgra8888:
      return img.Image.fromBytes(
        width: frame.width,
        height: frame.height,
        bytes: Uint8List.fromList(plane.bytes).buffer,
        rowStride: plane.bytesPerRow,
        numChannels: 4,
        order: img.ChannelOrder.bgra,
      );
    default:
      return null;
  }
}

img.Image _nv21ToImage(Uint8List d, int w, int h) {
  final out = img.Image(width: w, height: h);
  final frameSize = w * h;
  for (var y = 0; y < h; y++) {
    final uvRow = frameSize + (y >> 1) * w;
    for (var x = 0; x < w; x++) {
      final yy = d[y * w + x];
      final uv = uvRow + (x & ~1);
      final v = d[uv] - 128;
      final u = d[uv + 1] - 128;
      out.setPixelRgb(
        x,
        y,
        _clamp(yy + 1.370705 * v),
        _clamp(yy - 0.337633 * u - 0.698001 * v),
        _clamp(yy + 1.732446 * u),
      );
    }
  }
  return out;
}

int _clamp(double v) => v < 0 ? 0 : (v > 255 ? 255 : v.round());

/// Putar frame sensor ke orientasi tegak, lalu crop sesuai kotak ML Kit.
img.Image? cropUpright(img.Image raw, int rotationDeg, Rect box,
    {double margin = 0.1}) {
  final upright =
      rotationDeg == 0 ? raw : img.copyRotate(raw, angle: rotationDeg);
  return cropRect(upright, box, margin: margin);
}

/// Crop dengan margin; null bila terlalu kecil.
img.Image? cropRect(img.Image upright, Rect box, {double margin = 0.1}) {
  final mx = box.width * margin;
  final my = box.height * margin;
  final l = (box.left - mx).clamp(0.0, upright.width - 1.0).toInt();
  final t = (box.top - my).clamp(0.0, upright.height - 1.0).toInt();
  final r = (box.right + mx).clamp(1.0, upright.width.toDouble()).toInt();
  final b = (box.bottom + my).clamp(1.0, upright.height.toDouble()).toInt();
  final w = r - l;
  final h = b - t;
  if (w < AppConfig.minCropSide || h < AppConfig.minCropSide) return null;
  return img.copyCrop(upright, x: l, y: t, width: w, height: h);
}
