import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'people.dart';
import 'send.dart';
import 'transfers.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  for (final family in ['Figtree', 'BricolageGrotesque']) {
    LicenseRegistry.addLicense(() async* {
      final license = await rootBundle.loadString(
        'assets/google_fonts/$family-OFL.txt',
      );
      yield LicenseEntryWithLineBreaks([family], license);
    });
  }
  runApp(const WiremitApp());
}

class WiremitApp extends StatefulWidget {
  const WiremitApp({super.key, this.client});
  final http.Client? client;

  @override
  State<WiremitApp> createState() => _WiremitAppState();
}

class _WiremitAppState extends State<WiremitApp> {
  late final _client = widget.client ?? http.Client();
  late final _api = TransfersApi(_client);
  late final _theme = appTheme();
  Person? _customer;

  @override
  void dispose() {
    if (widget.client == null) _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Wiremit',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    home: switch (_customer) {
      final customer? => _Home(
        key: ValueKey(customer.id),
        api: _api,
        customer: customer,
        switchAccount: () => setState(() => _customer = null),
      ),
      null => _Welcome(
        api: _api,
        onChoose: (person) => setState(() => _customer = person),
      ),
    },
  );
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.api, required this.onChoose});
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

class _Home extends StatefulWidget {
  const _Home({
    super.key,
    required this.api,
    required this.customer,
    required this.switchAccount,
  });

  final TransfersApi api;
  final Person customer;
  final VoidCallback switchAccount;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;
  String _status = '';

  void _send([Person? person]) {
    openPage<void>(
      context,
      SendScreen(api: widget.api, customer: widget.customer, person: person),
    );
  }

  @override
  Widget build(BuildContext context) {
    final people = widget.api.recipients(widget.customer.id);
    final transfers = widget.api.transfers(widget.customer.id);
    final requests = [people, if (_tab != 2) transfers];

    Future<void> refresh() async {
      await Future.wait([for (final request in requests) request.refresh()]);
    }

    return Scaffold(
      body: WatchRequests(
        key: ValueKey(_tab),
        requests: requests,
        builder: (context) {
          final savedPeople = people.data;
          final activity = transfers.data;
          final activityError = savedPeople == null || activity == null
              ? (savedPeople == null ? people.error : null) ??
                    (activity == null ? transfers.error : null)
              : transfers.error ?? people.error;
          return DesignPage(
            lightIcons: _tab != 2,
            onRefresh: refresh,
            footer: _BottomBar(_tab, (index) => setState(() => _tab = index)),
            children: [
              if (_tab == 2)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    topInset(context, 30),
                    20,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Text('People', style: display(28)),
                      LoadPanel(
                        data: savedPeople,
                        error: people.error,
                        refresh: refresh,
                        skeleton: const Skeleton(
                          child: RecipientListSkeleton(),
                        ),
                        builder: (people, warning) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ?warning,
                            RecipientList(people: people),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_tab == 0)
                      _homeHeader(
                        context,
                        activity,
                        activityError,
                        savedPeople != null,
                      )
                    else
                      TransfersHeader(
                        transfers: activity ?? const [],
                        loading: activity == null && activityError == null,
                      ),
                    LoadPanel(
                      data: savedPeople != null && activity != null
                          ? (people: savedPeople, transfers: activity)
                          : null,
                      error: activityError,
                      refresh: refresh,
                      skeleton: _tab == 0
                          ? _homeSections(
                              savedPeople,
                              activity?.isEmpty == true
                                  ? const BlankCard('No transfers yet.')
                                  : const Skeleton(
                                      child: TransferListSkeleton(),
                                    ),
                              null,
                              ready: false,
                            )
                          : _transferSections(
                              activity == null
                                  ? const Skeleton(
                                      child: StatusFilterSkeleton(),
                                    )
                                  : _statusFilter(activity),
                              activity?.isEmpty == true
                                  ? const BlankCard('No transfers yet.')
                                  : const Skeleton(
                                      child: TransferListSkeleton(
                                        grouped: true,
                                      ),
                                    ),
                              null,
                            ),
                      wrapError: (panel) =>
                          Padding(padding: gutter, child: panel),
                      builder: (data, warning) => _activity(
                        context,
                        data.people,
                        data.transfers,
                        warning,
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _activity(
    BuildContext context,
    List<Person> people,
    List<Transfer> transfers,
    Widget? warning,
  ) {
    final byId = {for (final person in people) person.id: person};
    final feed = TransferFeed(
      transfers: transfers,
      people: byId,
      recent: _tab == 0,
      status: _status,
      open: (transfer) => openPage<void>(
        context,
        TransferDetail(
          api: widget.api,
          id: transfer.id,
          customer: widget.customer,
          person: byId[transfer.recipientId],
        ),
      ),
    );
    if (_tab == 0) return _homeSections(people, feed, warning);
    return _transferSections(_statusFilter(transfers), feed, warning);
  }

  Widget _statusFilter(List<Transfer> transfers) => StatusFilter(
    selected: _status,
    transfers: transfers,
    onSelect: (status) => setState(() => _status = status),
  );

  Widget _transferSections(Widget filter, Widget feed, Widget? warning) =>
      Padding(
        padding: gutter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [?warning, filter, feed],
        ),
      );

  Widget _homeHeader(
    BuildContext context,
    List<Transfer>? transfers,
    Object? transfersError,
    bool hasPeople,
  ) {
    final pending = transfers
        ?.where((item) => item.status == 'PENDING')
        .toList();
    final amountStyle = display(46, spacing: .035, color: Colors.white);
    final countStyle = type(14, color: Palette.mint);
    return GreenHeader(
      overlap: 38,
      ringTop: 40,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, topInset(context, 24), 20, 24),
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
                    onTap: widget.switchAccount,
                    customBorder: const CircleBorder(),
                    child: Avatar(widget.customer, size: 40, customer: true),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${widget.customer.firstName}',
                  style: type(15, color: Palette.mint),
                ),
                if (pending == null && transfersError == null)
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
              onPressed: hasPeople && transfers != null ? _send : null,
              icon: LucideIcons.send,
              bright: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeSections(
    List<Person>? people,
    Widget feed,
    Widget? warning, {
    bool ready = true,
  }) {
    final quick = [
      ...?people?.where((person) => person.pinned),
      ...?people?.where((person) => !person.pinned),
    ].take(3);
    return Padding(
      padding: gutter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ?warning,
          Surface(
            raised: true,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: SectionLabel('Send again'),
                ),
                if (people == null)
                  Skeleton(
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Column(
                              spacing: 7,
                              children: [
                                const SkeletonBlock(56, 56, radius: 28),
                                SkeletonLine(
                                  45,
                                  type(13, weight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )
                else if (quick.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'No saved people yet.',
                      style: type(14, color: Palette.muted),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final person in quick)
                        Expanded(
                          child: InkWell(
                            onTap: ready ? () => _send(person) : null,
                            child: Column(
                              spacing: 7,
                              children: [
                                Avatar(person, size: 56),
                                Text(
                                  person.firstName,
                                  style: type(13, weight: FontWeight.w700),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      for (var i = quick.length; i < 3; i++)
                        const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent', style: type(17, weight: FontWeight.w700)),
              InkWell(
                onTap: !ready
                    ? null
                    : () => setState(() {
                        _status = '';
                        _tab = 1;
                      }),
                child: Text(
                  'See all',
                  style: type(
                    13,
                    weight: FontWeight.w700,
                    color: Palette.greenText,
                  ),
                ),
              ),
            ],
          ),
          feed,
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar(this.selected, this.onSelect);
  final int selected;
  final ValueChanged<int> onSelect;

  static const _tabs = [
    ('Home', LucideIcons.house),
    ('Transfers', LucideIcons.arrowLeftRight),
    ('People', LucideIcons.users),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x61082618),
            offset: Offset(0, 18),
            blurRadius: 34,
            spreadRadius: -14,
          ),
          BoxShadow(
            color: Color(0x14082618),
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          spacing: 4,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  button: true,
                  child: Material(
                    color: selected == i ? Palette.deep : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          spacing: 3,
                          children: [
                            Icon(
                              _tabs[i].$2,
                              size: 24,
                              color: selected == i
                                  ? Colors.white
                                  : Palette.muted,
                            ),
                            Text(
                              _tabs[i].$1,
                              style: type(
                                11.5,
                                weight: FontWeight.w700,
                                color: selected == i
                                    ? Colors.white
                                    : Palette.muted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
