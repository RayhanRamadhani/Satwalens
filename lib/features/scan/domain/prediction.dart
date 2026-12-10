import 'dart:ui' show Rect;

import 'animal_info.dart';

class Kualitas {
  const Kualitas({
    this.ukuran = const [],
    this.ketajaman = 0,
    this.kecerahan = 0,
    this.masalah = const [],
  });

  final List<int> ukuran;
  final double ketajaman;
  final double kecerahan;
  final List<String> masalah;

  factory Kualitas.fromJson(Map<String, dynamic> j) => Kualitas(
        ukuran: ((j['ukuran'] as List<dynamic>?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        ketajaman: ((j['ketajaman'] as num?) ?? 0).toDouble(),
        kecerahan: ((j['kecerahan'] as num?) ?? 0).toDouble(),
        masalah: ((j['masalah'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class TopPrediction {
  const TopPrediction({required this.label, required this.confidence});

  final String label;
  final double confidence;

  factory TopPrediction.fromJson(Map<String, dynamic> j) => TopPrediction(
        label: (j['label'] ?? '') as String,
        confidence: ((j['confidence'] as num?) ?? 0).toDouble(),
      );
}

class PredictionResult {
  const PredictionResult({
    required this.bbox,
    required this.detConf,
    required this.detSource,
    required this.detClass,
    required this.kualitas,
    required this.top3,
    required this.label,
    required this.confidence,
    required this.status,
    this.pesan,
    this.info,
  });

  final Rect bbox;
  final double detConf;
  final String detSource;
  final String detClass;
  final Kualitas kualitas;
  final List<TopPrediction> top3;
  final String label;
  final double confidence;

  /// "yakin" atau "tidak_yakin" — aturan ambang sepenuhnya di server.
  final String status;
  final String? pesan;
  final AnimalInfo? info;

  bool get isYakin => status == 'yakin';

  factory PredictionResult.fromJson(Map<String, dynamic> j) {
    final rawBox = (j['bbox'] as List<dynamic>?) ?? const [0, 0, 0, 0];
    final box = rawBox.length >= 4
        ? Rect.fromLTRB(
            (rawBox[0] as num).toDouble(),
            (rawBox[1] as num).toDouble(),
            (rawBox[2] as num).toDouble(),
            (rawBox[3] as num).toDouble(),
          )
        : Rect.zero;

    final label = (j['label'] ?? '') as String;
    final infoRaw = j['info'];
    return PredictionResult(
      bbox: box,
      detConf: ((j['det_conf'] as num?) ?? 0).toDouble(),
      detSource: (j['det_source'] ?? '') as String,
      detClass: (j['det_class'] ?? '') as String,
      kualitas: j['kualitas'] is Map<String, dynamic>
          ? Kualitas.fromJson(j['kualitas'] as Map<String, dynamic>)
          : const Kualitas(),
      top3: ((j['top3'] as List<dynamic>?) ?? const [])
          .map((e) => TopPrediction.fromJson(e as Map<String, dynamic>))
          .toList(),
      label: label,
      confidence: ((j['confidence'] as num?) ?? 0).toDouble(),
      status: (j['status'] ?? 'tidak_yakin') as String,
      pesan: j['pesan'] as String?,
      info: infoRaw is Map<String, dynamic>
          ? AnimalInfo.fromApiJson(label, infoRaw)
          : null,
    );
  }
}

class PredictionResponse {
  const PredictionResponse({
    required this.imageWidth,
    required this.imageHeight,
    required this.yoloUsed,
    required this.threshold,
    required this.detected,
    required this.results,
    required this.inferenceMs,
    this.pesan,
  });

  final int imageWidth;
  final int imageHeight;
  final bool yoloUsed;
  final double threshold;
  final int detected;
  final String? pesan;
  final List<PredictionResult> results;
  final int inferenceMs;

  factory PredictionResponse.fromJson(Map<String, dynamic> j) {
    final image = j['image'];
    final resultsRaw = (j['results'] as List<dynamic>?) ?? const [];
    return PredictionResponse(
      imageWidth: image is Map<String, dynamic>
          ? ((image['width'] as num?) ?? 0).toInt()
          : 0,
      imageHeight: image is Map<String, dynamic>
          ? ((image['height'] as num?) ?? 0).toInt()
          : 0,
      yoloUsed: (j['yolo_used'] as bool?) ?? false,
      threshold: ((j['threshold'] as num?) ?? 0).toDouble(),
      detected: ((j['detected'] as num?) ?? 0).toInt(),
      pesan: j['pesan'] as String?,
      results: resultsRaw
          .map((e) => PredictionResult.fromJson(e as Map<String, dynamic>))
          .toList(),
      inferenceMs: ((j['inference_ms'] as num?) ?? 0).toInt(),
    );
  }

  /// Ambil hasil dengan confidence tertinggi (dipakai untuk crop live).
  PredictionResult? get bestResult {
    if (results.isEmpty) return null;
    var best = results.first;
    for (final r in results.skip(1)) {
      if (r.confidence > best.confidence) best = r;
    }
    return best;
  }
}
