class AppConfig {
  static const animalsAsset = 'assets/animals.json';

  /// Base URL backend produksi (Railway). Endpoint di-fix di sini.
  static const apiBaseUrl = 'https://satwalensbe-production.up.railway.app';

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

  /// Maksimal upload /predict yang berjalan bersamaan.
  static const maxConcurrentUploads = 2;

  /// Track yang hilang lebih lama dari ini akan membatalkan upload.
  static const uploadCancelGrace = Duration(seconds: 1);

  /// Maksimal percobaan ulang untuk hasil tidak yakin.
  static const maxUnsureAttempts = 3;

  /// Panjang sisi terpanjang crop yang dikirim ke server.
  static const uploadLongSide = 640;

  /// Kualitas JPEG crop.
  static const uploadJpegQuality = 80;
}
