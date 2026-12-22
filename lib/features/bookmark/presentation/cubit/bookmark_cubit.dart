import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/bookmark_repository.dart';
import 'bookmark_state.dart';

class BookmarkCubit extends Cubit<BookmarkState> {
  BookmarkCubit(this._repository) : super(const BookmarkState());

  final BookmarkRepository _repository;

  Future<void> ensureLoaded() async {
    if (state.loaded || state.loading) return;
    await load();
  }

  Future<void> load({bool force = false}) async {
    if (state.loading) return;
    if (state.loaded && !force) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final items = await _repository.fetchAll();
      if (isClosed) return;
      emit(BookmarkState(items: items, loaded: true));
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          error: 'Gagal memuat bookmark. Coba lagi.',
        ),
      );
    }
  }

  Future<void> add(String animalKey) async {
    try {
      final item = await _repository.add(animalKey);
      if (isClosed) return;
      final items = [...state.items]
        ..removeWhere((e) => e.animalKey == animalKey)
        ..insert(0, item);
      // Jangan menandai loaded bila daftar penuh belum pernah diambil.
      emit(state.copyWith(items: items, clearError: true));
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
      rethrow;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(error: 'Gagal menyimpan bookmark. Coba lagi.'));
      }
      rethrow;
    }
  }

  Future<void> remove(String animalKey) async {
    try {
      await _repository.remove(animalKey);
      if (isClosed) return;
      final items =
          state.items.where((e) => e.animalKey != animalKey).toList();
      emit(state.copyWith(items: items, clearError: true));
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
      rethrow;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(error: 'Gagal menghapus bookmark. Coba lagi.'));
      }
      rethrow;
    }
  }

  void clear() {
    if (!isClosed) emit(const BookmarkState());
  }
}
