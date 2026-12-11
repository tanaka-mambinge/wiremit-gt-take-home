import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
