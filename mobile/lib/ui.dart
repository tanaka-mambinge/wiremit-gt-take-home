import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'cached_request.dart';

abstract final class Palette {
  static const page = Color(0xFFF4F6F3);
  static const ink = Color(0xFF10201A);
  static const muted = Color(0xFF5B6B63);
  static const faint = Color(0xFF8A9A92);
  static const line = Color(0xFFE3E9E5);
  static const divider = Color(0xFFEEF2EF);
  static const lineStrong = Color(0xFFD3DDD7);
  static const deep = Color(0xFF0E3B26);
  static const green = Color(0xFF2FD067);
  static const greenText = Color(0xFF0E7A3C);
  static const tint = Color(0xFFDDF5E6);
  static const mint = Color(0xFFBFE3CD);
  static const error = Color(0xFFC0362A);
  static const errorTint = Color(0xFFFDE3E0);
}

const cardShadow = [
  BoxShadow(
    color: Color(0x8C082618),
    offset: Offset(0, 18),
    blurRadius: 34,
    spreadRadius: -24,
  ),
];
const gutter = EdgeInsets.symmetric(horizontal: 20);

TextStyle type(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = Palette.ink,
}) => GoogleFonts.figtree(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.2,
  letterSpacing: 0,
);

TextStyle display(
  double size, {
  Color color = Palette.ink,
  double spacing = .025,
  double height = 1.15,
  FontWeight weight = FontWeight.w800,
}) =>
    GoogleFonts.bricolageGrotesque(
      fontSize: size,
      color: color,
      height: height,
      letterSpacing: -size * spacing,
    ).copyWith(
      fontWeight: weight,
      fontVariations: [
        FontVariation('wght', weight.value.toDouble()),
        FontVariation('opsz', size.clamp(12.0, 96.0)),
      ],
    );

ThemeData appTheme() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final theme = ThemeData(
    scaffoldBackgroundColor: Palette.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.green,
      primary: Palette.deep,
      surface: Colors.white,
      onSurface: Palette.ink,
      error: Palette.error,
    ),
  );
  return theme.copyWith(
    textTheme: GoogleFonts.figtreeTextTheme(theme.textTheme),
  );
}

double topInset(BuildContext context, double design) =>
    math.max(design, MediaQuery.paddingOf(context).top);

class DesignPage extends StatefulWidget {
  const DesignPage({
    super.key,
    required this.children,
    this.footer,
    this.lightIcons = false,
    this.onRefresh,
  });

  final List<Widget> children;
  final Widget? footer;
  final bool lightIcons;
  final Future<void> Function()? onRefresh;

  @override
  State<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends State<DesignPage> {
  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final light = widget.lightIcons;
    final statusHeight = MediaQuery.paddingOf(context).top;
    final refresh = widget.onRefresh;
    final list = ListView(
      physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 20),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: widget.children,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
        statusBarBrightness: light ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Stack(
        children: [
          SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (event) {
                      if (event.depth == 0) {
                        final scrolled = event.metrics.pixels > 0;
                        if (scrolled != _scrolled) {
                          setState(() => _scrolled = scrolled);
                        }
                      }
                      return false;
                    },
                    child: refresh == null
                        ? list
                        : RefreshIndicator(onRefresh: refresh, child: list),
                  ),
                ),
                ?widget.footer,
              ],
            ),
          ),
          if (_scrolled && statusHeight > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: statusHeight,
              child: IgnorePointer(
                child: ColoredBox(color: light ? Palette.deep : Palette.page),
              ),
            ),
        ],
      ),
    );
  }
}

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
                        painter: _Rings(mark: false),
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

class _Rings extends CustomPainter {
  const _Rings({required this.mark});
  final bool mark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 42, size.height / 34);
    final paint = Paint()
      ..color = Palette.green.withValues(alpha: mark ? 1 : .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = mark ? 2.2 : 1.1;
    canvas.drawCircle(const Offset(17, 17), 15, paint);
    final second = Path()
      ..moveTo(22, 3.6)
      ..arcToPoint(
        const Offset(22, 30.4),
        radius: const Radius.circular(15),
        largeArc: true,
      );
    if (mark) {
      paint
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      second
        ..moveTo(11, 17)
        ..lineTo(11, 11)
        ..lineTo(17, 11)
        ..moveTo(11, 11)
        ..lineTo(23, 23)
        ..moveTo(23, 17)
        ..lineTo(23, 23)
        ..lineTo(17, 23);
    }
    canvas.drawPath(second, paint);
  }

  @override
  bool shouldRepaint(_Rings oldDelegate) => mark != oldDelegate.mark;
}

class WiremitLogo extends StatelessWidget {
  const WiremitLogo({super.key, this.receipt = false});
  final bool receipt;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Wiremit',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRect(
          child: CustomPaint(
            size: Size(receipt ? 33.6 : 42, receipt ? 27.2 : 34),
            painter: const _Rings(mark: true),
          ),
        ),
        SizedBox(width: receipt ? 8 : 10),
        Text(
          'wiremit',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w800,
            fontSize: receipt ? 19.2 : 24,
            letterSpacing: receipt ? -.576 : -.72,
            color: receipt ? const Color(0xFF0A2540) : Colors.white,
          ),
        ),
      ],
    ),
  );
}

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

class Avatar extends StatelessWidget {
  const Avatar(
    this.person, {
    super.key,
    required this.size,
    this.customer = false,
  });
  final Person? person;
  final double size;
  final bool customer;

  @override
  Widget build(BuildContext context) {
    final id = person?.id;
    if (id == null) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: Palette.tint,
        child: Icon(LucideIcons.userRound, size: size / 2, color: Palette.deep),
      );
    }
    final number = switch ((customer, id)) {
      (true, 1) => 4,
      (true, 4) => 1,
      _ => ((id + (customer ? -1 : 3)) % 8) + 1,
    };
    return ClipOval(
      child: Image.asset(
        'assets/avatars/avatar-$number.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 20,
    this.raised = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool raised;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: raised ? cardShadow : null,
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: raised
              ? BorderSide.none
              : const BorderSide(color: Palette.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.all(1),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: Palette.divider),
          children[i],
        ],
      ],
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: type(13, weight: FontWeight.w700, color: Palette.muted),
  );
}

class BlankCard extends StatelessWidget {
  const BlankCard(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.all(18),
    child: Text(message, style: type(14, color: Palette.muted)),
  );
}

class Problem extends StatelessWidget {
  const Problem(this.message, {super.key, this.retry});
  final String message;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: type(14, color: Palette.error),
          semanticsLabel: message,
        ),
        if (retry != null)
          TextButton(onPressed: retry, child: const Text('Try again')),
      ],
    ),
  );
}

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

class WatchRequests extends StatefulWidget {
  const WatchRequests({
    super.key,
    required this.requests,
    required this.builder,
  });

  final List<CachedRequest<Object>> requests;
  final WidgetBuilder builder;

  @override
  State<WatchRequests> createState() => _WatchRequestsState();
}

class _WatchRequestsState extends State<WatchRequests> {
  late final AppLifecycleListener _lifecycle;
  late Listenable _changes;

  @override
  void initState() {
    super.initState();
    _changes = Listenable.merge(widget.requests);
    _refresh();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didUpdateWidget(WatchRequests oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.requests, oldWidget.requests)) {
      _changes = Listenable.merge(widget.requests);
      _refresh();
    }
  }

  void _refresh() {
    for (final request in widget.requests) {
      unawaited(request.refresh());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) => widget.builder(context),
  );
}

class LoadPanel<T extends Object> extends StatelessWidget {
  const LoadPanel({
    super.key,
    required this.data,
    required this.error,
    required this.refresh,
    required this.builder,
    required this.skeleton,
    this.wrapError,
  });

  final T? data;
  final Object? error;
  final Future<void> Function() refresh;
  final Widget skeleton;
  final Widget Function(Widget panel)? wrapError;
  final Widget Function(T data, Widget? warning) builder;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    final error = this.error;
    if (data != null) {
      return builder(
        data,
        error == null
            ? null
            : Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    "Couldn't refresh",
                    style: type(13, color: Palette.muted),
                  ),
                  TextButton(onPressed: refresh, child: const Text('Retry')),
                ],
              ),
      );
    }
    if (error == null) return skeleton;
    final panel = Problem(
      error is ApiError ? error.displayMessage : "Couldn't load this.",
      retry: refresh,
    );
    return wrapError?.call(panel) ?? panel;
  }
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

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
