import 'package:flutter/material.dart';

import '../data/api.dart';
import '../people/avatar.dart';
import '../people/recipient_list.dart';
import '../send/send_screen.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/request_panel.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import '../transfers/status_filter.dart';
import '../transfers/transfer_detail.dart';
import '../transfers/transfer_feed.dart';
import '../transfers/transfers_header.dart';
import 'bottom_bar.dart';
import 'home_header.dart';

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.api,
    required this.customer,
    required this.switchAccount,
  });

  final TransfersApi api;
  final Person customer;
  final VoidCallback switchAccount;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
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
            footer: BottomBar(_tab, (index) => setState(() => _tab = index)),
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
                      HomeHeader(
                        customer: widget.customer,
                        transfers: activity,
                        loading: activity == null && activityError == null,
                        topPadding: topInset(context, 24),
                        onSwitchAccount: widget.switchAccount,
                        onSend: savedPeople != null && activity != null
                            ? _send
                            : null,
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
