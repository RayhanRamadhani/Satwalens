import 'package:flutter/material.dart';

import '../../domain/detection.dart';

Color dietColor(String? diet) => switch (diet) {
      'Herbivora' => Colors.green,
      'Karnivora' => Colors.red,
      'Omnivora' => Colors.orange,
      _ => Colors.blueGrey,
    };

String detectionText(Detection d) {
  switch (d.status) {
    case DetectionStatus.detecting:
      return 'Mengenali…';
    case DetectionStatus.notRecognized:
      return 'Tidak dikenali';
    case DetectionStatus.recognized:
      final pct = d.confidence == null ? '' : ' ${(d.confidence! * 100).round()}%';
      return d.info != null
          ? '${d.info!.nameId} – ${d.info!.diet}$pct'
          : '${d.rawLabel ?? '?'}$pct';
  }
}

/// Menggambar kotak di atas gambar/preview. Koordinat kotak = koordinat gambar tegak,
/// jadi widget ini harus punya rasio aspek yang sama dengan gambarnya.
class BoxOverlay extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (imageSize.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, c) {
      final sx = c.maxWidth / imageSize.width;
      final sy = c.maxHeight / imageSize.height;
      Rect scaled(Rect r) =>
          Rect.fromLTRB(r.left * sx, r.top * sy, r.right * sx, r.bottom * sy);
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (d) {
          for (final det in detections.reversed) {
            if (scaled(det.box).contains(d.localPosition)) {
              onTap?.call(det);
              break;
            }
          }
        },
        child: CustomPaint(
          size: Size(c.maxWidth, c.maxHeight),
          painter: _OverlayPainter(detections, scaled),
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
      final color = d.status == DetectionStatus.recognized
          ? dietColor(d.info?.diet)
          : (d.status == DetectionStatus.notRecognized
              ? Colors.grey
              : Colors.lightBlueAccent);
      final r = scaled(d.box);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(8)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: detectionText(d),
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);

      final top = (r.top - tp.height - 8) < 0 ? r.top : r.top - tp.height - 8;
      final bg = Rect.fromLTWH(r.left, top, tp.width + 12, tp.height + 8);
      canvas.drawRRect(RRect.fromRectAndRadius(bg, const Radius.circular(6)),
          Paint()..color = color);
      tp.paint(canvas, Offset(bg.left + 6, bg.top + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) => true;
}
