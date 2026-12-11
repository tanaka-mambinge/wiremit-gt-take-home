import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../shared/app_theme.dart';

class BottomBar extends StatelessWidget {
  const BottomBar(this.selected, this.onSelect, {super.key});
  final int selected;
  final ValueChanged<int> onSelect;

  static const _tabs = [
    ('Home', LucideIcons.house),
    ('Transfers', LucideIcons.arrowLeftRight),
    ('People', LucideIcons.users),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x61082618),
            offset: Offset(0, 18),
            blurRadius: 34,
            spreadRadius: -14,
          ),
          BoxShadow(
            color: Color(0x14082618),
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          spacing: 4,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  button: true,
                  child: Material(
                    color: selected == i ? Palette.deep : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          spacing: 3,
                          children: [
                            Icon(
                              _tabs[i].$2,
                              size: 24,
                              color: selected == i
                                  ? Colors.white
                                  : Palette.muted,
                            ),
                            Text(
                              _tabs[i].$1,
                              style: type(
                                11.5,
                                weight: FontWeight.w700,
                                color: selected == i
                                    ? Colors.white
                                    : Palette.muted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
