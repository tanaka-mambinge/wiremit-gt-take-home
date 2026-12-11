import 'package:flutter/material.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/green_header.dart';
import '../shared/request_panel.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'avatar.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.api, required this.onChoose});
  final TransfersApi api;
  final ValueChanged<Person> onChoose;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DesignPage(
      lightIcons: true,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 26),
        child: Text(
          'Sample accounts, so there is no password.',
          style: type(13, color: Palette.muted),
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        GreenHeader(
          overlap: 44,
          ringTop: 20,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, topInset(context, 34), 24, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WiremitLogo(),
                const SizedBox(height: 34),
                Text.rich(
                  TextSpan(
                    text: 'Send money to\n',
                    children: [
                      TextSpan(
                        text: 'your people.',
                        style: display(36, color: Palette.green, height: 1.12),
                      ),
                    ],
                  ),
                  style: display(36, height: 1.12, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  'Who is sending today?',
                  style: type(16, color: Palette.mint),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: gutter,
          child: WatchRequests(
            requests: [api.customers],
            builder: (context) => LoadPanel(
              data: api.customers.data,
              error: api.customers.error,
              refresh: api.customers.refresh,
              skeleton: Skeleton(
                child: _accountCards(2, (_) => const _AccountCard()),
              ),
              builder: (people, warning) => _accountCards(
                people.length,
                (i) => _AccountCard(person: people[i], onChoose: onChoose),
                warning: warning,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _accountCards(
    int count,
    Widget Function(int) card, {
    Widget? warning,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      ?warning,
      if (count == 0) const BlankCard('No sample accounts are available.'),
      for (var i = 0; i < count; i += 2)
        IntrinsicHeight(
          child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: card(i)),
              Expanded(
                child: i + 1 < count ? card(i + 1) : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
    ],
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({this.person, this.onChoose});
  final Person? person;
  final ValueChanged<Person>? onChoose;

  @override
  Widget build(BuildContext context) {
    final person = this.person;
    final firstNameStyle = type(17, weight: FontWeight.w700);
    final surnameStyle = type(13, color: Palette.muted);
    final card = Surface(
      onTap: person == null ? null : () => onChoose!(person),
      raised: true,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
      child: ExcludeSemantics(
        child: Column(
          spacing: 12,
          children: [
            SizedBox(
              width: 92,
              height: 92,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: person == null
                    ? const SkeletonBlock(92, 92, radius: 46)
                    : DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Palette.tint, spreadRadius: 5),
                          ],
                        ),
                        child: Avatar(person, customer: true, size: 92),
                      ),
              ),
            ),
            Column(
              children: [
                if (person == null) ...[
                  SkeletonLine(62, firstNameStyle),
                  SkeletonLine(48, surnameStyle),
                ] else ...[
                  Text(
                    person.firstName,
                    style: firstNameStyle,
                    textAlign: TextAlign.center,
                  ),
                  if (person.surname.isNotEmpty)
                    Text(
                      person.surname,
                      style: surnameStyle,
                      textAlign: TextAlign.center,
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
    return person == null
        ? card
        : Semantics(label: person.fullName, button: true, child: card);
  }
}
