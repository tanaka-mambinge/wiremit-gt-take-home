import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../shared/app_theme.dart';
import '../shared/green_header.dart';
import '../shared/page_controls.dart';
import '../shared/skeleton.dart';
import '../transfers/transfers_header.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.customer,
    required this.transfers,
    required this.loading,
    required this.topPadding,
    required this.onSwitchAccount,
    required this.onSend,
  });

  final Person customer;
  final List<Transfer>? transfers;
  final bool loading;
  final double topPadding;
  final VoidCallback onSwitchAccount;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final pending = transfers
        ?.where((item) => item.status == 'PENDING')
        .toList();
    final amountStyle = display(46, spacing: .035, color: Colors.white);
    final countStyle = type(14, color: Palette.mint);
    return GreenHeader(
      overlap: 38,
      ringTop: 40,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, topPadding, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 22,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: WiremitLogo(),
                  ),
                ),
                Semantics(
                  container: true,
                  button: true,
                  label: 'Switch account',
                  child: InkWell(
                    onTap: onSwitchAccount,
                    customBorder: const CircleBorder(),
                    child: Avatar(customer, size: 40, customer: true),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${customer.firstName}',
                  style: type(15, color: Palette.mint),
                ),
                if (loading)
                  Skeleton(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonLine(144, amountStyle, light: true),
                        SkeletonLine(150, countStyle, light: true),
                      ],
                    ),
                  )
                else ...[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      pending == null ? '' : dollars(transferTotal(pending)),
                      style: amountStyle,
                    ),
                  ),
                  Text(
                    pending == null
                        ? ''
                        : 'on its way in ${pending.length} ${pending.length == 1 ? 'transfer' : 'transfers'}',
                    style: countStyle,
                  ),
                ],
              ],
            ),
            PageButton(
              'Send money',
              onPressed: onSend,
              icon: LucideIcons.send,
              bright: true,
            ),
          ],
        ),
      ),
    );
  }
}
