import 'package:equatable/equatable.dart';

import '../../domain/bookmark.dart';

class BookmarkState extends Equatable {
  const BookmarkState({
    this.items = const [],
    this.loading = false,
    this.loaded = false,
    this.error,
  });

  final List<BookmarkModel> items;
  final bool loading;
  final bool loaded;
  final String? error;

  Set<String> get keys => items.map((e) => e.animalKey).toSet();

  bool contains(String animalKey) =>
      items.any((e) => e.animalKey == animalKey);

  BookmarkState copyWith({
    List<BookmarkModel>? items,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
  }) {
    return BookmarkState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      loaded: loaded ?? this.loaded,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [items, loading, loaded, error];
}
