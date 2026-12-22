import 'dart:ui';

import 'package:equatable/equatable.dart';

import 'animal_info.dart';

enum DetectionStatus {
  detecting,
  uploading,
  recognized,
  notRecognized,
  failed,
}

class Detection extends Equatable {
  const Detection({
    required this.id,
    required this.box,
    required this.status,
    this.rawLabel,
    this.confidence,
    this.info,
    this.trackingId,
  });

  final int id;
  final Rect box; // koordinat gambar tegak (upright)
  final DetectionStatus status;
  final String? rawLabel;
  final double? confidence;
  final AnimalInfo? info;

  /// ID mentah dari ML Kit (bisa berubah saat objek bergerak).
  final int? trackingId;

  @override
  List<Object?> get props => [
        id,
        box,
        status,
        rawLabel,
        confidence,
        trackingId,
      ];
}
