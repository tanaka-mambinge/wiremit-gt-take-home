import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'skeleton.dart';

class AmountLine extends StatelessWidget {
  const AmountLine(
    this.label,
    this.value, {
    super.key,
    this.size = 14,
    this.weight = FontWeight.w700,
    this.note,
    this.heading = false,
    this.darkLabel = false,
    this.loading = false,
  });

  final String label;
  final String value;
  final double size;
  final FontWeight weight;
  final String? note;
  final bool heading;
  final bool darkLabel;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final labelColor = darkLabel ? Palette.ink : Palette.muted;
    final labelStyle = heading
        ? display(size, color: labelColor, spacing: 0, weight: FontWeight.w700)
        : type(size, color: labelColor);
    final valueStyle = heading
        ? display(size, spacing: 0)
        : type(size, weight: weight);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 12,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              if (loading)
                SkeletonLine(90, labelStyle)
              else
                Text(label, style: labelStyle),
              if (note != null)
                if (loading)
                  SkeletonLine(100, type(12.5, color: labelColor))
                else
                  Text(note!, style: type(12.5, color: labelColor)),
            ],
          ),
        ),
        Flexible(
          child: loading
              ? SkeletonLine(58, valueStyle)
              : Text(value, style: valueStyle, textAlign: TextAlign.right),
        ),
      ],
    );
  }
}

class DashedRule extends StatelessWidget {
  const DashedRule({super.key, this.thickness = 2});
  final double thickness;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(double.infinity, thickness),
    painter: _Dashes(thickness),
  );
}

class _Dashes extends CustomPainter {
  const _Dashes(this.thickness);
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Palette.lineStrong;
    for (double x = 0; x < size.width; x += 5 * thickness) {
      canvas.drawRect(
        Rect.fromLTRB(x, 0, math.min(x + 3 * thickness, size.width), thickness),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) => thickness != oldDelegate.thickness;
}
