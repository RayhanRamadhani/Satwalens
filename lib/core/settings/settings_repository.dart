import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config.dart';

/// Sumber kebenaran domain server. Base URL sudah di-fix ke endpoint produksi
/// di [AppConfig.apiBaseUrl] sehingga tidak perlu pengaturan dari pengguna.
///
/// Autentikasi memakai JWT Bearer token yang dikelola [TokenStorage].
class SettingsRepository {
  SettingsRepository({FlutterSecureStorage? storage}) : _storage = storage;

  /// Untuk unit test tanpa plugin secure storage.
  SettingsRepository.memory({String baseUrl = ''})
      : _storage = null,
        _baseUrl = baseUrl;

  static const _baseUrlKey = 'satwalens.base_url';

  final FlutterSecureStorage? _storage;

  String _baseUrl = AppConfig.apiBaseUrl;

  String get baseUrl => _baseUrl;
  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<void> load() async {
    // Selalu pakai endpoint tetap; buang domain lama yang mungkin tersimpan
    // dari versi sebelumnya (mis. URL tunnel/localhost).
    _baseUrl = AppConfig.apiBaseUrl;
    final storage = _storage;
    if (storage == null) return;
    try {
      await storage.delete(key: _baseUrlKey);
    } catch (_) {
      // Abaikan bila secure storage tidak tersedia.
    }
  }

  Future<void> save({required String baseUrl}) async {
    _baseUrl = baseUrl;
    await _storage?.write(key: _baseUrlKey, value: baseUrl);
  }

  Future<void> clear() async {
    _baseUrl = AppConfig.apiBaseUrl;
    final storage = _storage;
    if (storage == null) return;
    try {
      await storage.delete(key: _baseUrlKey);
    } catch (_) {
      // State di memori sudah kembali ke default.
    }
  }

  /// Normalisasi domain sesuai aturan aplikasi.
  ///
  /// Melempar [FormatException] dengan pesan ramah bila tidak valid.
  static String normalizeDomain(String raw) {
    var value = raw.trim().replaceAll(RegExp(r'\s+'), '');
    if (value.isEmpty) {
      throw const FormatException('Domain / Base URL wajib diisi.');
    }

    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(value);
    if (!hasScheme) value = 'https://$value';

    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) {
      throw const FormatException('Domain tidak valid.');
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      throw const FormatException('Gunakan alamat http:// atau https://.');
    }
    if (scheme == 'http' && !_isLocalHost(uri.host)) {
      throw const FormatException(
        'Gunakan https:// (http hanya diizinkan untuk localhost/10.0.2.2/192.168.*).',
      );
    }

    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    // Buang akhiran endpoint yang tidak perlu.
    final suffix = RegExp(r'/(docs|health|predict)$', caseSensitive: false);
    var changed = true;
    while (changed) {
      changed = false;
      final match = suffix.firstMatch(path);
      if (match != null) {
        path = path.substring(0, match.start);
        while (path.endsWith('/')) {
          path = path.substring(0, path.length - 1);
        }
        changed = true;
      }
    }

    final port = uri.hasPort ? ':${uri.port}' : '';
    final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
    final normalized = '$scheme://$host$port$path';
    final check = Uri.tryParse(normalized);
    if (check == null || check.host.isEmpty) {
      throw const FormatException('Domain tidak valid.');
    }
    return normalized;
  }

  static bool _isLocalHost(String host) {
    final h = host.toLowerCase();
    return h == 'localhost' ||
        h == '127.0.0.1' ||
        h == '::1' ||
        h == '10.0.2.2' ||
        h.startsWith('192.168.');
  }
}
