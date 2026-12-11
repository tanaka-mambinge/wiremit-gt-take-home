import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'people.dart';
import 'transfers.dart';
import 'ui.dart';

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
    final person = _person!;
    return DesignPage(
      key: const ValueKey(_Step.amount),
      footer: PageFoot(
        PageButton(
          'Continue',
          onPressed:
              _quote == null ||
                  _quoting ||
                  limits == null ||
                  _validCents(limits) == null
              ? null
              : _continue,
        ),
      ),
      children: [
        PageTop(_back),
        Padding(
          padding: gutter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              Text(
                'How much?',
                style: display(28),
                textAlign: TextAlign.center,
              ),
              Center(
                child: Surface(
                  radius: 999,
                  padding: const EdgeInsets.fromLTRB(7, 7, 17, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      Avatar(person, size: 32),
                      Flexible(
                        child: Text(
                          person.fullName,
                          style: type(15, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              LoadPanel(
                data: limits,
                error: request.error,
                refresh: request.refresh,
                skeleton: Skeleton(
                  child: _amountForm(
                    field: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 92),
                        child: SkeletonLine(88, _amountStyle),
                      ),
                    ),
                    range: Center(child: SkeletonLine(170, type(14))),
                    cost: _CostCard(
                      person: person,
                      quote: null,
                      editing: true,
                      loading: true,
                    ),
                  ),
                ),
                builder: (limits, warning) => _amountForm(
                  warning: warning,
                  field: _AmountField(_amount, () => _updateQuote(limits)),
                  range: Text(
                    'From ${moneyText(limits.minimum)} to ${moneyText(limits.maximum)}',
                    textAlign: TextAlign.center,
                    style: type(
                      14,
                      color:
                          _amount.text.isNotEmpty && _validCents(limits) == null
                          ? Palette.error
                          : Palette.muted,
                    ),
                  ),
                  cost: AnimatedOpacity(
                    opacity: _quoting ? .45 : 1,
                    duration: const Duration(milliseconds: 150),
                    child: _CostCard(
                      person: person,
                      quote: _quote,
                      editing: true,
                    ),
                  ),
                  problem: _quoteError == null
                      ? null
                      : Problem(
                          _quoteError!,
                          retry: () => _updateQuote(limits),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _amountForm({
    required Widget field,
    required Widget range,
    required Widget cost,
    Widget? warning,
    Widget? problem,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: [
      ?warning,
      Padding(padding: const EdgeInsets.only(top: 28), child: field),
      range,
      Padding(padding: const EdgeInsets.only(top: 20), child: cost),
      ?problem,
    ],
  );

  Widget _checkPage(BuildContext context) {
    final person = _person!;
    final quote = _quote!;
    return DesignPage(
      key: const ValueKey(_Step.check),
      lightIcons: true,
      footer: PageFoot(
        PageButton(
          _sending ? 'Sending…' : 'Send ${moneyText(quote.total)}',
          icon: LucideIcons.send,
          onPressed: _sending ? null : _send,
        ),
      ),
      children: [
        GreenHeader(
          overlap: 38,
          ringTop: 10,
          ringRight: -70,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              math.max(16, MediaQuery.paddingOf(context).top - 8),
              20,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Transform.translate(
                  offset: const Offset(-12, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BackControl(_back, light: true),
                  ),
                ),
                Column(
                  spacing: 2,
                  children: [
                    Text(
                      'You are sending',
                      style: type(15, color: Palette.mint),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        moneyText(quote.amount),
                        style: display(60, spacing: .04, color: Colors.white),
                      ),
                    ),
                    Text(
                      'to ${person.fullName}',
                      style: type(15, color: Palette.mint),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: gutter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Surface(
                raised: true,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    _CheckPerson('From', widget.customer, customer: true),
                    const SizedBox(
                      width: 46,
                      child: Icon(
                        LucideIcons.arrowDown,
                        color: Palette.greenText,
                        size: 20,
                      ),
                    ),
                    _CheckPerson('To', person),
                  ],
                ),
              ),
              _CostCard(person: person, quote: quote),
              if (_sendError != null) Problem(_sendError!),
            ],
          ),
        ),
      ],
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
          _Step.check => _checkPage(context),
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

TextStyle get _amountStyle => display(76, spacing: .04, height: 1.2);

class _AmountField extends StatelessWidget {
  const _AmountField(this.controller, this.onChanged);
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = _amountStyle;
      final currency = display(
        32,
        color: Palette.muted,
        spacing: 0,
        weight: FontWeight.w700,
      );
      final scale = MediaQuery.textScalerOf(context);
      double widthOf(String value, TextStyle style) {
        final painter = TextPainter(
          text: TextSpan(text: value, style: style),
          textDirection: Directionality.of(context),
          textScaler: scale,
        )..layout();
        final width = painter.width;
        painter.dispose();
        return width;
      }

      const symbol = r'$';
      final text = controller.text.isEmpty ? '0' : controller.text;
      final available = math.max(
        1.0,
        constraints.maxWidth - widthOf(symbol, currency) - 4,
      );
      final minimum = text.length >= 3 ? 2.8 * widthOf('0', style) : 0.0;
      final width = math.max(minimum, widthOf(text, style) + 6);
      final fieldStyle = width > available
          ? style.copyWith(fontSize: math.max(24, 76 * available / width))
          : style;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 4,
          children: [
            Text(symbol, style: currency),
            SizedBox(
              width: math.min(
                available,
                math.max(minimum, widthOf(text, fieldStyle) + 6),
              ),
              child: TextField(
                controller: controller,
                onChanged: (_) => onChanged(),
                style: fieldStyle,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: fieldStyle.copyWith(color: Palette.faint),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isCollapsed: true,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _CostCard extends StatelessWidget {
  const _CostCard({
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

class _CheckPerson extends StatelessWidget {
  const _CheckPerson(this.label, this.person, {this.customer = false});
  final String label;
  final Person person;
  final bool customer;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 14,
    children: [
      Avatar(person, size: 46, customer: customer),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: type(13, color: Palette.muted)),
            Text(person.fullName, style: type(16, weight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(person.displayPhone, style: type(13, color: Palette.muted)),
          ],
        ),
      ),
    ],
  );
}
