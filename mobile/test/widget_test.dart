import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wiremit_transfers/api.dart';
import 'package:wiremit_transfers/main.dart';
import 'package:wiremit_transfers/transfers.dart';
import 'package:wiremit_transfers/ui.dart';

const _customer = {'id': 27, 'fullName': 'Sam Moyo', 'phone': '+263771111111'};
const _otherCustomer = {
  'id': 28,
  'fullName': 'Ropa Ncube',
  'phone': '+263771111112',
};
const _recipient = {
  'id': 91,
  'fullName': 'Chipo Dube',
  'phone': '+263772222222',
  'pinned': true,
};
const _otherRecipient = {
  'id': 92,
  'fullName': 'Farai Banda',
  'phone': '+27822222223',
  'pinned': false,
};
const _quote = {'amount': '25.50', 'fee': '2.00', 'total': '27.50'};

http.Response _reply(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

Future<void> _tap(WidgetTester tester, String label) async {
  final text = find.text(label).last;
  await Scrollable.ensureVisible(tester.element(text), alignment: .5);
  await tester.pump();
  await tester.tap(text);
  await tester.pumpAndSettle();
}

Future<void> _loadFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    appTheme();
    type(15, weight: FontWeight.w700);
    type(15, weight: FontWeight.w800);
    display(28);
    display(32, weight: FontWeight.w700);
    await GoogleFonts.pendingFonts();
  });
}

void _phoneSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('each receipt status shows the matching filter icon', (
    tester,
  ) async {
    await _loadFonts(tester);
    final customer = Person.fromJson(_customer);
    final recipient = Person.fromJson(_recipient);

    for (final (status, label, icon) in [
      ('PENDING', 'Pending', LucideIcons.clock),
      ('PAID', 'Paid', LucideIcons.check),
      ('CANCELLED', 'Cancelled', LucideIcons.x),
      ('FAILED', 'Failed', LucideIcons.exclamationMark),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Receipt(
                transfer: Transfer.fromJson({
                  ..._quote,
                  'id': 51,
                  'recipientId': recipient.id,
                  'status': status,
                  'createdAt': '2026-12-11T09:00:00+00:00',
                }),
                customer: customer,
                person: recipient,
              ),
            ),
          ),
        ),
      );

      final pill = find.ancestor(
        of: find.text(label),
        matching: find.byType(Row),
      );
      final pillIcon = find.descendant(of: pill, matching: find.byIcon(icon));
      expect(pillIcon, findsOneWidget);
      expect(
        tester.widget<Icon>(pillIcon).color,
        tester.widget<Text>(find.text(label)).style?.color,
      );
    }
  });

  testWidgets('swaps Tendai and Ruvimbo faces only for customer avatars', (
    tester,
  ) async {
    final tendai = Person.fromJson({
      ..._customer,
      'id': 1,
      'fullName': 'Tendai',
    });
    final ruvimbo = Person.fromJson({
      ..._customer,
      'id': 4,
      'fullName': 'Ruvimbo',
    });
    final avatars = [
      (tendai, true, 4),
      (ruvimbo, true, 1),
      (tendai, false, 5),
      (ruvimbo, false, 8),
      (Person.fromJson({..._customer, 'id': 9}), true, 1),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            for (final (person, customer, _) in avatars)
              Avatar(person, size: 40, customer: customer),
          ],
        ),
      ),
    );

    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.map((image) => (image.image as AssetImage).assetName), [
      for (final (_, _, number) in avatars) 'assets/avatars/avatar-$number.png',
    ]);
  });

  testWidgets('quotes, checks, sends once and cancels with confirmation', (
    tester,
  ) async {
    _phoneSize(tester, const Size(320, 520));
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.resetPadding);
    String? status;
    final oldQuote = Completer<http.Response>();
    int quotes = 0;
    int sendRequests = 0;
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
          return _reply([_customer, _otherCustomer]);
        case ('GET', '/customers/27/recipients'):
          return _reply([_recipient, _otherRecipient]);
        case ('GET', '/customers/27/transfers'):
          return _reply([if (status != null) transfer()]);
        case ('GET', '/transfer-limits'):
          return _reply({
            'currency': 'USD',
            'minimumAmount': '10.00',
            'maximumAmount': '1000.00',
          });
        case ('POST', '/transfers/quote'):
          quotes++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['amount'] == '25.00') return oldQuote.future;
          expect(body, {'amount': '25.50'});
          return _reply(_quote);
        case ('POST', '/transfers'):
          sendRequests++;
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

    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    expect(find.text('Who is sending today?'), findsOneWidget);
    await _tap(tester, 'Sam');
    expect(find.text('Hi, Sam'), findsOneWidget);
    await _tap(tester, 'Send money');
    expect(find.text('Who are you\nsending to?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '+263 77 222 2222');
    await tester.pumpAndSettle();
    expect(find.text('Farai Banda'), findsNothing);
    await _tap(tester, 'Chipo Dube');
    expect(find.text('How much?'), findsOneWidget);
    final amount = find.byType(TextField);
    final continueButton = find.widgetWithText(FilledButton, 'Continue');
    await tester.enterText(amount, '4');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
    final range = tester.widget<Text>(find.text(r'From $10.00 to $1,000.00'));
    expect(range.style?.color, Palette.error);
    expect(find.text(r'$2.00'), findsNothing);
    expect(quotes, 0);
    await tester.enterText(amount, '25');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.enterText(amount, '25.5');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    oldQuote.complete(
      _reply({'amount': '25.00', 'fee': '2.00', 'total': '27.00'}),
    );
    await tester.pumpAndSettle();
    expect(quotes, 2);
    expect(find.text(r'$27.50'), findsOneWidget);
    expect(find.text(r'$27.00'), findsNothing);
    await _tap(tester, 'Continue');
    expect(find.text('You are sending'), findsOneWidget);
    final send = find.text(r'Send $27.50');
    await tester.tap(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(sendRequests, 1);
    expect(find.text('Your transfer is pending'), findsOneWidget);
    await _tap(tester, 'Done');
    expect(find.text(r'$25.50'), findsAtLeastNWidgets(1));
    await _tap(tester, 'See all');
    expect(find.text('On its way'), findsOneWidget);
    final filter = find.byType(StatusFilter);
    final sheet = find.byType(BottomSheet);
    Finder choose(String label) => find.descendant(
      of: sheet,
      matching: find.widgetWithText(ListTile, label),
    );
    expect(
      find.descendant(of: filter, matching: find.byIcon(LucideIcons.list)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: filter,
        matching: find.byIcon(LucideIcons.chevronDown),
      ),
      findsOneWidget,
    );
    await _tap(tester, 'All transfers');
    expect(find.text('Show'), findsOneWidget);
    for (final (label, icon, count) in [
      ('All transfers', LucideIcons.list, '1'),
      ('Pending', LucideIcons.clock, '1'),
      ('Paid', LucideIcons.check, '0'),
      ('Cancelled', LucideIcons.x, '0'),
      ('Failed', LucideIcons.exclamationMark, '0'),
    ]) {
      final tile = tester.widget<ListTile>(choose(label));
      final circle = tile.leading! as CircleAvatar;
      expect((circle.child! as Icon).icon, icon);
      expect(
        find.descendant(of: choose(label), matching: find.text(count)),
        findsOneWidget,
      );
      expect(tile.selected, label == 'All transfers');
    }
    expect(
      find.descendant(
        of: choose('All transfers'),
        matching: find.byIcon(LucideIcons.check),
      ),
      findsOneWidget,
    );
    await _tap(tester, 'Failed');
    expect(sheet, findsNothing);
    expect(find.text('No transfers with this status.'), findsOneWidget);
    await _tap(tester, 'Failed');
    expect(tester.widget<ListTile>(choose('Failed')).selected, isTrue);
    await tester.tapAt(const Offset(160, 40));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('No transfers with this status.'), findsOneWidget);
    await _tap(tester, 'Failed');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('No transfers with this status.'), findsOneWidget);
    await _tap(tester, 'Failed');
    await _tap(tester, 'All transfers');
    expect(find.text('Chipo Dube'), findsOneWidget);
    await _tap(tester, 'All transfers');
    await _tap(tester, 'Pending');
    expect(sheet, findsNothing);
    expect(
      find.descendant(of: filter, matching: find.byIcon(LucideIcons.clock)),
      findsOneWidget,
    );
    await _tap(tester, 'Chipo Dube');
    expect(find.text('Transfer details'), findsOneWidget);
    expect(find.text(r'$27.50'), findsOneWidget);
    await _tap(tester, 'Cancel transfer');
    final cancelButton = find.widgetWithText(
      FilledButton,
      'Yes, cancel transfer',
    );
    final keepButton = find.widgetWithText(OutlinedButton, 'Keep transfer');
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.descendant(of: sheet, matching: find.text('Cancel this transfer?')),
      findsOneWidget,
    );
    expect(
      tester.getRect(cancelButton).bottom,
      lessThan(tester.getRect(keepButton).top),
    );
    await tester.tapAt(const Offset(160, 40));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(cancelRequests, 0);
    await _tap(tester, 'Cancel transfer');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(cancelRequests, 0);
    await _tap(tester, 'Cancel transfer');
    await _tap(tester, 'Keep transfer');
    expect(sheet, findsNothing);
    expect(cancelRequests, 0);
    await _tap(tester, 'Cancel transfer');
    await _tap(tester, 'Yes, cancel transfer');
    expect(cancelRequests, 1);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Cancel transfer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('browses saved people, opens a shortcut and switches accounts', (
    tester,
  ) async {
    _phoneSize(tester, const Size(390, 844));
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return switch (request.url.path) {
        '/customers' => _reply([_customer, _otherCustomer]),
        '/customers/27/recipients' => _reply([_otherRecipient, _recipient]),
        '/customers/28/recipients' ||
        '/customers/27/transfers' ||
        '/customers/28/transfers' => _reply([]),
        '/transfer-limits' => _reply({
          'currency': 'USD',
          'minimumAmount': '10.00',
          'maximumAmount': '1000.00',
        }),
        _ => fail('Unexpected request: ${request.url.path}'),
      };
    });

    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam');
    expect(
      tester.getTopLeft(find.text('Chipo')).dx,
      lessThan(tester.getTopLeft(find.text('Farai')).dx),
    );
    await _tap(tester, 'Chipo');
    expect(find.text('How much?'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'People');
    expect(find.text('Pinned to Home'), findsOneWidget);
    expect(find.text('Everyone else'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.pin).first);
    await _tap(tester, 'Chipo Dube');
    expect(find.text('Pinned to Home'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Banda');
    await tester.pumpAndSettle();
    expect(find.text('Chipo Dube'), findsNothing);
    await _tap(tester, 'Home');
    await tester.tap(find.bySemanticsLabel('Switch account'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Ropa');
    expect(find.text('No saved people yet.'), findsOneWidget);
    expect(find.text('No transfers yet.'), findsOneWidget);
    await _tap(tester, 'Send money');
    expect(find.text('No saved people yet.'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Transfers');
    expect(find.text('No transfers yet.'), findsOneWidget);
    await _tap(tester, 'People');
    expect(find.text('No saved people yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
