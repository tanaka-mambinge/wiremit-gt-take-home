import 'package:flutter/material.dart';

import '../data/api.dart';
import '../shared/amount_line.dart';
import '../shared/app_theme.dart';
import '../shared/surfaces.dart';

class CostCard extends StatelessWidget {
  const CostCard({
    super.key,
    required this.person,
    required this.quote,
    this.editing = false,
    this.loading = false,
  });
  final Person person;
  final Money? quote;
  final bool editing;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final money = quote;
    return Surface(
      radius: editing ? 22 : 20,
      raised: editing,
      padding: EdgeInsets.symmetric(
        horizontal: editing ? 20 : 18,
        vertical: 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AmountLine(
            '${person.firstName} gets',
            money == null ? '' : moneyText(money.amount),
            size: 15,
            weight: FontWeight.w800,
            loading: loading,
          ),
          AmountLine(
            'Transfer fee',
            money == null ? '' : moneyText(money.fee),
            size: 15,
            weight: FontWeight.w800,
            loading: loading,
            note: editing ? r'3%, at least $2.00' : null,
          ),
          if (editing)
            const DashedRule(thickness: 1)
          else
            const Divider(height: 1, thickness: 1, color: Palette.divider),
          AmountLine(
            'You pay',
            money == null ? '' : moneyText(money.total),
            size: editing ? 19 : 24,
            heading: !editing,
            weight: FontWeight.w800,
            loading: loading,
            darkLabel: true,
          ),
        ],
      ),
    );
  }
}
