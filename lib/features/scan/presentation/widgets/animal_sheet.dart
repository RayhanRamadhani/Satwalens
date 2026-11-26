import 'package:flutter/material.dart';

import '../../domain/detection.dart';
import 'box_overlay.dart';

void showAnimalSheet(BuildContext context, Detection d) {
  if (d.status != DetectionStatus.recognized) return;
  final info = d.info;
  showModalBottomSheet(
    context: context,
    builder: (_) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(info?.nameId ?? d.rawLabel ?? '?',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          if (info != null) ...[
            Chip(
              label: Text(info.diet),
              backgroundColor: dietColor(info.diet).withOpacity(0.2),
            ),
            const SizedBox(height: 8),
            Text('Makanan: ${info.mainFood}'),
          ],
          const SizedBox(height: 8),
          Text('Keyakinan: ${((d.confidence ?? 0) * 100).toStringAsFixed(1)}%'),
          const SizedBox(height: 8),
          const Text('(Placeholder kartu info: nanti isi dari animal_details + TTS)',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    ),
  );
}
