import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/features/scan/domain/animal_info.dart';

void main() {
  test('aturan jenis makanan (proposal 4.4)', () {
    expect(dietFromFacts(eatsPlants: true, eatsMeat: false), 'Herbivora');
    expect(dietFromFacts(eatsPlants: false, eatsMeat: true), 'Karnivora');
    expect(dietFromFacts(eatsPlants: true, eatsMeat: true), 'Omnivora');
    expect(dietFromFacts(eatsPlants: false, eatsMeat: false), 'Tidak diketahui');
  });
}
