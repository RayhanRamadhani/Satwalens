import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/di.dart';
import 'features/scan/presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Rotasi frame di live_scan_bloc mengasumsikan portrait.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  try {
    await setupDi();
  } catch (e) {
    runApp(MaterialApp(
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
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const HomePage(),
      );
}
