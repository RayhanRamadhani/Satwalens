/// Aturan sistem pakar dari proposal: jenis makanan DITURUNKAN dari dua fakta mentah.
String dietFromFacts({required bool eatsPlants, required bool eatsMeat}) {
  if (eatsPlants && eatsMeat) return 'Omnivora';
  if (eatsPlants) return 'Herbivora';
  if (eatsMeat) return 'Karnivora';
  return 'Tidak diketahui';
}

class AnimalInfo {
  const AnimalInfo({
    required this.key,
    required this.nameId,
    required this.eatsPlants,
    required this.eatsMeat,
    required this.mainFood,
  });

  final String key;
  final String nameId;
  final bool eatsPlants;
  final bool eatsMeat;
  final String mainFood;

  String get diet => dietFromFacts(eatsPlants: eatsPlants, eatsMeat: eatsMeat);

  factory AnimalInfo.fromJson(String key, Map<String, dynamic> j) => AnimalInfo(
        key: key,
        nameId: j['name_id'] as String,
        eatsPlants: j['eats_plants'] as bool,
        eatsMeat: j['eats_meat'] as bool,
        mainFood: (j['main_food'] ?? '') as String,
      );
}
