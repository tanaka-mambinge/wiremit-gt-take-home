import 'package:flutter/material.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../shared/amount_line.dart';
import '../shared/app_theme.dart';
import '../shared/green_header.dart';
import '../shared/skeleton.dart';
import 'transfer_date.dart';
import 'transfer_status.dart';

class Receipt extends StatelessWidget {
  const Receipt({
    super.key,
    required this.transfer,
    required this.customer,
    required this.person,
    this.sent = false,
  });

  final Transfer transfer;
  final Person customer;
  final Person? person;
  final bool sent;

  @override
  Widget build(BuildContext context) {
    final name = person?.fullName ?? 'Recipient unavailable';
    final money = transfer.money;
    final date = transfer.createdAt.toLocal();
    final changed = transfer.statusChangedAt?.toLocal();
    final status = statuses[transfer.status]!;
    final pending = transfer.status == 'PENDING';
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(moneyText(money.amount), style: _receiptAmountStyle),
    );
    return _ReceiptSheet(
      children: [
        if (sent) ...[
          Column(
            spacing: 8,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: pending ? Palette.tint : status.pillBackground,
                child: Icon(
                  status.icon,
                  size: 28,
                  color: pending ? Palette.greenText : status.pillForeground,
                ),
              ),
              Text(
                'Your transfer is ${status.label.toLowerCase()}',
                style: display(22),
                textAlign: TextAlign.center,
              ),
              if (pending)
                Text(
                  'You can still cancel it while it is pending.',
                  style: type(13, color: Palette.muted),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
          const DashedRule(),
          Column(
            children: [
              amount,
              Text(
                'to $name',
                style: type(14, color: Palette.muted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ] else
          Column(
            spacing: 8,
            children: [
              Avatar(person, size: 56),
              Text(
                name,
                style: type(17, weight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              amount,
              DecoratedBox(
                decoration: BoxDecoration(
                  color: status.pillBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      Icon(status.icon, size: 14, color: status.pillForeground),
                      Flexible(
                        child: Text(
                          status.label,
                          style: type(
                            12,
                            color: status.pillForeground,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        const DashedRule(),
        Column(
          spacing: 10,
          children: [
            AmountLine('Amount', moneyText(money.amount)),
            AmountLine('Transfer fee', moneyText(money.fee)),
            AmountLine('Total', moneyText(money.total), size: 18),
          ],
        ),
        const DashedRule(),
        Column(
          spacing: 10,
          children: [
            AmountLine('Phone', person?.displayPhone ?? 'Unavailable'),
            AmountLine('From', customer.fullName),
            AmountLine('Sent', '${day(date)} ${date.year}, ${time(date)}'),
            if (changed != null)
              AmountLine(switch (transfer.status) {
                'PAID' => 'Paid',
                'FAILED' => 'Failed',
                _ => 'Cancelled',
              }, '${day(changed)} ${changed.year}, ${time(changed)}'),
            AmountLine('Transfer number', '${transfer.id}'),
          ],
        ),
      ],
    );
  }
}

TextStyle get _receiptAmountStyle => display(44, spacing: .03, height: 1.1);

class ReceiptSkeleton extends StatelessWidget {
  const ReceiptSkeleton({super.key});

  @override
  Widget build(BuildContext context) => _ReceiptSheet(
    children: [
      Column(
        spacing: 8,
        children: [
          const SkeletonBlock(56, 56, radius: 28),
          SkeletonLine(125, type(17, weight: FontWeight.w700)),
          SkeletonLine(128, _receiptAmountStyle),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: SkeletonLine(78, type(12, weight: FontWeight.w700)),
          ),
        ],
      ),
      const DashedRule(),
      const Column(
        spacing: 10,
        children: [
          AmountLine('', '', loading: true),
          AmountLine('', '', loading: true),
          AmountLine('', '', size: 18, loading: true),
        ],
      ),
      const DashedRule(),
      Column(
        spacing: 10,
        children: [
          for (var i = 0; i < 4; i++) const AmountLine('', '', loading: true),
        ],
      ),
    ],
  );
}

class _ReceiptSheet extends StatelessWidget {
  const _ReceiptSheet({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _ReceiptPaper(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ...children,
          const DashedRule(),
          const SizedBox(
            height: 34,
            child: Center(child: WiremitLogo(receipt: true)),
          ),
        ],
      ),
    ),
  );
}

class _ReceiptPaper extends CustomPainter {
  const _ReceiptPaper();

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / 35;
    final paper = Path()..moveTo(0, 10);
    for (var i = 1; i <= 35; i++) {
      paper.lineTo(i * step, i.isOdd ? 0 : 10);
    }
    for (var i = 35; i >= 0; i--) {
      paper.lineTo(i * step, size.height - (i.isOdd ? 0 : 10));
    }
    paper.close();
    canvas.drawPath(
      paper.shift(const Offset(0, 14)),
      Paint()
        ..color = const Color(0x24082618)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    canvas.drawPath(paper, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ReceiptPaper oldDelegate) => false;
}
