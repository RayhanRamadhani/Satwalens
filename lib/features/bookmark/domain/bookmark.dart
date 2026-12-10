import 'package:equatable/equatable.dart';

import '../../scan/domain/animal_info.dart';

class BookmarkModel extends Equatable {
  const BookmarkModel({
    required this.animalKey,
    required this.createdAt,
    this.info,
  });

  final String animalKey;
  final DateTime createdAt;
  final AnimalInfo? info;

  factory BookmarkModel.fromJson(Map<String, dynamic> j) {
    final key = (j['animal_key'] ?? '') as String;
    final infoRaw = j['info'];
    return BookmarkModel(
      animalKey: key,
      createdAt: DateTime.tryParse((j['created_at'] ?? '') as String) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      info: infoRaw is Map<String, dynamic>
          ? AnimalInfo.fromApiJson(key, infoRaw)
          : null,
    );
  }

  @override
  List<Object?> get props => [animalKey, createdAt, info];
}
