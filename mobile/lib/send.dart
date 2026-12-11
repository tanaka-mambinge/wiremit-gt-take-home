import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'people.dart';
import 'ui.dart';

enum _Step { who, amount, check, done }

BigInt? _cents(String text) {
  if (!RegExp(r'^(?:[0-9]+(?:\.[0-9]{0,2})?|\.[0-9]{1,2})$').hasMatch(text)) {
    return null;
  }
  final parts = text.split('.');
  final whole = parts.first.isEmpty ? '0' : parts.first;
  final fraction = parts.length == 2 ? parts.last : '';
  return BigInt.parse('$whole${fraction.padRight(2, '0')}');
}

String _decimal(BigInt cents) {
  final digits = cents.toString().padLeft(3, '0');
  final point = digits.length - 2;
  return '${digits.substring(0, point)}.${digits.substring(point)}';
}

class SendScreen extends StatefulWidget {
  const SendScreen({
    super.key,
    required this.api,
    required this.customer,
    required this.onSent,
    this.person,
  });

  final TransfersApi api;
  final Person customer;
  final VoidCallback onSent;
  final Person? person;

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _amount = TextEditingController();
  late Person? _person = widget.person;
  late _Step _step = widget.person == null ? _Step.who : _Step.amount;
  Money? _quote;
  Transfer? _transfer;
  String? _currency;
  ApiError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _choose(Person person) => setState(() {
    _person = person;
    _error = null;
    _step = _Step.amount;
  });

  void _back() {
    if (_busy) return;
    switch (_step) {
      case _Step.who:
      case _Step.done:
        goBack(context);
      case _Step.amount:
        setState(() {
          _step = _Step.who;
          _error = null;
        });
      case _Step.check:
        setState(() {
          _step = _Step.amount;
          final amountError = _error?.field('amount');
          _error = amountError == null
              ? null
              : ApiError('', fields: {'amount': amountError});
        });
    }
  }

  Future<void> _getQuote(Limits limits) async {
    final cents = _cents(_amount.text.trim());
    if (cents == null) {
      setState(
        () => _error = const ApiError(
          '',
          fields: {'amount': 'Enter an amount with up to two decimal places.'},
        ),
      );
      return;
    }
    if (cents < _cents(limits.minimum)! || cents > _cents(limits.maximum)!) {
      setState(
        () => _error = ApiError(
          '',
          fields: {
            'amount':
                'Enter an amount from ${limits.minimum} to ${limits.maximum} ${limits.currency}.',
          },
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await _run(() async {
      final quote = await widget.api.quote(_decimal(cents));
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _currency = limits.currency;
        _step = _Step.check;
      });
    });
  }

  Future<void> _send() => _run(() async {
    final transfer = await widget.api.send(
      widget.customer.id,
      _person!.id,
      _quote!.amount,
    );
    if (!mounted) return;
    setState(() {
      _transfer = transfer;
      _step = _Step.done;
    });
    widget.onSent();
  });

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _amountStep() => [
    const PageTitle('How much are you sending?'),
    ListGroup(children: [PersonRow(_person!)]),
    LoadPanel(
      load: widget.api.limits,
      builder: (limits, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _amount,
            readOnly: _busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: 'Amount',
              suffixText: limits.currency,
              helperText:
                  'From ${limits.minimum} to ${limits.maximum} ${limits.currency}',
              errorText: _error?.field('amount'),
            ),
          ),
          const SizedBox(height: 16),
          if (_error?.otherThan({'amount'}) case final message?) ...[
            Problem(message),
            const SizedBox(height: 12),
          ],
          if (_busy) ...[const Skeleton(rows: 1), const SizedBox(height: 12)],
          FilledButton(
            onPressed: _busy ? null : () => _getQuote(limits),
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  ];

  List<Widget> _checkStep() => [
    const PageTitle('Check your transfer'),
    ListGroup(
      children: [
        InfoRow('To', _person!.fullName, error: _error?.field('recipientId')),
        InfoRow(
          'From',
          widget.customer.fullName,
          error: _error?.field('customerId'),
        ),
      ],
    ),
    ListGroup(
      children: [
        InfoRow(
          'Amount',
          '${_quote!.amount} $_currency',
          error: _error?.field('amount'),
        ),
        InfoRow('Transfer fee', '${_quote!.fee} $_currency'),
        InfoRow('Total', '${_quote!.total} $_currency'),
      ],
    ),
    if (_error?.otherThan({'amount', 'customerId', 'recipientId'})
        case final message?)
      Problem(message),
    if (_busy) const Skeleton(rows: 1),
  ];

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy && (_step == _Step.who || _step == _Step.done),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: Scaffold(
      body: DesignPage(
        back: _step == _Step.done ? null : _back,
        footer: switch (_step) {
          _Step.check => FilledButton(
            onPressed: _busy ? null : _send,
            child: const Text('Send money'),
          ),
          _Step.done => FilledButton(
            onPressed: () => goBack(context),
            child: const Text('Done'),
          ),
          _ => null,
        },
        children: switch (_step) {
          _Step.who => [
            const PageTitle('Who are you sending to?'),
            RecipientList(
              api: widget.api,
              customerId: widget.customer.id,
              onChoose: _choose,
            ),
          ],
          _Step.amount => _amountStep(),
          _Step.check => _checkStep(),
          _Step.done => [
            const Center(
              child: CircleAvatar(
                radius: 32,
                backgroundColor: Palette.tint,
                child: Icon(
                  LucideIcons.check,
                  size: 30,
                  color: Palette.greenText,
                ),
              ),
            ),
            const Center(child: PageTitle('Your transfer is pending')),
            ListGroup(
              children: [
                InfoRow('To', _person!.fullName),
                InfoRow('Amount', '${_transfer!.money.amount} $_currency'),
              ],
            ),
          ],
        },
      ),
    ),
  );
}
