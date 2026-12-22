import 'dart:isolate';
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

/// Crop di koordinat sensor lebih dulu, baru putar crop kecilnya.
/// Jauh lebih murah daripada merotasi seluruh frame setiap kali klasifikasi.
img.Image? cropUpright(img.Image raw, int rotationDeg, Rect box,
    {double margin = 0.1}) {
  final rot = ((rotationDeg % 360) + 360) % 360;
  final sensorBox = _uprightBoxToSensor(
      raw.width.toDouble(), raw.height.toDouble(), rot, box);
  final crop = cropRect(raw, sensorBox, margin: margin);
  if (crop == null) return null;
  return rot == 0 ? crop : img.copyRotate(crop, angle: rot);
}

/// Petakan kotak di gambar tegak (hasil rotasi) kembali ke koordinat sensor.
/// Arah rotasi mengikuti `img.copyRotate` (sudut positif = searah jarum jam).
Rect _uprightBoxToSensor(double w, double h, int rot, Rect b) {
  switch (rot) {
    case 90:
      return Rect.fromLTRB(b.top, h - b.right, b.bottom, h - b.left);
    case 180:
      return Rect.fromLTRB(w - b.right, h - b.bottom, w - b.left, h - b.top);
    case 270:
      return Rect.fromLTRB(w - b.bottom, b.left, w - b.top, b.right);
    default:
      return b;
  }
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

/// Crop + resize + encode JPEG di isolate terpisah agar UI thread tidak
/// terblokir. Dipakai LiveScanBloc sebelum mengunggah ke `/predict`.
Future<Uint8List?> encodeCameraCrop(
  CameraImage frame,
  int rotationDeg,
  Rect box,
) {
  final plane = frame.planes.first;
  final bytes = Uint8List.fromList(plane.bytes);
  final width = frame.width;
  final height = frame.height;
  final bytesPerRow = plane.bytesPerRow;
  final nv21 = frame.format.group == ImageFormatGroup.nv21;
  final coords = [box.left, box.top, box.right, box.bottom];

  return Isolate.run(
    () => _encodeCrop(
      bytes: bytes,
      width: width,
      height: height,
      bytesPerRow: bytesPerRow,
      nv21: nv21,
      rotationDeg: rotationDeg,
      coords: coords,
    ),
  );
}

Uint8List? _encodeCrop({
  required Uint8List bytes,
  required int width,
  required int height,
  required int bytesPerRow,
  required bool nv21,
  required int rotationDeg,
  required List<double> coords,
}) {
  final raw = nv21
      ? _nv21ToImage(bytes, width, height)
      : img.Image.fromBytes(
          width: width,
          height: height,
          bytes: Uint8List.fromList(bytes).buffer,
          rowStride: bytesPerRow,
          numChannels: 4,
          order: img.ChannelOrder.bgra,
        );

  final box = Rect.fromLTRB(coords[0], coords[1], coords[2], coords[3]);
  var crop = cropUpright(raw, rotationDeg, box, margin: 0.05);
  if (crop == null) return null;

  if (crop.width > AppConfig.uploadLongSide ||
      crop.height > AppConfig.uploadLongSide) {
    crop = crop.width >= crop.height
        ? img.copyResize(crop, width: AppConfig.uploadLongSide)
        : img.copyResize(crop, height: AppConfig.uploadLongSide);
  }
  return Uint8List.fromList(
    img.encodeJpg(crop, quality: AppConfig.uploadJpegQuality),
  );
}
