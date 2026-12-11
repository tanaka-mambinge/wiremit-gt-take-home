import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'avatar.dart';

class RecipientList extends StatefulWidget {
  const RecipientList({super.key, required this.people, this.onChoose});

  final List<Person> people;
  final ValueChanged<Person>? onChoose;

  @override
  State<RecipientList> createState() => _RecipientListState();
}

class _RecipientListState extends State<RecipientList> {
  String _query = '';

  bool _matches(Person person) {
    final query = _query.trim().toLowerCase();
    final number = query.replaceAll(RegExp(r'[\s()-]'), '');
    return person.fullName.toLowerCase().contains(query) ||
        (number.isNotEmpty &&
            person.phone.replaceAll(RegExp(r'[\s()-]'), '').contains(number));
  }

  Widget _group(String title, List<Person> people) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title),
      const SizedBox(height: 14),
      ListGroup(
        children: [
          for (final person in people)
            _PersonRow(
              person,
              onTap: widget.onChoose == null
                  ? null
                  : () => widget.onChoose!(person),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final matches = widget.people.where(_matches).toList();
    final pinned = matches.where((person) => person.pinned).toList();
    final others = matches.where((person) => !person.pinned).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          style: type(15),
          decoration: InputDecoration(
            hintText: 'Search by name or number',
            hintStyle: type(15, color: const Color(0xFF767676)),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 16, right: 10),
              child: Icon(LucideIcons.search, size: 20, color: Palette.muted),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0),
            constraints: const BoxConstraints(minHeight: 52),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Palette.lineStrong,
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Palette.lineStrong,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (matches.isEmpty)
          BlankCard(
            widget.people.isEmpty
                ? 'No saved people yet.'
                : 'No matching people.',
          )
        else if (widget.onChoose != null)
          _group('Saved people', matches)
        else ...[
          if (pinned.isNotEmpty) _group('Pinned to Home', pinned),
          if (pinned.isNotEmpty && others.isNotEmpty)
            const SizedBox(height: 14),
          if (others.isNotEmpty) _group('Everyone else', others),
        ],
      ],
    );
  }
}

class RecipientListSkeleton extends StatelessWidget {
  const RecipientListSkeleton({super.key, this.choosing = false});

  final bool choosing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Surface(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          spacing: 10,
          children: [
            const SkeletonBlock(20, 20),
            Expanded(child: SkeletonLine(148, type(15))),
          ],
        ),
      ),
      SkeletonLine(88, type(13, weight: FontWeight.w700)),
      ListGroup(
        children: [
          for (var i = 0; i < 3; i++)
            SkeletonListRow(
              avatarSize: 44,
              height: 68,
              trailing: choosing
                  ? const SkeletonBlock(22, 18)
                  : const SkeletonBlock(36, 36, radius: 12),
            ),
        ],
      ),
    ],
  );
}

class _PersonRow extends StatelessWidget {
  const _PersonRow(this.person, {this.onTap});
  final Person person;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Avatar(person, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.fullName,
                    style: type(15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    person.displayPhone,
                    style: type(13, color: Palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (onTap != null)
              const SizedBox(
                width: 22,
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: Palette.faint,
                ),
              )
            else
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: person.pinned ? Palette.tint : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  LucideIcons.pin,
                  size: 18,
                  color: person.pinned ? Palette.greenText : Palette.faint,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
