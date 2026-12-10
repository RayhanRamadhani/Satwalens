import 'history_entry.dart';

abstract class HistoryRepository {
  Future<List<HistoryEntry>> fetchAll();
}
