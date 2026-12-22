import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Size;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../data/scan_remote_data_source.dart';
import '../../domain/detection.dart';
import '../../domain/detection_dedupe.dart';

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
      return (
        Uint8List.fromList(img.encodeJpg(im, quality: 90)),
        im.width,
        im.height,
      );
    });

class PhotoCubit extends Cubit<PhotoState> {
  PhotoCubit(this._scan, this._settings) : super(const PhotoState());

  final ScanPredictor _scan;
  final SettingsRepository _settings;
  final _picker = ImagePicker();

  Future<void> pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source);
    if (x == null) return;
    await processFile(x.path);
  }

  void reset() => emit(const PhotoState());

  Future<void> processFile(String path) async {
    if (!_settings.isConfigured) {
      emit(const PhotoState(
        message: 'Server belum diatur. Ketuk pengaturan untuk mengisi domain.',
      ));
      return;
    }

    emit(const PhotoState(loading: true));
    try {
      final (bytes, w, h) = await _normalize(path);
      final file = File(
        '${Directory.systemTemp.path}/satwalens_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes(bytes);

      final response = await _scan.predict(
        bytes,
        useYolo: true,
        fallback: true,
      );

      final deduped = dedupePredictionResults(response.results);
      final detections = <Detection>[
        for (var i = 0; i < deduped.length; i++)
          Detection(
            id: i + 1,
            box: deduped[i].bbox,
            status: deduped[i].isYakin && deduped[i].info != null
                ? DetectionStatus.recognized
                : DetectionStatus.notRecognized,
            rawLabel: deduped[i].label,
            confidence: deduped[i].confidence,
            info: deduped[i].info,
          ),
      ];

      final hasUnsure = detections.any(
        (d) => d.status == DetectionStatus.notRecognized,
      );
      String? message;
      if (detections.isEmpty) {
        message = response.pesan ??
            'Tidak ada hewan yang terdeteksi. Coba foto lain.';
      } else if (hasUnsure) {
        message = 'Sebagian hasil belum yakin. Coba foto dari sudut lain.';
      }

      emit(PhotoState(
        imagePath: file.path,
        imageSize: Size(w.toDouble(), h.toDouble()),
        detections: detections,
        message: message,
      ));
    } on ApiException catch (e) {
      emit(PhotoState(message: e.message));
    } catch (e, st) {
      debugPrint('[SatwaLens] photo error: $e\n$st');
      emit(const PhotoState(
        message: 'Gagal memproses foto. Coba pilih gambar lain.',
      ));
    }
  }
}
