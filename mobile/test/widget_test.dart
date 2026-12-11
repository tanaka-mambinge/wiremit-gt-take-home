import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wiremit_transfers/data/api.dart';
import 'package:wiremit_transfers/people/avatar.dart';
import 'package:wiremit_transfers/people/recipient_list.dart';
import 'package:wiremit_transfers/send/send_screen.dart';
import 'package:wiremit_transfers/shared/amount_line.dart';
import 'package:wiremit_transfers/shared/app_theme.dart';
import 'package:wiremit_transfers/shared/skeleton.dart';
import 'package:wiremit_transfers/shared/surfaces.dart';
import 'package:wiremit_transfers/transfers/receipt.dart';
import 'package:wiremit_transfers/transfers/status_filter.dart';
import 'package:wiremit_transfers/transfers/transfer_detail.dart';
import 'package:wiremit_transfers/transfers/transfer_feed.dart';
import 'package:wiremit_transfers/wiremit_app.dart';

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

Map<String, Object> _transfer(String status) => {
  ..._quote,
  'id': 51,
  'customerId': 27,
  'recipientId': 91,
  'status': status,
  'createdAt': '2026-12-11T09:00:00+00:00',
};

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).first, const Offset(0, 300));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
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
  testWidgets('account cards pulse until reduced motion is requested', (
    tester,
  ) async {
    final accounts = Completer<http.Response>();
    final retry = Completer<http.Response>();
    var calls = 0;
    final client = MockClient(
      (_) => calls++ == 0 ? accounts.future : retry.future,
    );
    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));

    final cards = find.byType(Surface);
    expect(cards, findsNWidgets(2));
    final firstCard = tester.getRect(cards.first);
    final pulse = find.descendant(
      of: find.byType(SkeletonBlock).first,
      matching: find.byType(FadeTransition),
    );
    double opacity() => tester.widget<FadeTransition>(pulse).opacity.value;
    final start = opacity();
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(), isNot(start));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    final still = opacity();
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(), still);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    accounts.complete(_reply({'detail': 'Accounts unavailable'}, 503));
    await tester.pumpAndSettle();
    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('Accounts unavailable'), findsOneWidget);
    await _tap(tester, 'Try again');
    expect(find.byType(Skeleton), findsNothing);
    retry.complete(_reply([_customer, _otherCustomer]));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(tester.getRect(cards.first), firstCard);
  });

  testWidgets('home, transfers and people keep their first-load structure', (
    tester,
  ) async {
    _phoneSize(tester, const Size(390, 844));
    final people = Completer<http.Response>();
    final transfers = Completer<http.Response>();
    final client = MockClient(
      (request) => switch (request.url.path) {
        '/customers' => Future.value(_reply([_customer, _otherCustomer])),
        '/customers/27/recipients' => people.future,
        '/customers/27/transfers' => transfers.future,
        _ => throw StateError('Unexpected request: ${request.url.path}'),
      },
    );
    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();

    Future<void> tapTab(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pump();
    }

    await tapTab('Sam');
    expect(find.byType(TransferListSkeleton), findsOneWidget);
    final recent = tester.getTopLeft(find.text('Recent'));
    await tapTab('Transfers');
    final filter = tester.getRect(find.byType(StatusFilterSkeleton));
    expect(find.byType(TransferListSkeleton), findsOneWidget);
    await tapTab('People');
    expect(find.byType(RecipientListSkeleton), findsOneWidget);
    final search = tester.getRect(find.byType(Surface).first);
    people.complete(_reply([_recipient, _otherRecipient]));
    await tester.pumpAndSettle();
    expect(find.byType(Skeleton), findsNothing);
    expect(tester.getRect(find.byType(TextField)), search);

    await tapTab('Home');
    expect(find.text('Chipo'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Recent')), recent);
    await tapTab('Transfers');
    transfers.complete(_reply([_transfer('PENDING')]));
    await tester.pumpAndSettle();
    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('Chipo Dube'), findsOneWidget);
    expect(tester.getRect(find.byType(StatusFilter)), filter);
  });

  testWidgets(
    'recipient selection, amount and receipt have shaped placeholders',
    (tester) async {
      _phoneSize(tester, const Size(390, 844));
      final people = Completer<http.Response>();
      final limits = Completer<http.Response>();
      final transfer = Completer<http.Response>();
      final client = MockClient(
        (request) => switch (request.url.path) {
          '/customers/27/recipients' => people.future,
          '/transfer-limits' => limits.future,
          '/transfers/51' => transfer.future,
          _ => throw StateError('Unexpected request: ${request.url.path}'),
        },
      );
      final api = TransfersApi(client);
      final customer = Person.fromJson(_customer);
      await _loadFonts(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: SendScreen(api: api, customer: customer),
        ),
      );
      expect(find.byType(RecipientListSkeleton), findsOneWidget);
      final search = tester.getRect(find.byType(Surface).first);
      people.complete(_reply([_recipient]));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(TextField)), search);

      await tester.tap(find.text('Chipo Dube'));
      await tester.pump();
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      final costRule = tester.getTopLeft(find.byType(DashedRule));
      limits.complete(
        _reply({
          'currency': 'USD',
          'minimumAmount': '10.00',
          'maximumAmount': '1000.00',
        }),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.getTopLeft(find.byType(DashedRule)), costRule);

      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: TransferDetail(
            api: api,
            id: 51,
            customer: customer,
            person: Person.fromJson(_recipient),
          ),
        ),
      );
      expect(find.byType(Skeleton), findsOneWidget);
      final receiptRule = tester.getTopLeft(find.byType(DashedRule).first);
      transfer.complete(_reply(_transfer('PENDING')));
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('Cancel transfer'), findsOneWidget);
      expect(tester.getTopLeft(find.byType(DashedRule).first), receiptRule);
    },
  );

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
    final listAfterCancel = Completer<http.Response>();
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
          if (status == 'CANCELLED') return listAfterCancel.future;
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
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('No transfers with this status.'), findsOneWidget);
    await _tap(tester, 'Home');
    expect(find.text(r'$0.00'), findsOneWidget);
    listAfterCancel.complete(_reply([transfer()]));
    await tester.pumpAndSettle();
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

  testWidgets('refreshes tabs without hiding cached data and shares requests', (
    tester,
  ) async {
    _phoneSize(tester, const Size(390, 844));
    var peopleCalls = 0;
    var transferCalls = 0;
    var accountCalls = 0;
    Completer<http.Response>? peopleReply;
    final otherPeopleReply = Completer<http.Response>();
    List<Object> savedPeople = [_recipient];
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/customers':
          accountCalls++;
          return _reply([_customer, _otherCustomer]);
        case '/customers/27/recipients':
          peopleCalls++;
          return peopleReply?.future ?? _reply(savedPeople);
        case '/customers/27/transfers':
          transferCalls++;
          return _reply([_transfer('PENDING')]);
        case '/customers/28/recipients':
          return otherPeopleReply.future;
        case '/customers/28/transfers':
          return _reply([]);
        default:
          fail('Unexpected request: ${request.url.path}');
      }
    });

    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam');
    await _pullToRefresh(tester);
    await tester.pumpAndSettle();
    expect((peopleCalls, transferCalls), (2, 2));

    peopleReply = Completer();
    await _tap(tester, 'Transfers');
    expect(find.text('Chipo Dube'), findsOneWidget);
    expect((peopleCalls, transferCalls), (3, 3));
    await _tap(tester, 'People');
    expect(find.text('Chipo Dube'), findsOneWidget);
    expect((peopleCalls, transferCalls), (3, 3));
    peopleReply.complete(_reply({'detail': 'Refresh failed'}, 503));
    peopleReply = null;
    await tester.pumpAndSettle();
    expect(find.text('Chipo Dube'), findsOneWidget);
    expect(find.text("Couldn't refresh"), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);

    savedPeople = [_otherRecipient];
    await _tap(tester, 'Retry');
    expect(find.text('Farai Banda'), findsOneWidget);
    expect(find.text("Couldn't refresh"), findsNothing);
    await _pullToRefresh(tester);
    await tester.pumpAndSettle();
    expect((peopleCalls, transferCalls), (5, 3));

    await _tap(tester, 'Transfers');
    await _pullToRefresh(tester);
    await tester.pumpAndSettle();
    expect((peopleCalls, transferCalls), (7, 5));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect((peopleCalls, transferCalls), (8, 6));

    peopleReply = Completer();
    await _tap(tester, 'Home');
    expect(find.text('Farai'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Switch account'));
    await tester.pumpAndSettle();
    expect(accountCalls, 2);
    await tester.tap(find.text('Ropa'));
    peopleReply.complete(_reply([_recipient]));
    await tester.pump();
    expect(find.text('Hi, Ropa'), findsOneWidget);
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.text('Chipo'), findsNothing);
    expect(find.text('Farai'), findsNothing);
    otherPeopleReply.complete(_reply([]));
    await tester.pumpAndSettle();
    expect(find.text('No saved people yet.'), findsOneWidget);
    expect(find.text('No transfers yet.'), findsOneWidget);
    expect(find.text('Chipo'), findsNothing);
    expect(find.text('Farai'), findsNothing);
  });

  testWidgets('shows the API message when a cached pending transfer is paid', (
    tester,
  ) async {
    _phoneSize(tester, const Size(390, 844));
    var status = 'PENDING';
    var detailCalls = 0;
    var cancelCalls = 0;
    final staleDetail = Completer<http.Response>();
    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('GET', '/customers'):
          return _reply([_customer]);
        case ('GET', '/customers/27/recipients'):
          return _reply([_recipient]);
        case ('GET', '/customers/27/transfers'):
          return _reply([_transfer(status)]);
        case ('GET', '/transfers/51'):
          if (++detailCalls == 2) return staleDetail.future;
          return _reply(_transfer(status));
        case ('PATCH', '/transfers/51/cancel'):
          cancelCalls++;
          status = 'PAID';
          return _reply({
            'detail': 'This transfer has already been paid.',
          }, 409);
        default:
          fail('Unexpected request: ${request.url.path}');
      }
    });

    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam');
    await _tap(tester, 'Chipo Dube');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Chipo Dube');
    expect(detailCalls, 2);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);

    await _tap(tester, 'Cancel transfer');
    await _tap(tester, 'Yes, cancel transfer');
    expect(cancelCalls, 1);
    expect(find.text('This transfer has already been paid.'), findsOneWidget);
    staleDetail.complete(_reply(_transfer('PENDING')));
    await tester.pumpAndSettle();
    expect(detailCalls, 3);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Cancel transfer'), findsNothing);
    expect(find.text('This transfer has already been paid.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text(r'$0.00'), findsOneWidget);
  });

  testWidgets('reuses limits while fetching updated limits for a new send', (
    tester,
  ) async {
    _phoneSize(tester, const Size(390, 844));
    var limitCalls = 0;
    final updatedLimits = Completer<http.Response>();
    final client = MockClient((request) async {
      return switch (request.url.path) {
        '/customers' => _reply([_customer]),
        '/customers/27/recipients' => _reply([_recipient]),
        '/customers/27/transfers' => _reply([]),
        '/transfer-limits' when ++limitCalls == 1 => _reply({
          'currency': 'USD',
          'minimumAmount': '10.00',
          'maximumAmount': '1000.00',
        }),
        '/transfer-limits' => updatedLimits.future,
        _ => fail('Unexpected request: ${request.url.path}'),
      };
    });

    await _loadFonts(tester);
    await tester.pumpWidget(WiremitApp(client: client));
    await tester.pumpAndSettle();
    await _tap(tester, 'Sam');
    await _tap(tester, 'Chipo');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Chipo');
    expect(limitCalls, 2);
    expect(find.text(r'From $10.00 to $1,000.00'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    updatedLimits.complete(
      _reply({
        'currency': 'USD',
        'minimumAmount': '20.00',
        'maximumAmount': '1000.00',
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text(r'From $20.00 to $1,000.00'), findsOneWidget);
  });
}
