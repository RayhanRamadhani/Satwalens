import 'dart:ui';

import 'package:equatable/equatable.dart';

import 'animal_info.dart';

enum DetectionStatus { detecting, recognized, notRecognized }

class Detection extends Equatable {
  const Detection({
    required this.id,
    required this.box,
    required this.status,
    this.rawLabel,
    this.confidence,
    this.info,
  });

  final int id;
  final Rect box; // koordinat gambar tegak (upright)
  final DetectionStatus status;
  final String? rawLabel;
  final double? confidence;
  final AnimalInfo? info;

  @override
  List<Object?> get props => [id, box, status, rawLabel, confidence];
}
