import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'data/api.dart';
import 'home/home_screen.dart';
import 'people/welcome_screen.dart';
import 'shared/app_theme.dart';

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
      final customer? => Home(
        key: ValueKey(customer.id),
        api: _api,
        customer: customer,
        switchAccount: () => setState(() => _customer = null),
      ),
      null => Welcome(
        api: _api,
        onChoose: (person) => setState(() => _customer = person),
      ),
    },
  );
}
