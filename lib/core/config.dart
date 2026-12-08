enum InputScale { raw0to255, zeroToOne, minusOneToOne }

class AppConfig {
  static const modelAsset = 'assets/models/mobilenetv3_animals10.tflite';
  static const labelsAsset = 'assets/models/labels.txt';
  static const animalsAsset = 'assets/animals.json';

  static const inputSize = 224;

  /// PENTING: samakan dengan notebook viskom.
  /// MobileNetV3 Keras biasanya sudah punya rescaling di dalam model -> kirim piksel mentah 0-255.
  /// Kalau di notebook gambar dibagi 255 sebelum masuk model, ganti ke zeroToOne.
  static const inputScale = InputScale.raw0to255;

  static const confidenceThreshold = 0.75;
  static const stableDuration = Duration(milliseconds: 300);
  static const attemptGap = Duration(milliseconds: 200);
  static const maxAttemptsPerTrack = 5;
  static const minCropSide = 48; // piksel; crop lebih kecil dari ini diabaikan

  /// Track tetap dipertahankan (kotak & label terakhir) selama objek tidak
  /// terdeteksi sebentar, supaya goyangan/blur 1-2 frame tidak mereset semuanya.
  static const trackGrace = Duration(milliseconds: 900);

  /// Ambang IoU untuk menyatukan kembali track saat trackingId ML Kit berubah.
  static const reassocIou = 0.3;

  /// Jeda sebelum track yang sudah "gagal" dicoba diklasifikasi lagi.
  static const retryGap = Duration(milliseconds: 1200);
}
