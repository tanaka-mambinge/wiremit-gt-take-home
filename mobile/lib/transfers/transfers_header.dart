import 'package:flutter/material.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/green_header.dart';
import '../shared/skeleton.dart';
import 'transfer_status.dart';

int transferTotal(Iterable<Transfer> transfers) => transfers.fold(
  0,
  (total, transfer) => total + centsOf(transfer.money.amount)!,
);

class TransfersHeader extends StatelessWidget {
  const TransfersHeader({
    super.key,
    required this.transfers,
    this.loading = false,
  });
  final List<Transfer> transfers;
  final bool loading;

  @override
  Widget build(BuildContext context) => GreenHeader(
    overlap: 26,
    ringTop: -30,
    ringRight: -70,
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, topInset(context, 30), 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Text('Transfers', style: display(28, color: Colors.white)),
          Row(
            spacing: 10,
            children: [
              Expanded(child: _tile('On its way', 'PENDING')),
              Expanded(child: _tile(statuses['PAID']!.label, 'PAID')),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _tile(String label, String status) => Container(
    decoration: BoxDecoration(
      color: const Color(0x1AFFFFFF),
      borderRadius: BorderRadius.circular(18),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          spacing: 6,
          children: [
            Icon(statuses[status]!.icon, size: 14, color: Palette.mint),
            Flexible(
              child: Text(label, style: type(13, color: Palette.mint)),
            ),
          ],
        ),
        if (loading)
          Skeleton(child: SkeletonLine(68, _totalStyle, light: true))
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              dollars(
                transferTotal(transfers.where((item) => item.status == status)),
              ),
              style: _totalStyle,
            ),
          ),
      ],
    ),
  );

  TextStyle get _totalStyle =>
      display(24, spacing: .02, height: 1.2, color: Colors.white);
}
