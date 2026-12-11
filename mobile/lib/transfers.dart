import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'ui.dart';

const _statuses = {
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

const _filterChoices = {
  '': (
    label: 'All transfers',
    color: Palette.greenText,
    icon: LucideIcons.list,
    pillBackground: Palette.tint,
    pillForeground: Palette.greenText,
  ),
  ..._statuses,
};

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _day(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String _time(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

int transferTotal(Iterable<Transfer> transfers) => transfers.fold(
  0,
  (total, transfer) => total + centsOf(transfer.money.amount)!,
);

class TransfersHeader extends StatelessWidget {
  const TransfersHeader({super.key, required this.transfers});
  final List<Transfer> transfers;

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
              Expanded(child: _tile(_statuses['PAID']!.label, 'PAID')),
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
            Icon(_statuses[status]!.icon, size: 14, color: Palette.mint),
            Flexible(
              child: Text(label, style: type(13, color: Palette.mint)),
            ),
          ],
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            dollars(
              transferTotal(transfers.where((item) => item.status == status)),
            ),
            style: display(24, spacing: .02, height: 1.2, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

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
    final choice = await _showTransferSheet<String>(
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
    final status = _statuses[transfer.status]!;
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
                                  ', ${DateUtils.isSameDay(date, now) ? _time(date) : _day(date)}',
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

class AmountLine extends StatelessWidget {
  const AmountLine(
    this.label,
    this.value, {
    super.key,
    this.size = 14,
    this.weight = FontWeight.w700,
    this.note,
    this.heading = false,
    this.darkLabel = false,
  });

  final String label;
  final String value;
  final double size;
  final FontWeight weight;
  final String? note;
  final bool heading;
  final bool darkLabel;

  @override
  Widget build(BuildContext context) {
    final labelColor = darkLabel ? Palette.ink : Palette.muted;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 12,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                label,
                style: heading
                    ? display(
                        size,
                        color: labelColor,
                        spacing: 0,
                        weight: FontWeight.w700,
                      )
                    : type(size, color: labelColor),
              ),
              if (note != null)
                Text(note!, style: type(12.5, color: labelColor)),
            ],
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: heading
                ? display(size, spacing: 0)
                : type(size, weight: weight),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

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
    final status = _statuses[transfer.status]!;
    final pending = transfer.status == 'PENDING';
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        moneyText(money.amount),
        style: display(44, spacing: .03, height: 1.1),
      ),
    );
    return CustomPaint(
      painter: const _ReceiptPaper(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            if (sent) ...[
              Column(
                spacing: 8,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: pending
                        ? Palette.tint
                        : status.pillBackground,
                    child: Icon(
                      status.icon,
                      size: 28,
                      color: pending
                          ? Palette.greenText
                          : status.pillForeground,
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
                          Icon(
                            status.icon,
                            size: 14,
                            color: status.pillForeground,
                          ),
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
                AmountLine(
                  'Date',
                  '${_day(date)} ${date.year}, ${_time(date)}',
                ),
                AmountLine('Transfer number', '${transfer.id}'),
              ],
            ),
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

class TransferDetail extends StatefulWidget {
  const TransferDetail({
    super.key,
    required this.api,
    required this.id,
    required this.customer,
    required this.person,
  });

  final TransfersApi api;
  final int id;
  final Person customer;
  final Person? person;

  @override
  State<TransferDetail> createState() => _TransferDetailState();
}

class _TransferDetailState extends State<TransferDetail> {
  late Future<Transfer> _transfer = widget.api.transfer(widget.id);
  bool _busy = false;
  String? _error;

  void _reload() {
    final future = widget.api.transfer(widget.id);
    setState(() {
      _transfer = future;
    });
  }

  Future<void> _cancel() async {
    if (_busy) return;
    final confirmed = await _showTransferSheet<bool>(
      context,
      (context) => const _CancelTransferSheet(),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final transfer = await widget.api.cancel(widget.id);
      if (mounted) {
        setState(() {
          _transfer = Future.value(transfer);
        });
      }
    } on ApiError catch (error) {
      if (mounted) {
        setState(() => _error = error.displayMessage);
        _reload();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      body: FutureBuilder<Transfer>(
        future: _transfer,
        builder: (context, snapshot) {
          final transfer = snapshot.data;
          return DesignPage(
            footer: transfer?.status == 'PENDING'
                ? PageFoot(
                    PageButton(
                      _busy ? 'Cancelling…' : 'Cancel transfer',
                      outlined: true,
                      onPressed:
                          _busy ||
                              snapshot.connectionState != ConnectionState.done
                          ? null
                          : _cancel,
                    ),
                  )
                : null,
            children: [
              PageTop(
                () => Navigator.maybePop(context),
                title: 'Transfer details',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (snapshot.hasError)
                      Problem(
                        snapshot.error is ApiError
                            ? (snapshot.error as ApiError).displayMessage
                            : "Couldn't load the transfer.",
                        retry: _reload,
                      )
                    else if (transfer == null)
                      const Loading()
                    else
                      Receipt(
                        transfer: transfer,
                        customer: widget.customer,
                        person: widget.person,
                      ),
                    if (_error != null) Problem(_error!),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

Future<T?> _showTransferSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: builder(context),
        ),
      ),
    );

class _CancelTransferSheet extends StatelessWidget {
  const _CancelTransferSheet();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      const CircleAvatar(
        radius: 28,
        backgroundColor: Palette.errorTint,
        child: Icon(LucideIcons.x, size: 26, color: Palette.error),
      ),
      Column(
        spacing: 6,
        children: [
          Text(
            'Cancel this transfer?',
            style: display(24),
            textAlign: TextAlign.center,
          ),
          Text(
            'The money will no longer be sent.',
            style: type(15, color: Palette.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      Column(
        spacing: 10,
        children: [
          PageButton(
            'Yes, cancel transfer',
            destructive: true,
            onPressed: () => Navigator.pop(context, true),
          ),
          PageButton(
            'Keep transfer',
            outlined: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    ],
  );
}
