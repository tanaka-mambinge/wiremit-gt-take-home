import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_theme.dart';

class BackControl extends StatelessWidget {
  const BackControl(this.onPressed, {super.key, this.light = false});
  final VoidCallback onPressed;
  final bool light;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Back',
    onPressed: onPressed,
    icon: Icon(
      LucideIcons.arrowLeft,
      size: 22,
      color: light ? Colors.white : Palette.ink,
    ),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(44),
      minimumSize: const Size.square(44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
    ),
  );
}

class PageTop extends StatelessWidget {
  const PageTop(this.back, {super.key, this.title});
  final VoidCallback back;
  final String? title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      10,
      math.max(16, MediaQuery.paddingOf(context).top - 8),
      10,
      10,
    ),
    child: Row(
      children: [
        BackControl(back),
        if (title != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Text(title!, style: type(16, weight: FontWeight.w700)),
          ),
        ],
      ],
    ),
  );
}

class PageButton extends StatelessWidget {
  const PageButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.bright = false,
    this.outlined = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool bright;
  final bool outlined;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
    );
    return outlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              shape: shape,
              side: const BorderSide(color: Color(0xFFCFD9D3), width: 1.5),
              backgroundColor: Colors.white,
              foregroundColor: Palette.deep,
              textStyle: type(16, weight: FontWeight.w700),
            ),
            child: content,
          )
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              shape: shape,
              backgroundColor: destructive
                  ? Palette.error
                  : bright
                  ? Palette.green
                  : Palette.deep,
              foregroundColor: bright ? const Color(0xFF06251A) : Colors.white,
              textStyle: type(16, weight: FontWeight.w700),
            ),
            child: content,
          );
  }
}

class PageFoot extends StatelessWidget {
  const PageFoot(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), child: child);
}
