import 'package:flutter/material.dart';

import '../models/action_draft.dart';
import '../models/entity_node.dart';
import '../models/memory_item.dart';
import '../models/person_profile.dart';
import '../services/memory_service.dart';
import '../services/person_profile_service.dart';
import '../services/personality_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class PersonDetailScreen extends StatefulWidget {
  const PersonDetailScreen({
    super.key,
    required this.person,
    this.memoryService,
  });

  final EntityNode person;
  final MemoryService? memoryService;

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  late final MemoryService _memory =
      widget.memoryService ?? MemoryService.instance;
  late final PersonProfileService _profiles =
      PersonProfileService(_memory.database);
  late final Future<({PersonProfile profile, int maximumMentions})> _data =
      _load();

  Future<({PersonProfile profile, int maximumMentions})> _load() async => (
        profile: await _profiles.build(widget.person),
        maximumMentions: await _profiles.maximumPersonMentionCount(),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.person.displayName)),
      body: FutureBuilder<({PersonProfile profile, int maximumMentions})>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
                child: Text('Profila ni bilo mogoče naložiti.'));
          }
          return PersonDetailContent(
            profile: snapshot.data!.profile,
            maximumMentions: snapshot.data!.maximumMentions,
          );
        },
      ),
    );
  }
}

class PersonDetailContent extends StatelessWidget {
  const PersonDetailContent({
    super.key,
    required this.profile,
    required this.maximumMentions,
  });

  final PersonProfile profile;
  final int maximumMentions;
  static const _personality = PersonalityService();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _header(context),
            const SizedBox(height: AppSpacing.lg),
            _knowledge(context),
            if (profile.preferences.isNotEmpty)
              _memorySection(context, 'Preference', profile.preferences),
            if (profile.events.isNotEmpty)
              _memorySection(context, 'Dogodki', profile.events),
            if (profile.openActions.isNotEmpty) _actions(context),
            if (profile.relatedPeople.isNotEmpty) _people(context),
            if (profile.recentMemories.isNotEmpty)
              _memorySection(
                context,
                'Zadnji spomini',
                profile.recentMemories,
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  child: Icon(Icons.person_outline, size: 30),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.name,
                          style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                        List.filled(profile.relationshipStrength, '★').join() +
                            List.filled(
                              5 - profile.relationshipStrength,
                              '☆',
                            ).join(),
                        semanticsLabel:
                            'Moč odnosa ${profile.relationshipStrength} od 5',
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(_personality.personSummary(
              profile,
              maximumMentionCount: maximumMentions,
            )),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                _stat('Spomini', '${profile.memoryCount}'),
                _stat('Prvič omenjen', _date(profile.firstMentioned)),
                _stat('Nazadnje omenjen', _date(profile.lastMentioned)),
                _stat('Pomembnost', '${profile.importance}/5'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );

  Widget _knowledge(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Card(
          color: AppColors.primarySoft,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kaj trenutno vem',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                if (profile.currentKnowledge.isEmpty)
                  const Text('O tej osebi še nimam trajnih informacij.')
                else
                  ...profile.currentKnowledge.map(
                    (knowledge) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 7),
                            child: Icon(Icons.circle, size: 6),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(knowledge.text)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

  Widget _memorySection(
    BuildContext context,
    String title,
    Iterable<MemoryItem> items,
  ) {
    final values = items.toList();
    return _profileSection(
      context,
      title,
      values.map(
        (item) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item.title),
        ),
      ),
    );
  }

  Widget _actions(BuildContext context) => _profileSection(
        context,
        'Odprta dejanja',
        profile.openActions.map(
          (action) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bolt_outlined),
            title: Text(action.title),
            subtitle: Text(_actionLabel(action)),
          ),
        ),
      );

  Widget _people(BuildContext context) => _profileSection(
        context,
        'Povezane osebe',
        [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: profile.relatedPeople
                .map((connection) => Chip(
                      avatar: const Icon(Icons.person_outline, size: 16),
                      label: Text(
                        '${connection.person.displayName} · ${connection.sharedMemories}',
                      ),
                    ))
                .toList(),
          ),
        ],
      );

  Widget _profileSection(
    BuildContext context,
    String title,
    Iterable<Widget> children,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                ...children,
              ],
            ),
          ),
        ),
      );

  static String _date(DateTime? value) => value == null
      ? 'Ni podatka'
      : '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

  static String _actionLabel(ActionDraft action) => [
        action.actionType.replaceAll('_', ' '),
        if (action.date?.isNotEmpty == true) action.date!,
        if (action.time?.isNotEmpty == true) action.time!,
      ].join(' · ');
}
