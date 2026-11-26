enum InputScale { raw0to255, zeroToOne, minusOneToOne }

class AppConfig {
  static const modelAsset = 'assets/models/animal_classifier.tflite';
  static const labelsAsset = 'assets/models/labels.txt';
  static const animalsAsset = 'assets/animals.json';

  static const inputSize = 224;

  /// PENTING: samakan dengan notebook viskom.
  /// MobileNetV3 Keras biasanya sudah punya rescaling di dalam model -> kirim piksel mentah 0-255.
  /// Kalau di notebook gambar dibagi 255 sebelum masuk model, ganti ke zeroToOne.
  static const inputScale = InputScale.raw0to255;

  static const confidenceThreshold = 0.75;
  static const stableDuration = Duration(milliseconds: 500);
  static const attemptGap = Duration(milliseconds: 300);
  static const maxAttemptsPerTrack = 3;
  static const minCropSide = 48; // piksel; crop lebih kecil dari ini diabaikan
}
