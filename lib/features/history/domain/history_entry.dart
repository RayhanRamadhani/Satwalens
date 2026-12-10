import '../../scan/domain/animal_info.dart';

class HistoryEntry {
  const HistoryEntry({
    required this.animalKey,
    required this.lastScannedAt,
    this.info,
  });

  final String animalKey;
  final DateTime lastScannedAt;
  final AnimalInfo? info;

  factory HistoryEntry.fromJson(Map<String, dynamic> j) {
    final key = (j['animal_key'] ?? '') as String;
    final infoRaw = j['info'];
    return HistoryEntry(
      animalKey: key,
      lastScannedAt: DateTime.tryParse(
            (j['last_scanned_at'] ?? '') as String,
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      info: infoRaw is Map<String, dynamic>
          ? AnimalInfo.fromApiJson(key, infoRaw)
          : null,
    );
  }
}
