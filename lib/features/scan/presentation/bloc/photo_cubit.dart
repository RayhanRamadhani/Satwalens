import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Rect, Size;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../../core/config.dart';
import '../../../../core/image_utils.dart';
import '../../data/animal_classifier.dart';
import '../../data/animal_detector.dart';
import '../../data/animal_info_repository.dart';
import '../../domain/detection.dart';

class PhotoState extends Equatable {
  const PhotoState({
    this.loading = false,
    this.imagePath,
    this.imageSize = Size.zero,
    this.detections = const [],
    this.message,
  });

  final bool loading;
  final String? imagePath;
  final Size imageSize;
  final List<Detection> detections;
  final String? message;

  @override
  List<Object?> get props =>
      [loading, imagePath, imageSize, detections, message];
}

/// Jalankan di isolate: decode, luruskan EXIF, kecilkan, encode ulang.
Future<(Uint8List, int, int)> _normalize(String path) => Isolate.run(() {
      final bytes = File(path).readAsBytesSync();
      var im = img.decodeImage(bytes);
      if (im == null) throw Exception('Gagal membaca gambar');
      im = img.bakeOrientation(im);
      if (im.width > 1280 || im.height > 1280) {
        im = im.width >= im.height
            ? img.copyResize(im, width: 1280)
            : img.copyResize(im, height: 1280);
      }
      return (Uint8List.fromList(img.encodeJpg(im, quality: 90)), im.width, im.height);
    });

class PhotoCubit extends Cubit<PhotoState> {
  PhotoCubit(this._detector, this._classifier, this._info)
      : super(const PhotoState());

  final AnimalDetector _detector;
  final AnimalClassifier _classifier;
  final AnimalInfoRepository _info;
  final _picker = ImagePicker();

  Future<void> pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source);
    if (x == null) return;
    await processFile(x.path);
  }

  void reset() => emit(const PhotoState());

  Future<void> processFile(String path) async {
    emit(const PhotoState(loading: true));
    try {
      final (bytes, w, h) = await _normalize(path);
      final file = File(
          '${Directory.systemTemp.path}/satwalens_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);

      final objects = await _detector.detectFile(file.path);
      final full = img.decodeJpg(bytes)!;

      final result = <Detection>[];
      var i = 0;
      for (final o in objects.take(6)) {
        i++;
        final crop = cropRect(full, o.boundingBox);
        if (crop == null) continue;
        result.add(_classify(i, o.boundingBox, crop));
      }
      // Cadangan (proposal 4.3 poin 2): tidak ada kotak -> klasifikasi seluruh gambar.
      if (result.isEmpty) {
        result.add(_classify(
            0, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), full));
      }

      emit(PhotoState(
        imagePath: file.path,
        imageSize: Size(w.toDouble(), h.toDouble()),
        detections: result,
        message: objects.isEmpty
            ? 'Tidak ada objek terdeteksi, seluruh gambar diklasifikasi.'
            : null,
      ));
    } catch (e, st) {
      debugPrint('[SatwaLens] photo error: $e\n$st');
      emit(PhotoState(message: 'Gagal memproses foto: $e'));
    }
  }

  Detection _classify(int id, Rect box, img.Image crop) {
    final top = _classifier.top(_classifier.classify(crop));
    final ok = top.confidence >= AppConfig.confidenceThreshold;
    return Detection(
      id: id,
      box: box,
      status: ok ? DetectionStatus.recognized : DetectionStatus.notRecognized,
      rawLabel: ok ? top.label : null,
      confidence: top.confidence,
      info: ok ? _info.lookup(top.label) : null,
    );
  }
}
