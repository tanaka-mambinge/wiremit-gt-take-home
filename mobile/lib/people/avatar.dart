import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';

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
