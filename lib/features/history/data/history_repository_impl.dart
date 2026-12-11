import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<HistoryEntry>> fetchAll() async {
    try {
      final res = await _api.dio.get<dynamic>('/history');
      final data = res.data;
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(HistoryEntry.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
