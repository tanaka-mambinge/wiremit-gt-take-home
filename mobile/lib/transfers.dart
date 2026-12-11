import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'ui.dart';

const _statusLabels = {
  'PENDING': 'Pending',
  'PAID': 'Paid',
  'FAILED': 'Failed',
  'CANCELLED': 'Cancelled',
};

String _date(BuildContext context, Transfer transfer) =>
    MaterialLocalizations.of(
      context,
    ).formatMediumDate(transfer.createdAt.toLocal());

class TransfersScreen extends StatefulWidget {
  const TransfersScreen({
    super.key,
    required this.api,
    required this.customerId,
  });

  final TransfersApi api;
  final int customerId;

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  String _status = '';

  @override
  Widget build(BuildContext context) => DesignPage(
    children: [
      const PageTitle('Transfers'),
      InputDecorator(
        decoration: const InputDecoration(labelText: 'Status'),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            isDense: true,
            value: _status,
            icon: const Icon(LucideIcons.chevronDown),
            items: [
              const DropdownMenuItem(value: '', child: Text('All transfers')),
              for (final entry in _statusLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (status) => setState(() => _status = status!),
          ),
        ),
      ),
      TransferFeed(
        key: ValueKey(_status),
        api: widget.api,
        customerId: widget.customerId,
        status: _status.isEmpty ? null : _status,
      ),
    ],
  );
}

class TransferFeed extends StatelessWidget {
  const TransferFeed({
    super.key,
    required this.api,
    required this.customerId,
    this.status,
    this.sendAgain,
  });

  final TransfersApi api;
  final int customerId;
  final String? status;
  final ValueChanged<Person>? sendAgain;

  Future<({List<Transfer> transfers, List<Person> people})> _load() async {
    final results = await Future.wait<Object>([
      api.transfers(customerId, status: status),
      api.recipients(customerId),
    ]);
    return (
      transfers: results[0] as List<Transfer>,
      people: results[1] as List<Person>,
    );
  }

  @override
  Widget build(BuildContext context) => LoadPanel(
    load: _load,
    builder: (data, reload) {
      final byId = {for (final person in data.people) person.id: person};
      final pinned = data.people.where((person) => person.pinned);
      final rows = sendAgain == null ? data.transfers : data.transfers.take(3);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sendAgain != null && pinned.isNotEmpty) ...[
            const _SectionLabel('Send again'),
            ListGroup(
              children: [
                for (final person in pinned)
                  PersonRow(person, onTap: () => sendAgain!(person)),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (sendAgain != null) const _SectionLabel('Recent activity'),
          if (rows.isEmpty)
            Text(
              status == null
                  ? 'No transfers yet.'
                  : 'No transfers with this status.',
            )
          else
            ListGroup(
              children: [
                for (final transfer in rows)
                  _TransferRow(
                    key: ValueKey(transfer.id),
                    transfer: transfer,
                    person: byId[transfer.recipientId],
                    onTap: () async {
                      await openPage<void>(
                        context,
                        TransferDetail(api: api, id: transfer.id, people: byId),
                      );
                      reload();
                    },
                  ),
              ],
            ),
        ],
      );
    },
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Palette.muted,
      ),
    ),
  );
}

class _TransferRow extends StatelessWidget {
  const _TransferRow({
    super.key,
    required this.transfer,
    required this.person,
    required this.onTap,
  });

  final Transfer transfer;
  final Person? person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 72,
    onTap: onTap,
    leading: person == null
        ? const CircleAvatar(child: Icon(LucideIcons.userRound))
        : Avatar(person!),
    title: Text(
      person?.fullName ?? 'Recipient unavailable',
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      _date(context, transfer),
      style: const TextStyle(color: Palette.muted),
    ),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${transfer.money.amount} USD',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        _StatusChip(transfer.status),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      'PENDING' => (const Color(0xFFE4EEFB), const Color(0xFF1D4F8C)),
      'PAID' => (const Color(0xFFE1F4E8), const Color(0xFF0C6A34)),
      'FAILED' => (const Color(0xFFFDE3E0), Palette.error),
      _ => (const Color(0xFFECEFED), Palette.muted),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          _statusLabels[status] ?? status,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

class TransferDetail extends StatefulWidget {
  const TransferDetail({
    super.key,
    required this.api,
    required this.id,
    required this.people,
  });

  final TransfersApi api;
  final int id;
  final Map<int, Person> people;

  @override
  State<TransferDetail> createState() => _TransferDetailState();
}

class _TransferDetailState extends State<TransferDetail> {
  Transfer? _updated;
  bool _busy = false;
  String? _error;

  Future<void> _cancel(VoidCallback reload) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this transfer?'),
        content: const Text('The money will no longer be sent.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep transfer'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, cancel transfer'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final transfer = await widget.api.cancel(widget.id);
      if (mounted) setState(() => _updated = transfer);
    } on ApiError catch (error) {
      if (mounted) {
        setState(() => _error = error.otherThan());
        reload();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      body: DesignPage(
        back: () => goBack(context),
        children: [
          const PageTitle('Transfer details'),
          LoadPanel(
            load: () => widget.api.transfer(widget.id),
            builder: (original, reload) {
              final transfer = _updated ?? original;
              final person = widget.people[transfer.recipientId];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _StatusChip(transfer.status),
                  ),
                  const SizedBox(height: 12),
                  ListGroup(
                    children: [
                      InfoRow(
                        'To',
                        person?.fullName ?? 'Recipient unavailable',
                      ),
                      InfoRow('Date', _date(context, transfer)),
                      InfoRow('Amount', '${transfer.money.amount} USD'),
                      InfoRow('Transfer fee', '${transfer.money.fee} USD'),
                      InfoRow('Total', '${transfer.money.total} USD'),
                    ],
                  ),
                  if (transfer.status == 'PENDING') ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _busy ? null : () => _cancel(reload),
                      child: const Text('Cancel transfer'),
                    ),
                  ],
                  if (_busy) ...[
                    const SizedBox(height: 12),
                    const Skeleton(rows: 1),
                  ],
                ],
              );
            },
          ),
          if (_error != null) Problem(_error!),
        ],
      ),
    ),
  );
}
