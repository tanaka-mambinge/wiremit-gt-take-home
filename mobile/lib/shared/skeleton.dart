import 'package:flutter/material.dart';

import 'app_theme.dart';

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  late final _opacity = _controller
      .drive(CurveTween(curve: Curves.easeInOut))
      .drive(Tween(begin: .6, end: 1.0));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    liveRegion: true,
    excludeSemantics: true,
    child: IgnorePointer(
      child: _SkeletonPulse(opacity: _opacity, child: widget.child),
    ),
  );
}

class _SkeletonPulse extends InheritedWidget {
  const _SkeletonPulse({required this.opacity, required super.child});

  final Animation<double> opacity;

  @override
  bool updateShouldNotify(_SkeletonPulse oldWidget) =>
      opacity != oldWidget.opacity;
}

class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock(
    this.width,
    this.height, {
    super.key,
    this.radius = 6,
    this.light = false,
  });

  final double width;
  final double height;
  final double radius;
  final bool light;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: context
        .dependOnInheritedWidgetOfExactType<_SkeletonPulse>()!
        .opacity,
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: light ? const Color(0x52FFFFFF) : Palette.lineStrong,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class SkeletonLine extends StatelessWidget {
  const SkeletonLine(this.width, this.style, {super.key, this.light = false});

  final double width;
  final TextStyle style;
  final bool light;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.centerLeft,
    children: [
      Text(' ', style: style.copyWith(color: Colors.transparent)),
      SkeletonBlock(
        width,
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * .56,
        light: light,
      ),
    ],
  );
}

class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({
    super.key,
    required this.avatarSize,
    required this.height,
    required this.trailing,
    this.badge = false,
  });

  final double avatarSize;
  final double height;
  final Widget trailing;
  final bool badge;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        spacing: 12,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              SkeletonBlock(avatarSize, avatarSize, radius: avatarSize / 2),
              if (badge)
                const Positioned(
                  right: -3,
                  bottom: -3,
                  child: SkeletonBlock(20, 20, radius: 10),
                ),
            ],
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                SkeletonLine(104, type(15, weight: FontWeight.w700)),
                SkeletonLine(80, type(13)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    ),
  );
}
