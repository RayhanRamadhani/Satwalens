import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/detection.dart';

Color dietColor(String? diet) => switch (diet) {
      'Herbivora' => AppColors.green,
      'Karnivora' => AppColors.redText,
      'Omnivora' => AppColors.orangeText,
      _ => AppColors.arGreen,
    };

String detectionText(Detection d) {
  switch (d.status) {
    case DetectionStatus.detecting:
      return 'Mengenali…';
    case DetectionStatus.uploading:
      return 'Mengunggah…';
    case DetectionStatus.notRecognized:
      return 'Tidak dikenali';
    case DetectionStatus.failed:
      return 'Gagal mengenali';
    case DetectionStatus.recognized:
      final pct =
          d.confidence == null ? '' : ' ${(d.confidence! * 100).round()}%';
      return d.info != null
          ? '${d.info!.nameId} • ${d.info!.diet}$pct'
          : '${d.rawLabel ?? '?'}$pct';
  }
}

/// Menggambar kotak AR di atas gambar/preview. Koordinat kotak = koordinat gambar tegak,
/// jadi widget ini harus punya rasio aspek yang sama dengan gambarnya.
///
/// Posisi kotak dianimasikan (di-lerp) antar update frame supaya tidak "loncat".
class BoxOverlay extends StatefulWidget {
  const BoxOverlay({
    super.key,
    required this.detections,
    required this.imageSize,
    this.onTap,
  });

  final List<Detection> detections;
  final Size imageSize;
  final void Function(Detection)? onTap;

  @override
  State<BoxOverlay> createState() => _BoxOverlayState();
}

class _BoxOverlayState extends State<BoxOverlay>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 120);

  late final AnimationController _controller;
  final Map<int, Rect> _from = {};
  final Map<int, Rect> _to = {};
  List<Detection> _detections = const [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _sync(animate: false);
    _controller.addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant BoxOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detections, widget.detections) ||
        oldWidget.imageSize != widget.imageSize) {
      _sync(animate: true);
    }
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  void _sync({required bool animate}) {
    final next = <int, Rect>{
      for (final d in widget.detections) d.id: d.box,
    };
    final current = _current(Curves.easeOut.transform(_controller.value));
    _from
      ..clear()
      ..addAll({
        for (final e in next.entries)
          e.key: current[e.key] ?? e.value,
      });
    _to
      ..clear()
      ..addAll(next);
    _detections = widget.detections;
    if (animate) {
      _controller.forward(from: 0);
    } else {
      _controller.value = 1;
    }
  }

  Map<int, Rect> _current(double t) => {
        for (final e in _to.entries)
          e.key: Rect.lerp(_from[e.key] ?? e.value, e.value, t)!,
      };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageSize.isEmpty) return const SizedBox.shrink();

    final t = Curves.easeOut.transform(_controller.value);
    final animated = <Detection>[
      for (final d in _detections)
        Detection(
          id: d.id,
          box: Rect.lerp(_from[d.id] ?? d.box, _to[d.id] ?? d.box, t)!,
          status: d.status,
          rawLabel: d.rawLabel,
          confidence: d.confidence,
          info: d.info,
          trackingId: d.trackingId,
        ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final sx = c.maxWidth / widget.imageSize.width;
      final sy = c.maxHeight / widget.imageSize.height;
      Rect scaled(Rect r) =>
          Rect.fromLTRB(r.left * sx, r.top * sy, r.right * sx, r.bottom * sy);
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (d) {
          for (final det in animated.reversed) {
            if (scaled(det.box).contains(d.localPosition)) {
              widget.onTap?.call(det);
              break;
            }
          }
        },
        child: CustomPaint(
          size: Size(c.maxWidth, c.maxHeight),
          painter: _OverlayPainter(animated, scaled),
        ),
      );
    });
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.detections, this.scaled);
  final List<Detection> detections;
  final Rect Function(Rect) scaled;

  @override
  void paint(Canvas canvas, Size size) {
    for (final d in detections) {
      final color = switch (d.status) {
        DetectionStatus.recognized => AppColors.arGreen,
        DetectionStatus.notRecognized => AppColors.textMuted,
        DetectionStatus.failed => AppColors.redText,
        DetectionStatus.uploading => AppColors.skyText,
        DetectionStatus.detecting => AppColors.skyBorder,
      };
      final r = scaled(d.box);

      // Subtle AR fill + thin outer border
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(24)),
        Paint()..color = color.withValues(alpha: 0.06),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(24)),
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Draw AR corner brackets
      final bracketLen = math.min(28.0, math.min(r.width, r.height) * 0.25);
      final bracketPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;

      // Top-left
      canvas.drawPath(
        Path()
          ..moveTo(r.left, r.top + bracketLen)
          ..lineTo(r.left, r.top + 8)
          ..quadraticBezierTo(r.left, r.top, r.left + 8, r.top)
          ..lineTo(r.left + bracketLen, r.top),
        bracketPaint,
      );
      // Top-right
      canvas.drawPath(
        Path()
          ..moveTo(r.right - bracketLen, r.top)
          ..lineTo(r.right - 8, r.top)
          ..quadraticBezierTo(r.right, r.top, r.right, r.top + 8)
          ..lineTo(r.right, r.top + bracketLen),
        bracketPaint,
      );
      // Bottom-left
      canvas.drawPath(
        Path()
          ..moveTo(r.left, r.bottom - bracketLen)
          ..lineTo(r.left, r.bottom - 8)
          ..quadraticBezierTo(r.left, r.bottom, r.left + 8, r.bottom)
          ..lineTo(r.left + bracketLen, r.bottom),
        bracketPaint,
      );
      // Bottom-right
      canvas.drawPath(
        Path()
          ..moveTo(r.right - bracketLen, r.bottom)
          ..lineTo(r.right - 8, r.bottom)
          ..quadraticBezierTo(r.right, r.bottom, r.right, r.bottom - 8)
          ..lineTo(r.right, r.bottom - bracketLen),
        bracketPaint,
      );

      // Pill badge
      final tp = TextPainter(
        text: TextSpan(
          text: detectionText(d),
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);

      final top = (r.top - tp.height - 12) < 0 ? r.top + 6 : r.top - tp.height - 12;
      final bg = Rect.fromLTWH(r.left, top, tp.width + 18, tp.height + 10);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bg, const Radius.circular(14)),
        Paint()..color = AppColors.darkCameraBg.withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bg, const Radius.circular(14)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      tp.paint(canvas, Offset(bg.left + 9, bg.top + 5));

      // Badge ID track di pojok kiri bawah dalam kotak.
      final idTp = TextPainter(
        text: TextSpan(
          text: 'ID ${d.trackingId ?? d.id}',
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      const idPadX = 6.0;
      const idPadY = 3.0;
      final idW = idTp.width + idPadX * 2;
      final idH = idTp.height + idPadY * 2;
      final idTop = math.max(r.top + 6, r.bottom - idH - 6);
      final idBg = Rect.fromLTWH(r.left + 6, idTop, idW, idH);

      canvas.drawRRect(
        RRect.fromRectAndRadius(idBg, const Radius.circular(7)),
        Paint()..color = AppColors.darkCameraBg.withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(idBg, const Radius.circular(7)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      idTp.paint(canvas, Offset(idBg.left + idPadX, idBg.top + idPadY));
    }
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) => true;
}
