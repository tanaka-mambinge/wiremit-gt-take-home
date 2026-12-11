import 'package:flutter/material.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../shared/app_theme.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'transfer_date.dart';
import 'transfer_status.dart';

class TransferListSkeleton extends StatelessWidget {
  const TransferListSkeleton({super.key, this.grouped = false});

  final bool grouped;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      if (grouped) SkeletonLine(56, type(13, weight: FontWeight.w700)),
      ListGroup(
        children: [
          for (final width in [64.0, 54.0, 60.0])
            SkeletonListRow(
              avatarSize: 46,
              height: 70,
              badge: true,
              trailing: SkeletonBlock(width, 12),
            ),
        ],
      ),
    ],
  );
}

class TransferFeed extends StatelessWidget {
  const TransferFeed({
    super.key,
    required this.transfers,
    required this.people,
    required this.open,
    required this.recent,
    required this.status,
  });

  final List<Transfer> transfers;
  final Map<int, Person> people;
  final ValueChanged<Transfer> open;
  final bool recent;
  final String status;

  Widget _list(Iterable<Transfer> items, DateTime now) => ListGroup(
    children: [
      for (final item in items)
        _TransferRow(item, people[item.recipientId], now, () => open(item)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (transfers.isEmpty) return const BlankCard('No transfers yet.');
    if (recent) return _list(transfers.take(3), now);
    final items = status.isEmpty
        ? transfers
        : transfers.where((item) => item.status == status);
    if (items.isEmpty) return const BlankCard('No transfers with this status.');
    final today = items.where(
      (item) => DateUtils.isSameDay(item.createdAt.toLocal(), now),
    );
    final earlier = items.where(
      (item) => !DateUtils.isSameDay(item.createdAt.toLocal(), now),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (today.isNotEmpty) ...[
          const SectionLabel('Today'),
          _list(today, now),
        ],
        if (earlier.isNotEmpty) ...[
          const SectionLabel('Earlier'),
          _list(earlier, now),
        ],
      ],
    );
  }
}

class _TransferRow extends StatelessWidget {
  const _TransferRow(this.transfer, this.person, this.now, this.onTap);
  final Transfer transfer;
  final Person? person;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = statuses[transfer.status]!;
    final date = transfer.createdAt.toLocal();
    final struck =
        transfer.status == 'CANCELLED' || transfer.status == 'FAILED';
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 70),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: LayoutBuilder(
            builder: (context, bounds) => Row(
              spacing: 12,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Avatar(person, size: 46),
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: status.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(status.icon, size: 12, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        person?.fullName ?? 'Recipient unavailable',
                        style: type(15, weight: FontWeight.w700),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: status.label,
                              style: type(
                                13,
                                weight: FontWeight.w700,
                                color: status.color,
                              ),
                            ),
                            TextSpan(
                              text:
                                  ', ${DateUtils.isSameDay(date, now) ? time(date) : day(date)}',
                            ),
                          ],
                        ),
                        style: type(13, color: Palette.muted),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: bounds.maxWidth * .36),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      moneyText(transfer.money.amount),
                      style:
                          type(
                            17,
                            weight: FontWeight.w800,
                            color: struck ? Palette.faint : Palette.ink,
                          ).copyWith(
                            decoration: struck
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: Palette.faint,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
