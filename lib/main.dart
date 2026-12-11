import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/auth_gate.dart';
import 'core/settings/settings_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Rotasi frame di live_scan_bloc mengasumsikan portrait.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  try {
    await setupDi();
  } catch (e) {
    runApp(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text('Gagal memuat aplikasi:\n$e')),
        ),
      ),
    ));
    return;
  }
  runApp(const SatwaLensApp());
}

class SatwaLensApp extends StatelessWidget {
  const SatwaLensApp({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: sl<AuthCubit>()),
          BlocProvider.value(value: sl<SettingsCubit>()),
        ],
        child: MaterialApp(
          title: 'SatwaLens',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const AuthGate(),
        ),
      );
}
