import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';

abstract final class Palette {
  static const page = Color(0xFFF4F6F3);
  static const ink = Color(0xFF10201A);
  static const muted = Color(0xFF5B6B63);
  static const faint = Color(0xFF8A9A92);
  static const line = Color(0xFFE3E9E5);
  static const lineStrong = Color(0xFFD3DDD7);
  static const deep = Color(0xFF0E3B26);
  static const green = Color(0xFF12A150);
  static const greenText = Color(0xFF0E7A3C);
  static const tint = Color(0xFFDDF5E6);
  static const error = Color(0xFFB3261E);

  static const avatarColours = [
    (Color(0xFFFFE7B3), Color(0xFF6B4200)),
    (Color(0xFFD6E8FF), Color(0xFF0B4682)),
    (Color(0xFFFFD8CF), Color(0xFF7D2412)),
    (Color(0xFFE4DCFF), Color(0xFF43308A)),
    (Color(0xFFD3F0E4), Color(0xFF0D5A3F)),
  ];
}

ThemeData appTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  const fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: Palette.lineStrong),
  );
  return ThemeData(
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: Palette.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.green,
      primary: Palette.deep,
      surface: Colors.white,
      onSurface: Palette.ink,
      error: Palette.error,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 54),
        side: const BorderSide(color: Palette.lineStrong),
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      errorMaxLines: 5,
      helperMaxLines: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: Colors.white,
      indicatorColor: Palette.tint,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
        ),
      ),
    ),
  );
}

class DesignPage extends StatelessWidget {
  const DesignPage({super.key, required this.children, this.back, this.footer});

  final List<Widget> children;
  final VoidCallback? back;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        if (back != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: IconButton(
                tooltip: 'Back',
                onPressed: back,
                icon: const Icon(LucideIcons.chevronLeft),
              ),
            ),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, back == null ? 24 : 4, 20, 20),
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                child,
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(width: double.infinity, child: footer),
          ),
      ],
    ),
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.65,
        height: 1.15,
      ),
    ),
  );
}

class WiremitLogo extends StatelessWidget {
  const WiremitLogo({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/wiremit-logo.png',
    width: 120,
    height: 32,
    fit: BoxFit.contain,
    semanticLabel: 'Wiremit',
  );
}

class Avatar extends StatelessWidget {
  const Avatar(this.person, {super.key, this.size = 42});

  final Person person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) =
        Palette.avatarColours[person.id % Palette.avatarColours.length];
    final initials = person.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => String.fromCharCode(part.runes.first).toUpperCase())
        .join();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: bg,
        foregroundColor: fg,
        child: Text(
          initials,
          style: TextStyle(fontSize: size * .33, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Palette.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(height: 1, color: Palette.line),
          child,
        ],
      ],
    ),
  );
}

class PersonRow extends StatelessWidget {
  const PersonRow(this.person, {super.key, this.onTap});

  final Person person;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 64,
    leading: Avatar(person),
    title: Text(
      person.fullName,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    subtitle: Text(person.phone, style: const TextStyle(color: Palette.muted)),
    trailing: onTap == null
        ? null
        : Icon(
            person.pinned ? LucideIcons.pin : LucideIcons.chevronRight,
            color: Palette.muted,
            size: 20,
          ),
    onTap: onTap,
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.error});

  final String label;
  final String value;
  final String? error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Palette.muted, fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        if (error != null) Problem(error!),
      ],
    ),
  );
}

class Problem extends StatelessWidget {
  const Problem(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(message, style: const TextStyle(color: Palette.error)),
  );
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.rows = 3});

  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: ListGroup(
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(radius: 20, backgroundColor: Palette.line),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 112,
                      height: 13,
                      child: ColoredBox(color: Palette.line),
                    ),
                    SizedBox(height: 6),
                    SizedBox(
                      width: 74,
                      height: 10,
                      child: ColoredBox(color: Palette.line),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class LoadPanel<T> extends StatefulWidget {
  const LoadPanel({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(T data, VoidCallback reload) builder;

  @override
  State<LoadPanel<T>> createState() => _LoadPanelState<T>();
}

class _LoadPanelState<T> extends State<LoadPanel<T>> {
  late Future<T> _future = widget.load();

  void _reload() {
    if (!mounted) return;
    final future = widget.load();
    setState(() {
      _future = future;
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Skeleton();
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Problem(
              error is ApiError
                  ? error.otherThan() ?? error.message
                  : "Couldn't load this.",
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _reload, child: const Text('Try again')),
          ],
        );
      }
      return widget.builder(snapshot.requireData, _reload);
    },
  );
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void goBack(BuildContext context) => Navigator.of(context).maybePop();
