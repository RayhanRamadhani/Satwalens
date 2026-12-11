import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/features/scan/domain/detection_dedupe.dart';
import 'package:satwalens/features/scan/domain/prediction.dart';

PredictionResult _result(String label, Rect box, double confidence) {
  return PredictionResult(
    bbox: box,
    detConf: 0,
    detSource: 'coco',
    detClass: label,
    kualitas: const Kualitas(),
    top3: const [],
    label: label,
    confidence: confidence,
    status: 'yakin',
  );
}

void main() {
  test('dedupe label sama dengan IoU > 0,5 mempertahankan confidence tinggi',
      () {
    final results = [
      _result('dog', const Rect.fromLTRB(0, 0, 100, 100), 0.60),
      _result('dog', const Rect.fromLTRB(5, 5, 100, 100), 0.80),
      _result('cat', const Rect.fromLTRB(200, 200, 300, 300), 0.70),
    ];

    final deduped = dedupePredictionResults(results);

    expect(deduped, hasLength(2));
    expect(deduped.first.label, 'dog');
    expect(deduped.first.confidence, 0.80);
    expect(deduped.last.label, 'cat');
  });

  test('label sama tetapi kotak terpisah tidak didedupe', () {
    final results = [
      _result('dog', const Rect.fromLTRB(0, 0, 100, 100), 0.60),
      _result('dog', const Rect.fromLTRB(200, 0, 300, 100), 0.70),
    ];

    expect(dedupePredictionResults(results), hasLength(2));
  });
}
