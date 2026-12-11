import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/features/scan/domain/prediction.dart';

Map<String, dynamic> _readFixture(String name) {
  final raw = File('test/fixtures/$name').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

void main() {
  test('parse respons /predict single: info lengkap dan taxonomy', () {
    final response = PredictionResponse.fromJson(_readFixture('predict_single.json'));

    expect(response.imageWidth, 473);
    expect(response.imageHeight, 422);
    expect(response.detected, 1);
    expect(response.results, hasLength(1));

    final result = response.results.single;
    expect(result.label, 'chicken');
    expect(result.status, 'yakin');
    expect(result.isYakin, isTrue);
    expect(result.bbox.left, 1);
    expect(result.bbox.bottom, 422);
    expect(result.top3.first.label, 'chicken');

    final info = result.info;
    expect(info, isNotNull);
    expect(info!.nameId, 'Ayam');
    expect(info.emoji, '🐔');
    expect(info.diet, 'Omnivora');
    expect(info.similar, hasLength(3));
    expect(info.taxonomy.taxonomyClass, 'Aves');
    expect(info.taxonomy.order, 'Galliformes');
  });

  test('parse respons /predict multi: result tidak_yakin punya info null', () {
    final response = PredictionResponse.fromJson(_readFixture('predict_multi.json'));

    expect(response.imageWidth, 736);
    expect(response.detected, 4);
    expect(response.results, hasLength(4));

    final unsure = response.results[1];
    expect(unsure.status, 'tidak_yakin');
    expect(unsure.isYakin, isFalse);
    expect(unsure.info, isNull);
    expect(unsure.pesan, isNotNull);

    expect(response.bestResult, isNotNull);
    expect(response.bestResult!.label, 'chicken');
  });
}
