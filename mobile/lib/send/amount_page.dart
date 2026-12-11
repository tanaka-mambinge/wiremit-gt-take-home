import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/page_controls.dart';
import '../shared/request_panel.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'cost_card.dart';

class AmountPage extends StatelessWidget {
  const AmountPage({
    super.key,
    required this.pageKey,
    required this.person,
    required this.controller,
    required this.limits,
    required this.limitsError,
    required this.refreshLimits,
    required this.invalidAmount,
    required this.quote,
    required this.quoting,
    required this.quoteError,
    required this.onBack,
    required this.onContinue,
    required this.onUpdateQuote,
  });

  final Key pageKey;
  final Person person;
  final TextEditingController controller;
  final Limits? limits;
  final Object? limitsError;
  final Future<void> Function() refreshLimits;
  final bool invalidAmount;
  final Money? quote;
  final bool quoting;
  final String? quoteError;
  final VoidCallback onBack;
  final VoidCallback? onContinue;
  final ValueChanged<Limits> onUpdateQuote;

  @override
  Widget build(BuildContext context) => DesignPage(
    key: pageKey,
    footer: PageFoot(PageButton('Continue', onPressed: onContinue)),
    children: [
      PageTop(onBack),
      Padding(
        padding: gutter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            Text('How much?', style: display(28), textAlign: TextAlign.center),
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
              error: limitsError,
              refresh: refreshLimits,
              skeleton: Skeleton(
                child: _amountForm(
                  field: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 92),
                      child: SkeletonLine(88, _amountStyle),
                    ),
                  ),
                  range: Center(child: SkeletonLine(170, type(14))),
                  cost: CostCard(
                    person: person,
                    quote: null,
                    editing: true,
                    loading: true,
                  ),
                ),
              ),
              builder: (limits, warning) => _amountForm(
                warning: warning,
                field: _AmountField(controller, () => onUpdateQuote(limits)),
                range: Text(
                  'From ${moneyText(limits.minimum)} to ${moneyText(limits.maximum)}',
                  textAlign: TextAlign.center,
                  style: type(
                    14,
                    color: invalidAmount ? Palette.error : Palette.muted,
                  ),
                ),
                cost: AnimatedOpacity(
                  opacity: quoting ? .45 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: CostCard(person: person, quote: quote, editing: true),
                ),
                problem: quoteError == null
                    ? null
                    : Problem(quoteError!, retry: () => onUpdateQuote(limits)),
              ),
            ),
          ],
        ),
      ),
    ],
  );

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
