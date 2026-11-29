/// Aturan sistem pakar dari proposal: jenis makanan DITURUNKAN dari dua fakta mentah.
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
        key: j['key'] as String,
        score: (j['score'] as num).toInt(),
      );
}

class AnimalInfo {
  const AnimalInfo({
    required this.key,
    required this.nameId,
    required this.eatsPlants,
    required this.eatsMeat,
    required this.mainFood,
    this.emoji = '🐾',
    this.scientificName = '',
    this.funFact = '',
    this.habitat = '-',
    this.lifespan = '-',
    this.weight = '-',
    this.similar = const [],
  });

  final String key;
  final String nameId;
  final bool eatsPlants;
  final bool eatsMeat;
  final String mainFood;
  final String emoji;
  final String scientificName;
  final String funFact;
  final String habitat;
  final String lifespan;
  final String weight;
  final List<SimilarAnimal> similar;

  String get diet => dietFromFacts(eatsPlants: eatsPlants, eatsMeat: eatsMeat);

  String get narration {
    final lowerName = nameId.toLowerCase();
    final lowerDiet = diet.toLowerCase();
    final lowerHabitat = habitat.toLowerCase();
    return '“Ini $lowerName. $nameId adalah hewan $lowerDiet, makanannya $mainFood di $lowerHabitat.”';
  }

  factory AnimalInfo.fromJson(String key, Map<String, dynamic> j) {
    final simRaw = j['similar'] as List<dynamic>? ?? const [];
    return AnimalInfo(
      key: key,
      nameId: j['name_id'] as String,
      eatsPlants: j['eats_plants'] as bool,
      eatsMeat: j['eats_meat'] as bool,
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
    );
  }
}
