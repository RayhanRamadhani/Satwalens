import 'package:flutter_test/flutter_test.dart';
import 'package:satwalens/core/settings/settings_repository.dart';

void main() {
  group('normalizeDomain', () {
    test('menambahkan https dan membuang garis miring akhir', () {
      expect(
        SettingsRepository.normalizeDomain('contoh.com/'),
        'https://contoh.com',
      );
      expect(
        SettingsRepository.normalizeDomain(
          '  positions-scientific.trycloudflare.com  ',
        ),
        'https://positions-scientific.trycloudflare.com',
      );
    });

    test('membuang spasi/newline di tengah input', () {
      expect(
        SettingsRepository.normalizeDomain('\n https://contoh.com \n'),
        'https://contoh.com',
      );
    });

    test('membuang akhiran /docs, /health, /predict', () {
      expect(
        SettingsRepository.normalizeDomain('https://contoh.com/docs'),
        'https://contoh.com',
      );
      expect(
        SettingsRepository.normalizeDomain('https://contoh.com/health/'),
        'https://contoh.com',
      );
      expect(
        SettingsRepository.normalizeDomain('https://contoh.com/predict'),
        'https://contoh.com',
      );
      expect(
        SettingsRepository.normalizeDomain('https://contoh.com/docs/health/'),
        'https://contoh.com',
      );
    });

    test('mengizinkan http hanya untuk host lokal', () {
      expect(
        SettingsRepository.normalizeDomain('http://localhost:8000/'),
        'http://localhost:8000',
      );
      expect(
        SettingsRepository.normalizeDomain('http://10.0.2.2:8000'),
        'http://10.0.2.2:8000',
      );
      expect(
        SettingsRepository.normalizeDomain('http://192.168.1.10:8000/'),
        'http://192.168.1.10:8000',
      );
      expect(
        () => SettingsRepository.normalizeDomain('http://contoh.com'),
        throwsFormatException,
      );
    });

    test('menolak domain kosong / skema tidak didukung', () {
      expect(
        () => SettingsRepository.normalizeDomain('   '),
        throwsFormatException,
      );
      expect(
        () => SettingsRepository.normalizeDomain('ftp://contoh.com'),
        throwsFormatException,
      );
    });
  });
}
