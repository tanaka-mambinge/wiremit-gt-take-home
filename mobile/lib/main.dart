import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'people.dart';
import 'send.dart';
import 'transfers.dart';
import 'ui.dart';

void main() => runApp(const WiremitApp());

class WiremitApp extends StatefulWidget {
  const WiremitApp({super.key, this.client});

  final http.Client? client;

  @override
  State<WiremitApp> createState() => _WiremitAppState();
}

class _WiremitAppState extends State<WiremitApp> {
  late final _client = widget.client ?? http.Client();
  late final _api = TransfersApi(_client);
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
    theme: appTheme(),
    home: switch (_customer) {
      final customer? => _Home(api: _api, customer: customer),
      null => Scaffold(
        body: DesignPage(
          children: [
            const Align(alignment: Alignment.centerLeft, child: WiremitLogo()),
            const PageTitle("Who's using the app?"),
            LoadPanel(
              load: _api.customers,
              builder: (people, _) => people.isEmpty
                  ? const Text('No customers are available.')
                  : ListGroup(
                      children: [
                        for (final person in people)
                          PersonRow(
                            person,
                            key: ValueKey(person.id),
                            onTap: () => setState(() => _customer = person),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    },
  );
}

class _Home extends StatefulWidget {
  const _Home({required this.api, required this.customer});

  final TransfersApi api;
  final Person customer;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;
  int _activityVersion = 0;

  void _send([Person? person]) {
    openPage<void>(
      context,
      SendScreen(
        api: widget.api,
        customer: widget.customer,
        person: person,
        onSent: () => setState(() => _activityVersion++),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    final api = widget.api;
    return Scaffold(
      body: switch (_tab) {
        0 => DesignPage(
          key: const ValueKey('home'),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const WiremitLogo(), Avatar(customer, size: 40)],
            ),
            PageTitle(
              'Hi, ${customer.fullName.trim().split(RegExp(r'\s+')).first}',
            ),
            FilledButton.icon(
              onPressed: _send,
              icon: const Icon(LucideIcons.send),
              label: const Text('Send money'),
            ),
            TransferFeed(
              key: ValueKey(_activityVersion),
              api: api,
              customerId: customer.id,
              sendAgain: _send,
            ),
          ],
        ),
        1 => TransfersScreen(api: api, customerId: customer.id),
        _ => DesignPage(
          key: const ValueKey('people'),
          children: [
            const PageTitle('People'),
            const Text(
              'Pinned people show on Home.',
              style: TextStyle(color: Palette.muted),
            ),
            RecipientList(api: api, customerId: customer.id),
          ],
        ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(LucideIcons.house), label: 'Home'),
          NavigationDestination(
            icon: Icon(LucideIcons.arrowLeftRight),
            label: 'Transfers',
          ),
          NavigationDestination(icon: Icon(LucideIcons.users), label: 'People'),
        ],
      ),
    );
  }
}
