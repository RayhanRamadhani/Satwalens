import 'package:flutter/material.dart';

import 'live_camera_page.dart';
import 'photo_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SatwaLens')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LiveCameraPage())),
              icon: const Icon(Icons.videocam),
              label: const Text('Kamera Langsung'),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const PhotoPage())),
              icon: const Icon(Icons.image),
              label: const Text('Scan Foto'),
            ),
          ],
        ),
      ),
    );
  }
}
