import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wiremit_transfers/main.dart';

const _customer = {'id': 27, 'fullName': 'Sam Moyo', 'phone': '+263771111111'};
const _recipient = {
  'id': 91,
  'fullName': 'Chipo Dube',
  'phone': '+263772222222',
  'pinned': false,
};
const _quote = {'amount': '25.50', 'fee': '2.00', 'total': '27.50'};

http.Response _reply(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

Future<void> _tap(WidgetTester tester, String label) async {
  final text = find.text(label).last;
  await tester.ensureVisible(text);
  await tester.tap(text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('selects a customer, sends a transfer and cancels it', (
    tester,
  ) async {
    String? status;
    bool rejectQuote = true;
    bool filtered = false;
    int cancelRequests = 0;

    Map<String, Object?> transfer() => {
      ..._quote,
      'id': 51,
      'customerId': 27,
      'recipientId': 91,
      'status': status,
      'createdAt': '2026-12-11T09:00:00+00:00',
    };

    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('GET', '/customers'):
          return _reply([_customer]);
        case ('GET', '/customers/27/recipients'):
          return _reply([_recipient]);
        case ('GET', '/customers/27/transfers'):
          if (request.url.queryParameters['status'] == 'PENDING') {
            filtered = true;
          }
          return _reply([if (status != null) transfer()]);
        case ('GET', '/transfer-limits'):
          return _reply({
            'currency': 'USD',
            'minimumAmount': '10.00',
            'maximumAmount': '1000.00',
          });
        case ('POST', '/transfers/quote'):
          expect(jsonDecode(request.body), {'amount': '25.50'});
          if (rejectQuote) {
            rejectQuote = false;
            return _reply({
              'detail': {
                'amount': ['Try another amount.'],
              },
            }, 400);
          }
          return _reply(_quote);
        case ('POST', '/transfers'):
          expect(jsonDecode(request.body), {
            'customerId': 27,
            'recipientId': 91,
            'amount': '25.50',
          });
          status = 'PENDING';
          return _reply(transfer(), 201);
        case ('GET', '/transfers/51'):
          return _reply(transfer());
        case ('PATCH', '/transfers/51/cancel'):
          cancelRequests++;
          status = 'CANCELLED';
          return _reply(transfer());
        default:
          fail('Unexpected request: ${request.method} ${request.url.path}');
      }
    });

    await tester.pumpWidget(WiremitApp(client: client));
    expect(find.text("Who's using the app?"), findsOneWidget);
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam Moyo');
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    await _tap(tester, 'Send money');
    await _tap(tester, 'Chipo Dube');
    await tester.enterText(find.byType(TextField), '25.5');
    await _tap(tester, 'Continue');
    expect(find.text('Try another amount.'), findsOneWidget);
    await _tap(tester, 'Continue');
    expect(find.text('Check your transfer'), findsOneWidget);
    await _tap(tester, 'Send money');
    expect(find.text('Your transfer is pending'), findsOneWidget);
    await _tap(tester, 'Done');
    await _tap(tester, 'Transfers');
    await _tap(tester, 'All transfers');
    await _tap(tester, 'Pending');
    expect(filtered, isTrue);
    await _tap(tester, 'Chipo Dube');
    expect(find.text('27.50 USD'), findsOneWidget);
    await _tap(tester, 'Cancel transfer');
    await _tap(tester, 'Keep transfer');
    expect(cancelRequests, 0);
    await _tap(tester, 'Cancel transfer');
    await _tap(tester, 'Yes, cancel transfer');
    expect(cancelRequests, 1);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Cancel transfer'), findsNothing);
  });

  testWidgets('adds, edits and pins a person', (tester) async {
    Map<String, Object?>? person;
    bool rejectPhone = true;
    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('GET', '/customers'):
          return _reply([_customer]);
        case ('GET', '/customers/27/transfers'):
          return _reply([]);
        case ('GET', '/customers/27/recipients'):
          return _reply([?person]);
        case ('POST', '/customers/27/recipients'):
          final fields = jsonDecode(request.body) as Map<String, dynamic>;
          expect(fields.keys, unorderedEquals(['fullName', 'phone']));
          if (rejectPhone) {
            rejectPhone = false;
            return _reply({
              'detail': {
                'phone': ['Check the mobile number.'],
              },
            }, 400);
          }
          person = {'id': 91, 'pinned': false, ...fields};
          return _reply(person!, 201);
        case ('PATCH', '/customers/27/recipients/91'):
          final fields = jsonDecode(request.body) as Map<String, dynamic>;
          person = {...person!, ...fields};
          return _reply(person!);
        default:
          fail('Unexpected request: ${request.method} ${request.url.path}');
      }
    });

    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam Moyo');
    await _tap(tester, 'People');
    await _tap(tester, 'Add person');
    await tester.enterText(find.byType(TextField).at(0), 'Chipo Dube');
    await tester.enterText(find.byType(TextField).at(1), '123');
    await _tap(tester, 'Save');
    expect(find.text('Check the mobile number.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '+263772222222');
    await _tap(tester, 'Save');
    await _tap(tester, 'Chipo Dube');
    await _tap(tester, 'Edit details');
    await tester.enterText(find.byType(TextField).at(0), 'Chipo Moyo');
    await _tap(tester, 'Save');
    expect(find.text('Chipo Moyo'), findsOneWidget);
    await _tap(tester, 'Pin to Home');
    expect(find.text('Unpin from Home'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Home');
    expect(find.text('Chipo Moyo'), findsOneWidget);
    expect(person?['pinned'], true);
  });
}
