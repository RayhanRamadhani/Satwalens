import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/core/auth/token_storage.dart';
import 'package:satwalens/core/network/api_client.dart';
import 'package:satwalens/core/settings/settings_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int statusCode = 200;
  Object? body = const {'status': 'ok'};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('base URL dan Bearer token baru langsung dipakai pada request berikutnya',
      () async {
    final repository = SettingsRepository.memory(
      baseUrl: 'https://satu.contoh',
    );
    final tokens = TokenStorage.memory(token: 'token-satu');
    final client = ApiClient(repository, tokens);
    final adapter = _RecordingAdapter();
    client.dio.httpClientAdapter = adapter;

    await client.dio.get<dynamic>('/animals');
    expect(
      adapter.requests.last.uri.toString(),
      'https://satu.contoh/animals',
    );
    expect(
      adapter.requests.last.headers['Authorization'],
      'Bearer token-satu',
    );

    // Simulasi pengguna mengganti domain dan token baru tanpa restart.
    await repository.save(baseUrl: 'https://dua.contoh');
    await tokens.saveToken('token-dua');
    await client.dio.get<dynamic>('/animals');

    expect(
      adapter.requests.last.uri.toString(),
      'https://dua.contoh/animals',
    );
    expect(
      adapter.requests.last.headers['Authorization'],
      'Bearer token-dua',
    );
  });

  test('HTTP 401 menghapus token dan memicu handler unauthorized', () async {
    final repository = SettingsRepository.memory(
      baseUrl: 'https://contoh.com',
    );
    final tokens = TokenStorage.memory(token: 'token-kedaluwarsa');
    final client = ApiClient(repository, tokens);
    final adapter = _RecordingAdapter()
      ..statusCode = 401
      ..body = const {'detail': 'Sesi berakhir. Silakan masuk kembali.'};
    client.dio.httpClientAdapter = adapter;

    var unauthorizedCalls = 0;
    client.onUnauthorized = () => unauthorizedCalls++;

    try {
      await client.dio.get<dynamic>('/animals');
      fail('Seharusnya melempar DioException');
    } on DioException catch (e) {
      final apiError = ApiException.fromDio(e);
      expect(apiError.message, 'Sesi berakhir. Silakan masuk kembali.');
      expect(apiError.unauthorized, isTrue);
      expect(apiError.needsSetup, isFalse);
    }

    expect(unauthorizedCalls, 1);
    expect(await tokens.readToken(), isEmpty);
  });

  test('login dan register memakai skipAuth tanpa mengirim token lama', () async {
    final repository = SettingsRepository.memory(
      baseUrl: 'https://contoh.com',
    );
    final tokens = TokenStorage.memory(token: 'token-lama');
    final client = ApiClient(repository, tokens);
    final adapter = _RecordingAdapter();
    client.dio.httpClientAdapter = adapter;

    await client.dio.post<dynamic>(
      '/auth/login',
      data: const {'email': 'a@example.com', 'password': 'password'},
      options: Options(extra: const {'skipAuth': true}),
    );

    expect(adapter.requests.last.headers.containsKey('Authorization'), isFalse);
  });
}
