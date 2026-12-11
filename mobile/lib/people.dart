import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'api.dart';
import 'ui.dart';

class RecipientList extends StatefulWidget {
  const RecipientList({
    super.key,
    required this.api,
    required this.customerId,
    this.onChoose,
  });

  final TransfersApi api;
  final int customerId;
  final ValueChanged<Person>? onChoose;

  @override
  State<RecipientList> createState() => _RecipientListState();
}

class _RecipientListState extends State<RecipientList> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
        decoration: const InputDecoration(
          labelText: 'Search by name or number',
          prefixIcon: Icon(LucideIcons.search),
        ),
      ),
      const SizedBox(height: 12),
      LoadPanel(
        load: () => widget.api.recipients(widget.customerId),
        builder: (people, reload) {
          final filtered = people
              .where(
                (person) =>
                    person.fullName.toLowerCase().contains(_query) ||
                    person.phone.contains(_query),
              )
              .toList();
          final ordered = [
            ...filtered.where((person) => person.pinned),
            ...filtered.where((person) => !person.pinned),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.userPlus),
                label: const Text('Add person'),
                onPressed: () async {
                  final person = await openPage<Person>(
                    context,
                    PersonForm(api: widget.api, customerId: widget.customerId),
                  );
                  if (!mounted || person == null) return;
                  reload();
                  widget.onChoose?.call(person);
                },
              ),
              const SizedBox(height: 12),
              if (ordered.isEmpty)
                Text(
                  people.isEmpty
                      ? 'No people saved yet.'
                      : 'No people match your search.',
                )
              else
                ListGroup(
                  children: [
                    for (final person in ordered)
                      PersonRow(
                        person,
                        key: ValueKey(person.id),
                        onTap: () async {
                          final choose = widget.onChoose;
                          if (choose != null) {
                            choose(person);
                          } else {
                            await openPage<void>(
                              context,
                              PersonDetail(
                                api: widget.api,
                                customerId: widget.customerId,
                                person: person,
                              ),
                            );
                            reload();
                          }
                        },
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    ],
  );
}

class PersonDetail extends StatefulWidget {
  const PersonDetail({
    super.key,
    required this.api,
    required this.customerId,
    required this.person,
  });

  final TransfersApi api;
  final int customerId;
  final Person person;

  @override
  State<PersonDetail> createState() => _PersonDetailState();
}

class _PersonDetailState extends State<PersonDetail> {
  late Person _person = widget.person;
  bool _saving = false;
  String? _error;

  Future<void> _pin() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final person = await widget.api.updateRecipient(
        widget.customerId,
        _person.id,
        {'pinned': !_person.pinned},
      );
      if (mounted) setState(() => _person = person);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.otherThan());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit() async {
    final person = await openPage<Person>(
      context,
      PersonForm(
        api: widget.api,
        customerId: widget.customerId,
        person: _person,
      ),
    );
    if (mounted && person != null) setState(() => _person = person);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      body: DesignPage(
        back: () => goBack(context),
        children: [
          Center(child: Avatar(_person, size: 76)),
          Center(child: PageTitle(_person.fullName)),
          ListGroup(children: [InfoRow('Mobile number', _person.phone)]),
          FilledButton(
            onPressed: _saving ? null : _edit,
            child: const Text('Edit details'),
          ),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pin,
            icon: Icon(_person.pinned ? LucideIcons.pinOff : LucideIcons.pin),
            label: Text(_person.pinned ? 'Unpin from Home' : 'Pin to Home'),
          ),
          if (_saving) const Skeleton(rows: 1),
          if (_error != null) Problem(_error!),
        ],
      ),
    ),
  );
}

class PersonForm extends StatefulWidget {
  const PersonForm({
    super.key,
    required this.api,
    required this.customerId,
    this.person,
  });

  final TransfersApi api;
  final int customerId;
  final Person? person;

  @override
  State<PersonForm> createState() => _PersonFormState();
}

class _PersonFormState extends State<PersonForm> {
  late final _name = TextEditingController(text: widget.person?.fullName);
  late final _phone = TextEditingController(text: widget.person?.phone);
  bool _saving = false;
  ApiError? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final missing = {
      if (name.isEmpty) 'fullName': 'Enter a full name.',
      if (phone.isEmpty) 'phone': 'Enter a mobile number.',
    };
    if (missing.isNotEmpty) {
      setState(() => _error = ApiError('', fields: missing));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final original = widget.person;
      final person = original == null
          ? await widget.api.addRecipient(widget.customerId, name, phone)
          : await widget.api.updateRecipient(widget.customerId, original.id, {
              'fullName': name,
              'phone': phone,
            });
      if (mounted) Navigator.of(context).pop(person);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      body: DesignPage(
        back: () => goBack(context),
        footer: FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
        children: [
          PageTitle(widget.person == null ? 'Add person' : 'Edit details'),
          TextField(
            controller: _name,
            readOnly: _saving,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Full name',
              errorText: _error?.field('fullName'),
            ),
          ),
          TextField(
            controller: _phone,
            readOnly: _saving,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Mobile number',
              errorText: _error?.field('phone'),
            ),
          ),
          if (_error?.otherThan({'fullName', 'phone'}) case final message?)
            Problem(message),
          if (_saving) const Skeleton(rows: 1),
        ],
      ),
    ),
  );
}
