import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/features/bookmark/domain/bookmark.dart';
import 'package:satwalens/features/bookmark/domain/bookmark_repository.dart';
import 'package:satwalens/features/bookmark/presentation/cubit/bookmark_cubit.dart';
import 'package:satwalens/features/bookmark/presentation/cubit/bookmark_state.dart';

class _FakeBookmarkRepository implements BookmarkRepository {
  List<BookmarkModel> items = const [];
  int fetchCalls = 0;

  @override
  Future<List<BookmarkModel>> fetchAll() async {
    fetchCalls++;
    return items;
  }

  @override
  Future<BookmarkModel> add(String animalKey) async => BookmarkModel(
        animalKey: animalKey,
        createdAt: DateTime(2026, 12, 10),
      );

  @override
  Future<void> remove(String animalKey) async {
    items = items.where((e) => e.animalKey != animalKey).toList();
  }
}

void main() {
  blocTest<BookmarkCubit, BookmarkState>(
    'load menampilkan loading lalu daftar bookmark',
    build: () {
      final repo = _FakeBookmarkRepository()
        ..items = [
          BookmarkModel(
            animalKey: 'chicken',
            createdAt: DateTime(2026, 12, 10),
          ),
        ];
      return BookmarkCubit(repo);
    },
    act: (cubit) => cubit.load(),
    expect: () => [
      const BookmarkState(loading: true),
      BookmarkState(
        items: [
          BookmarkModel(
            animalKey: 'chicken',
            createdAt: DateTime(2026, 12, 10),
          ),
        ],
        loaded: true,
      ),
    ],
  );

  blocTest<BookmarkCubit, BookmarkState>(
    'tambah bookmark tanpa load tidak menandai daftar sudah lengkap',
    build: () => BookmarkCubit(_FakeBookmarkRepository()),
    act: (cubit) => cubit.add('cow'),
    expect: () => [
      BookmarkState(
        items: [
          BookmarkModel(
            animalKey: 'cow',
            createdAt: DateTime(2026, 12, 10),
          ),
        ],
      ),
    ],
  );

  late _FakeBookmarkRepository repo;
  blocTest<BookmarkCubit, BookmarkState>(
    'ensureLoaded hanya memanggil server sekali',
    build: () {
      repo = _FakeBookmarkRepository();
      return BookmarkCubit(repo);
    },
    act: (cubit) async {
      await cubit.ensureLoaded();
      await cubit.ensureLoaded();
    },
    verify: (cubit) {
      expect(cubit.state.loaded, isTrue);
      expect(repo.fetchCalls, 1);
    },
  );
}
