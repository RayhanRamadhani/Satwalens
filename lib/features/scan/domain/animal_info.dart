/// Aturan sistem pakar lama (fallback) bila `diet` tidak tersedia di JSON.
/// Sumber kebenaran utama tetap field `diet` hasil Random Forest di animals.json.
String dietFromFacts({required bool eatsPlants, required bool eatsMeat}) {
  if (eatsPlants && eatsMeat) return 'Omnivora';
  if (eatsPlants) return 'Herbivora';
  if (eatsMeat) return 'Karnivora';
  return 'Tidak diketahui';
}

class SimilarAnimal {
  const SimilarAnimal({
    required this.key,
    required this.score,
  });

  final String key;
  final int score; // persentase kemiripan (0-100)

  factory SimilarAnimal.fromJson(Map<String, dynamic> j) => SimilarAnimal(
        key: (j['key'] as String?) ?? '',
        score: ((j['score'] as num?) ?? 0).toInt(),
      );
}

class AnimalTaxonomy {
  const AnimalTaxonomy({
    this.taxonomyClass = '-',
    this.order = '-',
    this.family = '-',
    this.source = '-',
  });

  final String taxonomyClass;
  final String order;
  final String family;
  final String source;

  factory AnimalTaxonomy.fromJson(Map<String, dynamic> j) => AnimalTaxonomy(
        taxonomyClass: (j['class'] ?? '-') as String,
        order: (j['order'] ?? '-') as String,
        family: (j['family'] ?? '-') as String,
        source: (j['source'] ?? '-') as String,
      );
}

class AnimalInfo {
  const AnimalInfo({
    required this.key,
    required this.nameId,
    required this.eatsPlants,
    required this.eatsMeat,
    required this.diet,
    required this.mainFood,
    this.emoji = '🐾',
    this.scientificName = '',
    this.funFact = '',
    this.habitat = '-',
    this.lifespan = '-',
    this.weight = '-',
    this.similar = const [],
    this.taxonomy = const AnimalTaxonomy(),
  });

  final String key;
  final String nameId;
  final bool eatsPlants;
  final bool eatsMeat;

  /// Label diet hasil prediksi Random Forest (`diet_ml`) dari animals.json.
  /// Jangan dihitung ulang dari [eatsPlants]/[eatsMeat] agar UI konsisten
  /// dengan pipeline evaluasi ML.
  final String diet;
  final String mainFood;
  final String emoji;
  final String scientificName;
  final String funFact;
  final String habitat;
  final String lifespan;
  final String weight;
  final List<SimilarAnimal> similar;
  final AnimalTaxonomy taxonomy;

  String get narration {
    final lowerName = nameId.toLowerCase();
    final lowerDiet = diet.toLowerCase();
    final lowerHabitat = habitat.toLowerCase();
    return 'Ini $lowerName. $nameId adalah hewan $lowerDiet, makanannya $mainFood di $lowerHabitat.';
  }

  /// Dipakai untuk respons API (tanpa field `key`).
  factory AnimalInfo.fromApiJson(String key, Map<String, dynamic> j) {
    final simRaw = j['similar'] as List<dynamic>? ?? const [];
    final taxonomyRaw = j['taxonomy'];
    return AnimalInfo(
      key: key,
      nameId: (j['name_id'] ?? key) as String,
      eatsPlants: (j['eats_plants'] as bool?) ?? false,
      eatsMeat: (j['eats_meat'] as bool?) ?? false,
      diet: ((j['diet'] as String?)?.trim().isNotEmpty ?? false)
          ? (j['diet'] as String).trim()
          : dietFromFacts(
              eatsPlants: (j['eats_plants'] as bool?) ?? false,
              eatsMeat: (j['eats_meat'] as bool?) ?? false,
            ),
      mainFood: (j['main_food'] ?? '') as String,
      emoji: (j['emoji'] ?? '🐾') as String,
      scientificName: (j['scientific_name'] ?? '') as String,
      funFact: (j['fun_fact'] ?? '') as String,
      habitat: (j['habitat'] ?? '-') as String,
      lifespan: (j['lifespan'] ?? '-') as String,
      weight: (j['weight'] ?? '-') as String,
      similar: simRaw
          .map((e) => SimilarAnimal.fromJson(e as Map<String, dynamic>))
          .toList(),
      taxonomy: taxonomyRaw is Map<String, dynamic>
          ? AnimalTaxonomy.fromJson(taxonomyRaw)
          : const AnimalTaxonomy(),
    );
  }

  factory AnimalInfo.fromJson(String key, Map<String, dynamic> j) =>
      AnimalInfo.fromApiJson(key, j);
}
