import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../../core/config.dart';

class Prediction {
  const Prediction(this.label, this.confidence);
  final String label;
  final double confidence;
}

class AnimalClassifier {
  late final Interpreter _interpreter;
  late final List<String> labels;
  late final int _numClasses;

  Future<void> init() async {
    _interpreter = await Interpreter.fromAsset(
      AppConfig.modelAsset,
      options: InterpreterOptions()..threads = 2,
    );
    final raw = await rootBundle.loadString(AppConfig.labelsAsset);
    labels = raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final inT = _interpreter.getInputTensor(0);
    final outT = _interpreter.getOutputTensor(0);
    debugPrint('[SatwaLens] input  shape=${inT.shape} type=${inT.type}');
    debugPrint('[SatwaLens] output shape=${outT.shape} type=${outT.type}');
    debugPrint('[SatwaLens] labels (${labels.length}): $labels');

    if (inT.type != TensorType.float32) {
      throw UnsupportedError(
          'Input model bertipe ${inT.type}. Kerangka ini baru mendukung input float32. '
          'Ekspor ulang TFLite tanpa full-integer quantization (dynamic range / float16 boleh).');
    }
    if (inT.shape.length != 4 || inT.shape[1] != AppConfig.inputSize) {
      throw StateError(
          'Shape input ${inT.shape} tidak cocok dengan inputSize ${AppConfig.inputSize}.');
    }
    _numClasses = outT.shape.last;
    if (labels.length != _numClasses) {
      throw StateError(
          'Jumlah label (${labels.length}) != jumlah output model ($_numClasses). Cek labels.txt.');
    }
  }

  /// Mengembalikan probabilitas tiap kelas (jumlah = 1).
  List<double> classify(img.Image crop) {
    final s = AppConfig.inputSize;
    final resized = img.copyResize(crop,
        width: s, height: s, interpolation: img.Interpolation.linear);

    final input = [
      List.generate(
        s,
        (y) => List.generate(s, (x) {
          final p = resized.getPixel(x, y);
          return [_scale(p.r), _scale(p.g), _scale(p.b)];
        }),
      ),
    ];
    final output = List.filled(_numClasses, 0.0).reshape([1, _numClasses]);
    _interpreter.run(input, output);
    return _ensureSoftmax(List<double>.from(output[0] as List));
  }

  Prediction top(List<double> probs) {
    var best = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    return Prediction(labels[best], probs[best]);
  }

  double _scale(num v) => switch (AppConfig.inputScale) {
        InputScale.raw0to255 => v.toDouble(),
        InputScale.zeroToOne => v / 255.0,
        InputScale.minusOneToOne => v / 127.5 - 1.0,
      };

  List<double> _ensureSoftmax(List<double> x) {
    final sum = x.fold<double>(0, (a, b) => a + b);
    if ((sum - 1).abs() < 0.01 && x.every((v) => v >= 0)) return x;
    final m = x.reduce(math.max);
    final e = x.map((v) => math.exp(v - m)).toList();
    final s = e.fold<double>(0, (a, b) => a + b);
    return e.map((v) => v / s).toList();
  }
}
