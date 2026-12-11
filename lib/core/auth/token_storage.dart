import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan JWT dan cache data pengguna.
///
/// Token tidak pernah ditulis ke log, SharedPreferences, atau berkas biasa.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Untuk unit test tanpa plugin secure storage.
  TokenStorage.memory({
    String token = '',
    String userName = '',
    String userEmail = '',
  })  : _storage = null,
        _token = token,
        _userName = userName,
        _userEmail = userEmail;

  static const _tokenKey = 'access_token';
  static const _nameKey = 'user_name';
  static const _emailKey = 'user_email';

  final FlutterSecureStorage? _storage;

  String _token = '';
  String _userName = '';
  String _userEmail = '';

  Future<void> load() async {
    final storage = _storage;
    if (storage == null) return;
    try {
      _token = await storage.read(key: _tokenKey) ?? '';
      _userName = await storage.read(key: _nameKey) ?? '';
      _userEmail = await storage.read(key: _emailKey) ?? '';
    } catch (_) {
      // Secure storage bisa tidak tersedia di sebagian platform.
      _token = '';
      _userName = '';
      _userEmail = '';
    }
  }

  Future<String?> readToken() async => _token;

  String get userName => _userName;
  String get userEmail => _userEmail;
  bool get hasToken => _token.isNotEmpty;

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage?.write(key: _tokenKey, value: token);
  }

  Future<void> saveUser({required String name, required String email}) async {
    _userName = name;
    _userEmail = email;
    final storage = _storage;
    if (storage == null) return;
    await storage.write(key: _nameKey, value: name);
    await storage.write(key: _emailKey, value: email);
  }

  Future<void> clear() async {
    _token = '';
    _userName = '';
    _userEmail = '';
    final storage = _storage;
    if (storage == null) return;
    try {
      await storage.delete(key: _tokenKey);
      await storage.delete(key: _nameKey);
      await storage.delete(key: _emailKey);
    } catch (_) {
      // State di memori sudah kosong.
    }
  }
}
