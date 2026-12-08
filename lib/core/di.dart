import 'package:get_it/get_it.dart';

import '../features/scan/data/animal_classifier.dart';
import '../features/scan/data/animal_detector.dart';
import '../features/scan/data/animal_info_repository.dart';
import 'tts_service.dart';

final sl = GetIt.instance;

Future<void> setupDi() async {
  final classifier = AnimalClassifier();
  await classifier.init();
  final info = AnimalInfoRepository();
  await info.load();
  final tts = TtsService();
  await tts.init();

  sl
    ..registerSingleton<AnimalClassifier>(classifier)
    ..registerSingleton<AnimalInfoRepository>(info)
    ..registerSingleton<TtsService>(tts)
    ..registerLazySingleton<AnimalDetector>(() => AnimalDetector());
}
