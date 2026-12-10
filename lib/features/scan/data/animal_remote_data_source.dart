import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/animal_info.dart';

class AnimalRemoteDataSource {
  AnimalRemoteDataSource(this._api);

  final ApiClient _api;

  Map<String, AnimalInfo>? _cache;

  Map<String, AnimalInfo> get animals => _cache ?? const {};

  AnimalInfo? lookup(String key) {
    final cache = _cache;
    if (cache == null) return null;
    final normalized = key.trim().toLowerCase();
    return cache[normalized] ?? cache[key];
  }

  String nameFor(String key) => lookup(key)?.nameId ?? key;

  void clearCache() => _cache = null;

  Future<Map<String, AnimalInfo>> fetchAll({bool force = false}) async {
    if (!force && _cache != null) return _cache!;
    if (!_api.isConfigured) throw ApiException.unconfigured;

    try {
      final res = await _api.dio.get<dynamic>('/animals');
      final data = res.data;
      final parsed = <String, AnimalInfo>{};
      if (data is Map<String, dynamic>) {
        data.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            parsed[key] = AnimalInfo.fromApiJson(key, value);
          }
        });
      } else if (data is List<dynamic>) {
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final key = (item['key'] ?? item['label'] ?? '').toString();
            if (key.isNotEmpty) {
              parsed[key] = AnimalInfo.fromApiJson(key, item);
            }
          }
        }
      }
      _cache = parsed;
      return parsed;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<AnimalInfo> fetchDetail(String key) async {
    if (!_api.isConfigured) throw ApiException.unconfigured;
    try {
      final res = await _api.dio.get<dynamic>('/animals/$key');
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Detail hewan tidak dikenali.');
      }
      final info = AnimalInfo.fromApiJson(key, data);
      (_cache ??= {})[key] = info;
      return info;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
