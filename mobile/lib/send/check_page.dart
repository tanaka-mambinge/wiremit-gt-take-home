import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/green_header.dart';
import '../shared/page_controls.dart';
import '../shared/surfaces.dart';
import 'cost_card.dart';

class CheckPage extends StatelessWidget {
  const CheckPage({
    super.key,
    required this.pageKey,
    required this.person,
    required this.customer,
    required this.quote,
    required this.sending,
    required this.sendError,
    required this.onBack,
    required this.onSend,
  });

  final Key pageKey;
  final Person person;
  final Person customer;
  final Money quote;
  final bool sending;
  final String? sendError;
  final VoidCallback onBack;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => DesignPage(
    key: pageKey,
    lightIcons: true,
    footer: PageFoot(
      PageButton(
        sending ? 'Sending…' : 'Send ${moneyText(quote.total)}',
        icon: LucideIcons.send,
        onPressed: sending ? null : onSend,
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
                  child: BackControl(onBack, light: true),
                ),
              ),
              Column(
                spacing: 2,
                children: [
                  Text('You are sending', style: type(15, color: Palette.mint)),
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
                  _CheckPerson('From', customer, customer: true),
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
            CostCard(person: person, quote: quote),
            if (sendError != null) Problem(sendError!),
          ],
        ),
      ),
    ],
  );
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
