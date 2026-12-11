import 'bookmark.dart';

abstract class BookmarkRepository {
  Future<List<BookmarkModel>> fetchAll();

  Future<BookmarkModel> add(String animalKey);

  Future<void> remove(String animalKey);
}
