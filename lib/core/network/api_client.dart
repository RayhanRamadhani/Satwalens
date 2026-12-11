import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../auth/token_storage.dart';
import '../settings/settings_repository.dart';

/// Error API dengan pesan ramah berbahasa Indonesia.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.needsSetup = false,
    this.unauthorized = false,
    this.statusCode,
  });

  final String message;
  final bool needsSetup;
  final bool unauthorized;
  final int? statusCode;

  static const unconfigured = ApiException(
    'Server belum diatur. Ketuk pengaturan untuk mengisi domain.',
    needsSetup: true,
  );

  static const sessionExpired = ApiException(
    'Sesi berakhir. Silakan masuk kembali.',
    unauthorized: true,
    statusCode: 401,
  );

  factory ApiException.fromDio(DioException e) {
    if (e.type == DioExceptionType.cancel) {
      return const ApiException('Permintaan dibatalkan.');
    }

    final status = e.response?.statusCode;
    final detail = _detail(e);

    if (status == 400) {
      return ApiException(
        detail ?? 'File atau permintaan tidak valid.',
        statusCode: status,
      );
    }
    if (status == 401) {
      return ApiException(
        detail ?? 'Sesi berakhir. Silakan masuk kembali.',
        unauthorized: true,
        statusCode: status,
      );
    }
    if (status == 404) {
      return ApiException(
        detail ?? 'Data tidak ditemukan.',
        statusCode: status,
      );
    }
    if (status == 409) {
      return ApiException(
        detail ?? 'Data sudah terdaftar.',
        statusCode: status,
      );
    }
    if (status == 413) {
      return ApiException(
        detail ?? 'Ukuran file terlalu besar (maksimal 8 MB).',
        statusCode: status,
      );
    }
    if (status == 422) {
      return ApiException(
        detail ?? 'Data yang dimasukkan belum valid.',
        statusCode: status,
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiException(
        'Server terlalu lama merespons. Periksa koneksi lalu coba lagi.',
        needsSetup: true,
      );
    }
    if (e.type == DioExceptionType.connectionError) {
      return const ApiException(
        'Server tidak terjangkau. Periksa koneksi internet atau domain server.',
        needsSetup: true,
      );
    }
    if (status != null && status >= 500) {
      return ApiException(
        'Server sedang bermasalah ($status). Coba lagi sebentar.',
        statusCode: status,
      );
    }
    if (status != null) {
      return ApiException(
        detail ?? 'Permintaan gagal ($status). Coba lagi.',
        statusCode: status,
      );
    }
    return const ApiException('Gagal menghubungi server. Coba lagi.');
  }

  static String? _detail(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final raw = data['detail'];
      if (raw is String && raw.trim().isNotEmpty) return raw.trim();
      if (raw is List && raw.isNotEmpty) {
        final first = raw.first;
        if (first is Map && first['msg'] is String) {
          return (first['msg'] as String).trim();
        }
      }
    }
    return null;
  }

  @override
  String toString() => message;
}

class HealthInfo {
  const HealthInfo({
    required this.status,
    required this.classes,
    required this.yolo,
    required this.threshold,
    this.preprocess = '',
  });

  final String status;
  final List<String> classes;
  final bool yolo;
  final double threshold;
  final String preprocess;

  factory HealthInfo.fromJson(Map<String, dynamic> j) => HealthInfo(
        status: (j['status'] ?? '') as String,
        classes: ((j['classes'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        yolo: (j['yolo'] as bool?) ?? false,
        threshold: ((j['threshold'] as num?) ?? 0).toDouble(),
        preprocess: (j['preprocess'] ?? '') as String,
      );
}

class ConnectionTestResult {
  const ConnectionTestResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}

/// Klien HTTP tunggal. Domain dan JWT Bearer token selalu dibaca ulang pada
/// setiap request lewat interceptor.
class ApiClient {
  ApiClient(this._settings, this._tokens)
      : _dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 60),
            sendTimeout: const Duration(seconds: 60),
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final base = _settings.baseUrl;
          if (base.isNotEmpty) options.baseUrl = base;

          final skipAuth = options.extra['skipAuth'] == true;
          if (skipAuth) {
            options.headers.remove('Authorization');
          } else {
            final token = await _tokens.readToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }

          if (kDebugMode) {
            // Jangan pernah log token / header Authorization.
            debugPrint('[ApiClient] ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onError: (e, handler) async {
          final status = e.response?.statusCode;
          final skipAuth = e.requestOptions.extra['skipAuth'] == true;
          if (status == 401 && !skipAuth) {
            await _tokens.clear();
            onUnauthorized?.call();
          }
          if (kDebugMode) {
            debugPrint(
              '[ApiClient] ${e.requestOptions.method} '
              '${e.requestOptions.uri} -> ${status ?? e.type}',
            );
          }
          handler.next(e);
        },
      ),
    );
  }

  final SettingsRepository _settings;
  final TokenStorage _tokens;
  final Dio _dio;

  /// Dipanggil saat token ditolak server (401).
  void Function()? onUnauthorized;

  Dio get dio => _dio;
  bool get isConfigured => _settings.isConfigured;

  /// Tes koneksi publik memakai input dari dialog (belum tentu tersimpan).
  Future<ConnectionTestResult> testConnection({
    required String baseUrl,
  }) async {
    final probe = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );

    try {
      final res = await probe.get<dynamic>('/health');
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        return const ConnectionTestResult(
          ok: false,
          message: 'Respons /health tidak dikenali.',
        );
      }
      final health = HealthInfo.fromJson(data);
      return ConnectionTestResult(
        ok: true,
        message:
            'Terhubung (${health.classes.length} kelas, ambang ${health.threshold}).',
      );
    } catch (_) {
      return const ConnectionTestResult(
        ok: false,
        message: 'Server tidak terjangkau, cek domain/tunnel.',
      );
    }
  }
}
