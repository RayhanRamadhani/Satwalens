import 'dart:ui' show Rect;

import 'prediction.dart';

double intersectionOverUnion(Rect a, Rect b) {
  final inter = a.intersect(b);
  if (inter.width <= 0 || inter.height <= 0) return 0;
  final interArea = inter.width * inter.height;
  final union = a.width * a.height + b.width * b.height - interArea;
  return union <= 0 ? 0 : interArea / union;
}

/// Buang duplikat: label sama dan IoU > 0,5. Yang confidence-nya lebih tinggi
/// dipertahankan.
List<PredictionResult> dedupePredictionResults(
  List<PredictionResult> input, {
  double iouThreshold = 0.5,
}) {
  final kept = <PredictionResult>[];
  for (final candidate in input) {
    final duplicateIndex = kept.indexWhere(
      (k) =>
          k.label == candidate.label &&
          intersectionOverUnion(k.bbox, candidate.bbox) > iouThreshold,
    );
    if (duplicateIndex < 0) {
      kept.add(candidate);
    } else if (candidate.confidence > kept[duplicateIndex].confidence) {
      kept[duplicateIndex] = candidate;
    }
  }
  return kept;
}
