import 'package:get_it/get_it.dart';

import '../features/scan/data/animal_classifier.dart';
import '../features/scan/data/animal_detector.dart';
import '../features/scan/data/animal_info_repository.dart';

final sl = GetIt.instance;

Future<void> setupDi() async {
  final classifier = AnimalClassifier();
  await classifier.init();
  final info = AnimalInfoRepository();
  await info.load();

  sl
    ..registerSingleton<AnimalClassifier>(classifier)
    ..registerSingleton<AnimalInfoRepository>(info)
    ..registerLazySingleton<AnimalDetector>(() => AnimalDetector());
}
