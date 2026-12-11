import 'dart:async';

import 'package:flutter/material.dart';

import '../data/api.dart';
import '../people/recipient_list.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/page_controls.dart';
import '../shared/request_panel.dart';
import '../shared/skeleton.dart';
import '../transfers/receipt.dart';
import 'amount_page.dart';
import 'check_page.dart';

enum _Step { who, amount, check, done }

class SendScreen extends StatefulWidget {
  const SendScreen({
    super.key,
    required this.api,
    required this.customer,
    this.person,
  });

  final TransfersApi api;
  final Person customer;
  final Person? person;

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _amount = TextEditingController();
  late Person? _person = widget.person;
  late _Step _step = widget.person == null ? _Step.who : _Step.amount;

  Timer? _debounce;
  int _quoteVersion = 0;
  Money? _quote;
  bool _quoting = false;
  String? _quoteError;
  Transfer? _transfer;
  String? _sendError;
  bool _sending = false;

  bool get _canLeave =>
      !_sending &&
      (_step == _Step.who ||
          _step == _Step.done ||
          (_step == _Step.amount && widget.person != null));

  @override
  void dispose() {
    _debounce?.cancel();
    _amount.dispose();
    super.dispose();
  }

  void _choose(Person person) {
    FocusScope.of(context).unfocus();
    setState(() {
      _person = person;
      _step = _Step.amount;
    });
  }

  void _back() {
    if (_canLeave) {
      Navigator.pop(context);
    } else if (!_sending) {
      setState(() => _step = _step == _Step.check ? _Step.amount : _Step.who);
    }
  }

  int? _validCents(Limits limits) {
    final cents = centsOf(_amount.text.trim());
    if (cents == null ||
        cents < centsOf(limits.minimum)! ||
        cents > centsOf(limits.maximum)!) {
      return null;
    }
    return cents;
  }

  void _updateQuote(Limits limits) {
    _debounce?.cancel();
    final version = ++_quoteVersion;
    final cents = _validCents(limits);
    setState(() {
      // keep the last figures on screen while a new fee is fetched
      if (cents == null) _quote = null;
      _quoteError = null;
      _quoting = cents != null;
    });
    if (cents != null) {
      _debounce = Timer(const Duration(milliseconds: 250), () async {
        try {
          final quote = await widget.api.quote(decimalAmount(cents));
          if (!mounted || version != _quoteVersion) return;
          setState(() {
            _quote = quote;
            _quoting = false;
          });
        } on ApiError catch (error) {
          if (!mounted || version != _quoteVersion) return;
          setState(() {
            _quote = null;
            _quoteError = error.displayMessage;
            _quoting = false;
          });
        }
      });
    }
  }

  void _continue() {
    if (_quote == null || _quoting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sendError = null;
      _step = _Step.check;
    });
  }

  Future<void> _send() async {
    if (_sending || _step != _Step.check) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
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
    } on ApiError catch (error) {
      if (mounted) setState(() => _sendError = error.displayMessage);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _whoPage() {
    final people = widget.api.recipients(widget.customer.id);
    return DesignPage(
      key: const ValueKey(_Step.who),
      children: [
        PageTop(_back),
        Padding(
          padding: gutter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text('Who are you\nsending to?', style: display(28)),
              LoadPanel(
                data: people.data,
                error: people.error,
                refresh: people.refresh,
                skeleton: const Skeleton(
                  child: RecipientListSkeleton(choosing: true),
                ),
                builder: (people, warning) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?warning,
                    RecipientList(people: people, onChoose: _choose),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _amountPage() {
    final request = widget.api.limits;
    final limits = request.data;
    final validAmount = limits != null && _validCents(limits) != null;
    return AmountPage(
      pageKey: const ValueKey(_Step.amount),
      person: _person!,
      controller: _amount,
      limits: limits,
      limitsError: request.error,
      refreshLimits: request.refresh,
      invalidAmount: _amount.text.isNotEmpty && !validAmount,
      quote: _quote,
      quoting: _quoting,
      quoteError: _quoteError,
      onBack: _back,
      onContinue: _quote != null && !_quoting && validAmount ? _continue : null,
      onUpdateQuote: _updateQuote,
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _canLeave,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_canLeave) _back();
    },
    child: Scaffold(
      body: WatchRequests(
        requests: [
          if (_step == _Step.who) widget.api.recipients(widget.customer.id),
          if (_step == _Step.amount || _step == _Step.check) widget.api.limits,
        ],
        builder: (context) => switch (_step) {
          _Step.who => _whoPage(),
          _Step.amount => _amountPage(),
          _Step.check => CheckPage(
            pageKey: const ValueKey(_Step.check),
            person: _person!,
            customer: widget.customer,
            quote: _quote!,
            sending: _sending,
            sendError: _sendError,
            onBack: _back,
            onSend: _send,
          ),
          _Step.done => DesignPage(
            key: const ValueKey(_Step.done),
            footer: PageFoot(PageButton('Done', onPressed: _back)),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, topInset(context, 28), 20, 0),
                child: Receipt(
                  transfer: _transfer!,
                  customer: widget.customer,
                  person: _person,
                  sent: true,
                ),
              ),
            ],
          ),
        },
      ),
    ),
  );
}
