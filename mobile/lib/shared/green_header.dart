import 'package:flutter/material.dart';

import 'app_theme.dart';

class GreenHeader extends StatelessWidget {
  const GreenHeader({
    super.key,
    required this.child,
    required this.overlap,
    required this.ringTop,
    this.ringRight = -60,
  });

  final Widget child;
  final double overlap;
  final double ringTop;
  final double ringRight;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        bottom: -overlap,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(32),
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              const dx = .422618;
              const dy = .906308;
              final length = dx * bounds.maxWidth + dy * bounds.maxHeight;
              final end = Alignment(
                dx * length / bounds.maxWidth,
                dy * length / bounds.maxHeight,
              );
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: -end,
                    end: end,
                    colors: const [Color(0xFF145236), Color(0xFF08291A)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: ringTop + 2,
                      right: ringRight,
                      child: const CustomPaint(
                        size: Size(230, 186.19),
                        painter: _Rings(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      child,
    ],
  );
}

// the faint rings behind the green headers
class _Rings extends CustomPainter {
  const _Rings();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 42, size.height / 34);
    final paint = Paint()
      ..color = Palette.green.withValues(alpha: .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(const Offset(17, 17), 15, paint);
    final second = Path()
      ..moveTo(22, 3.6)
      ..arcToPoint(
        const Offset(22, 30.4),
        radius: const Radius.circular(15),
        largeArc: true,
      );
    canvas.drawPath(second, paint);
  }

  @override
  bool shouldRepaint(_Rings oldDelegate) => false;
}

class WiremitLogo extends StatelessWidget {
  const WiremitLogo({super.key, this.receipt = false});
  final bool receipt;

  @override
  Widget build(BuildContext context) => Image.asset(
    // white lettering on the green headers, dark on the white receipt
    receipt ? 'assets/wiremit-logo.png' : 'assets/wiremit-logo-light.png',
    height: receipt ? 24 : 30,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'Wiremit',
  );
}
