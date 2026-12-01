import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../core/config.dart';
import '../domain/animal_info.dart';

class CollectedAnimal {
  const CollectedAnimal({
    required this.info,
    required this.confidence,
  });

  final AnimalInfo info;
  final double confidence;
}

class AnimalInfoRepository extends ChangeNotifier {
  final Map<String, AnimalInfo> _byKey = {};
  final Map<String, CollectedAnimal> _collection = {};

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

  List<AnimalInfo> get allAnimals => _byKey.values.toList();

  List<CollectedAnimal> get collectedAnimals => _collection.values.toList();

  int get collectedCount => _collection.length;

  bool isCollected(String key) => _collection.containsKey(key);

  void saveToCollection(AnimalInfo info, double confidence) {
    _collection[info.key] = CollectedAnimal(
      info: info,
      confidence: confidence,
    );
    notifyListeners();
  }

  void removeFromCollection(String key) {
    if (_collection.remove(key) != null) {
      notifyListeners();
    }
  }
}
