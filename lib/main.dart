import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/di.dart';
import 'core/theme/app_theme.dart';
import 'features/scan/presentation/pages/splash_page.dart';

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
          child: Center(child: Text('Gagal memuat model:\n$e')),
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
  Widget build(BuildContext context) => MaterialApp(
        title: 'SatwaLens',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SplashPage(),
      );
}
