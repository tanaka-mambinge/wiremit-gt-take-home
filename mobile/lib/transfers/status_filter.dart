import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'transfer_sheet.dart';
import 'transfer_status.dart';

const _filterChoices = {
  '': (
    label: 'All transfers',
    color: Palette.greenText,
    icon: LucideIcons.list,
    pillBackground: Palette.tint,
    pillForeground: Palette.greenText,
  ),
  ...statuses,
};

class StatusFilter extends StatelessWidget {
  const StatusFilter({
    super.key,
    required this.selected,
    required this.transfers,
    required this.onSelect,
  });

  final String selected;
  final List<Transfer> transfers;
  final ValueChanged<String> onSelect;

  Future<void> _showChoices(BuildContext context) async {
    final counts = {'': transfers.length};
    for (final transfer in transfers) {
      counts.update(transfer.status, (count) => count + 1, ifAbsent: () => 1);
    }
    final choice = await showTransferSheet<String>(
      context,
      (context) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text('Show', style: display(24)),
          ListGroup(
            children: [
              for (final entry in _filterChoices.entries)
                ListTile(
                  selected: selected == entry.key,
                  minTileHeight: 60,
                  leading: CircleAvatar(
                    backgroundColor: entry.value.pillBackground,
                    child: Icon(
                      entry.value.icon,
                      size: 20,
                      color: entry.value.pillForeground,
                    ),
                  ),
                  title: Text(
                    entry.value.label,
                    style: type(15, weight: FontWeight.w700),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      Text(
                        '${counts[entry.key] ?? 0}',
                        style: type(15, color: Palette.muted),
                      ),
                      SizedBox(
                        width: 20,
                        child: selected == entry.key
                            ? const Icon(
                                LucideIcons.check,
                                size: 20,
                                color: Palette.greenText,
                              )
                            : null,
                      ),
                    ],
                  ),
                  onTap: () => Navigator.pop(context, entry.key),
                ),
            ],
          ),
        ],
      ),
    );
    if (context.mounted && choice != null) onSelect(choice);
  }

  @override
  Widget build(BuildContext context) {
    final choice = _filterChoices[selected]!;
    return Semantics(
      button: true,
      child: Surface(
        raised: true,
        radius: 17,
        padding: const EdgeInsets.all(16),
        onTap: () => _showChoices(context),
        child: Row(
          spacing: 12,
          children: [
            Icon(choice.icon, size: 20, color: choice.color),
            Expanded(
              child: Text(
                choice.label,
                style: type(15, weight: FontWeight.w700),
              ),
            ),
            const Icon(LucideIcons.chevronDown, size: 20, color: Palette.muted),
          ],
        ),
      ),
    );
  }
}

class StatusFilterSkeleton extends StatelessWidget {
  const StatusFilterSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Surface(
    raised: true,
    radius: 17,
    padding: const EdgeInsets.all(16),
    child: Row(
      spacing: 12,
      children: [
        const SkeletonBlock(20, 20),
        Expanded(child: SkeletonLine(90, type(15, weight: FontWeight.w700))),
        const SkeletonBlock(20, 20),
      ],
    ),
  );
}
