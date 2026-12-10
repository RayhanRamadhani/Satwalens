import 'package:get_it/get_it.dart';

import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import '../features/bookmark/data/bookmark_repository_impl.dart';
import '../features/bookmark/domain/bookmark_repository.dart';
import '../features/bookmark/presentation/cubit/bookmark_cubit.dart';
import '../features/history/data/history_repository_impl.dart';
import '../features/history/domain/history_repository.dart';
import '../features/scan/data/animal_detector.dart';
import '../features/scan/data/animal_info_repository.dart';
import '../features/scan/data/animal_remote_data_source.dart';
import '../features/scan/data/scan_remote_data_source.dart';
import 'auth/token_storage.dart';
import 'network/api_client.dart';
import 'settings/settings_cubit.dart';
import 'settings/settings_repository.dart';
import 'tts_service.dart';

final sl = GetIt.instance;

Future<void> setupDi() async {
  final settings = SettingsRepository();
  await settings.load();

  final tokens = TokenStorage();
  await tokens.load();

  final api = ApiClient(settings, tokens);
  final authRepository = AuthRepositoryImpl(api, tokens);
  final authCubit = AuthCubit(authRepository);

  final info = AnimalInfoRepository();
  await info.load();

  final tts = TtsService();
  await tts.init();

  final detector = AnimalDetector();
  final scan = ScanRemoteDataSource(api);
  final animalRemote = AnimalRemoteDataSource(api);

  final bookmarkRepository = BookmarkRepositoryImpl(api);
  final bookmarkCubit = BookmarkCubit(bookmarkRepository);
  final historyRepository = HistoryRepositoryImpl(api);

  final settingsCubit = SettingsCubit(
    settings,
    api,
    onChanged: () async {
      animalRemote.clearCache();
      bookmarkCubit.clear();
    },
  );

  api.onUnauthorized = () {
    authCubit.handleUnauthorized();
  };
  authCubit.onSessionCleared = () {
    bookmarkCubit.clear();
  };

  sl
    ..registerSingleton<SettingsRepository>(settings)
    ..registerSingleton<TokenStorage>(tokens)
    ..registerSingleton<ApiClient>(api)
    ..registerSingleton<AuthRepository>(authRepository)
    ..registerSingleton<AuthCubit>(authCubit)
    ..registerSingleton<SettingsCubit>(settingsCubit)
    ..registerSingleton<AnimalInfoRepository>(info)
    ..registerSingleton<TtsService>(tts)
    ..registerSingleton<AnimalDetector>(detector)
    ..registerSingleton<FrameDetector>(detector)
    ..registerSingleton<ScanRemoteDataSource>(scan)
    ..registerSingleton<ScanPredictor>(scan)
    ..registerSingleton<AnimalRemoteDataSource>(animalRemote)
    ..registerSingleton<BookmarkRepository>(bookmarkRepository)
    ..registerSingleton<BookmarkCubit>(bookmarkCubit)
    ..registerSingleton<HistoryRepository>(historyRepository);
}
