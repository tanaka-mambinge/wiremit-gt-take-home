import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../shared/app_theme.dart';

const statuses = {
  'PENDING': (
    label: 'Pending',
    color: Color(0xFF1B62C4),
    icon: LucideIcons.clock,
    pillBackground: Color(0xFFE3EEFC),
    pillForeground: Color(0xFF1B52A0),
  ),
  'PAID': (
    label: 'Paid',
    color: Color(0xFF0E8A43),
    icon: LucideIcons.check,
    pillBackground: Palette.tint,
    pillForeground: Palette.greenText,
  ),
  'CANCELLED': (
    label: 'Cancelled',
    color: Color(0xFF6C7972),
    icon: LucideIcons.x,
    pillBackground: Palette.divider,
    pillForeground: Palette.muted,
  ),
  'FAILED': (
    label: 'Failed',
    color: Palette.error,
    icon: LucideIcons.exclamationMark,
    pillBackground: Palette.errorTint,
    pillForeground: Palette.error,
  ),
};
