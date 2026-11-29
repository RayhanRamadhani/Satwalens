import 'package:flutter/material.dart';

import '../../domain/detection.dart';
import '../pages/animal_detail_page.dart';

void showAnimalSheet(BuildContext context, Detection d) {
  if (d.status != DetectionStatus.recognized || d.info == null) return;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AnimalDetailPage(
        info: d.info!,
        confidence: d.confidence ?? 0.0,
      ),
    ),
  );
}
