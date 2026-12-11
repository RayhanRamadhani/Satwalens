import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/bookmark.dart';
import '../domain/bookmark_repository.dart';

class BookmarkRepositoryImpl implements BookmarkRepository {
  BookmarkRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<BookmarkModel>> fetchAll() async {
    try {
      final res = await _api.dio.get<dynamic>('/bookmarks');
      final data = res.data;
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(BookmarkModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<BookmarkModel> add(String animalKey) async {
    try {
      final res = await _api.dio.post<dynamic>(
        '/bookmarks',
        data: {'animal_key': animalKey},
      );
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Respons bookmark tidak dikenali.');
      }
      return BookmarkModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> remove(String animalKey) async {
    try {
      await _api.dio.delete<dynamic>(
        '/bookmarks/${Uri.encodeComponent(animalKey)}',
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
