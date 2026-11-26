import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../core/config.dart';
import '../domain/animal_info.dart';

class AnimalInfoRepository {
  final Map<String, AnimalInfo> _byKey = {};

  /// Label asli Animals-10 berbahasa Italia -> kunci Inggris di animals.json.
  static const _aliases = {
    'cane': 'dog',
    'cavallo': 'horse',
    'elefante': 'elephant',
    'farfalla': 'butterfly',
    'gallina': 'chicken',
    'gatto': 'cat',
    'mucca': 'cow',
    'pecora': 'sheep',
    'scoiattolo': 'squirrel',
    'ragno': 'spider',
  };

  Future<void> load() async {
    final raw = await rootBundle.loadString(AppConfig.animalsAsset);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map.forEach((k, v) {
      _byKey[k] = AnimalInfo.fromJson(k, v as Map<String, dynamic>);
    });
  }

  AnimalInfo? lookup(String label) {
    final key = label.trim().toLowerCase();
    return _byKey[key] ?? _byKey[_aliases[key]];
  }
}
