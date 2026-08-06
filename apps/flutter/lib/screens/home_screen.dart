import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/action_draft.dart';
import '../models/classification.dart';
import '../models/daily_brief.dart';
import '../models/loom_item.dart';
import '../models/memory_item.dart';
import '../models/reasoning_insight.dart';
import '../services/loom_service.dart';
import '../services/action_engine_service.dart';
import '../services/daily_intelligence_service.dart';
import '../services/memory_reasoning_service.dart';
import '../services/memory_service.dart';
import '../services/personality_service.dart';
import '../services/voice_service.dart';
import '../theme/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  final LoomService _loom = LoomService(
    baseUrl: ApiConfig.baseUrl,
  );

  final MemoryService _memory = MemoryService.instance;
  final VoiceService _voice = VoiceService.instance;
  final PersonalityService _personality = const PersonalityService();
  late final ActionEngineService _actionEngine =
      ActionEngineService(_memory.database);
  late final MemoryReasoningService _reasoning =
      MemoryReasoningService(_memory.graph);
  late final DailyIntelligenceService _dailyIntelligence =
      DailyIntelligenceService(
    memoryService: _memory,
    reasoningService: _reasoning,
  );

  List<LoomItem> _preview = [];
  List<MemoryItem> _saved = [];
  List<ReasoningInsight> _insights = [];
  DailyBrief? _dailyBrief;

  bool _loading = false;
  bool _saving = false;
  bool _openingVoiceTyping = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refreshHome();
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSavedMemories() async {
    try {
      final memories = await _memory.getAllMemories();

      memories.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      if (!mounted) return;

      setState(() {
        _saved = memories;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _personality.analysisUnavailable;
      });
    }
  }

  Future<void> _refreshHome() async {
    await _loadSavedMemories();
    try {
      final brief = await _dailyIntelligence.buildBrief();
      if (!mounted) return;
      setState(() => _dailyBrief = brief);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _personality.analysisUnavailable;
      });
    }
  }

  Future<void> _startVoiceTyping() async {
    if (_openingVoiceTyping) return;

    setState(() {
      _openingVoiceTyping = true;
      _error = null;
    });

    try {
      _inputFocusNode.requestFocus();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await _voice.openWindowsVoiceTyping();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Govori v slovenščini. Za konec znova klikni mikrofon v Windows vrstici.',
          ),
          duration: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _personality.voiceUnavailable;
      });
    } finally {
      if (mounted) {
        setState(() {
          _openingVoiceTyping = false;
        });
      }
    }
  }

  Future<void> _analyze() async {
    final text = _controller.text.trim();

    if (text.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
      _insights = [];
    });

    try {
      final result = await _loom.analyze(text);
      final insights = <ReasoningInsight>[];
      final seenInsights = <String>{};
      for (final item in result.items) {
        final itemInsights = await _reasoning.insightsFor(item);
        for (final insight in itemInsights) {
          final key = '${insight.sourceMemoryId}:${insight.type}';
          if (seenInsights.add(key)) insights.add(insight);
          if (insights.length == 3) break;
        }
        if (insights.length == 3) break;
      }

      if (!mounted) return;

      setState(() {
        _preview = result.items;
        _insights = insights;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _personality.analysisUnavailable;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save({bool confirmActions = false}) async {
    if (_preview.isEmpty || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final now = DateTime.now();

      final memories = _preview.map((item) {
        final details = <String>[
          if (item.date != null && item.date!.isNotEmpty) item.date!,
          if (item.time != null && item.time!.isNotEmpty) item.time!,
          if (item.listName != null && item.listName!.isNotEmpty)
            item.listName!,
          if (item.items.isNotEmpty) item.items.join(', '),
        ];

        return MemoryItem.fromLoomItem(item, timestamp: now)
          ..description = details.isEmpty ? null : details.join(' · ');
      }).toList();

      for (final memory in memories) {
        await _memory.saveMemory(memory);
        if (confirmActions) {
          await _actionEngine.confirmForMemory(memory);
        }
      }

      if (!mounted) return;

      setState(() {
        _saved.insertAll(0, memories);
        _preview = [];
        _insights = [];
        _controller.clear();
      });
      await _refreshHome();
      if (confirmActions && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Spomin in potrjeno dejanje sta lokalno shranjena.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _personality.saveUnavailable;
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MYNDO'),
        actions: const [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text('ALPHA 0.1'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshHome,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  _personality.greeting(DateTime.now()),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_dailyBrief != null) ...[
                  DailyBriefCard(brief: _dailyBrief!),
                  const SizedBox(height: 18),
                ],
                const Text(
                  'Odloži misel.',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Myndo jo bo razumel in uredil.'),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _controller,
                          focusNode: _inputFocusNode,
                          minLines: 3,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText:
                                'Npr. V petek ob treh imam zobozdravnika, potem pa moram še v lekarno.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _openingVoiceTyping
                                  ? null
                                  : _startVoiceTyping,
                              icon: Icon(
                                _openingVoiceTyping
                                    ? Icons.hourglass_top
                                    : Icons.mic,
                              ),
                              label: Text(
                                _openingVoiceTyping ? 'Odpiram …' : 'Govori',
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: _loading ? null : _analyze,
                              icon: const Icon(Icons.auto_awesome),
                              label: Text(
                                _loading
                                    ? 'LOOM razmišlja …'
                                    : 'Naj Myndo razume',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_preview.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Myndo je razumel',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_insights.isNotEmpty)
                    ReasoningInsightsSection(insights: _insights),
                  if (_preview.any(
                    (item) => _actionEngine.prepareFromLoomItem(item) != null,
                  ))
                    ActionProposalSection(
                      drafts: _preview
                          .map(_actionEngine.prepareFromLoomItem)
                          .whereType<ActionDraft>()
                          .toList(),
                      saving: _saving,
                      onConfirm: () => _save(confirmActions: true),
                      onMemoryOnly: _save,
                    ),
                  ..._preview.asMap().entries.map(
                        (entry) => LoomPreviewCard(
                          item: entry.value,
                          onClassificationChanged: (classification) {
                            setState(() {
                              _preview[entry.key] =
                                  entry.value.copyWith(type: classification);
                            });
                          },
                        ),
                      ),
                  if (!_preview.any(
                    (item) => _actionEngine.prepareFromLoomItem(item) != null,
                  ))
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(
                        _saving ? 'Shranjujem …' : 'Potrdi in shrani',
                      ),
                    ),
                ],
                const SizedBox(height: 26),
                const Text(
                  'Shranjeno',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_saved.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text('Še nobene shranjene misli.'),
                    ),
                  ),
                ..._saved.map(
                  (item) => _MemoryItemCard(item: item),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DailyBriefCard extends StatefulWidget {
  const DailyBriefCard({super.key, required this.brief});

  final DailyBrief brief;

  @override
  State<DailyBriefCard> createState() => _DailyBriefCardState();
}

class _DailyBriefCardState extends State<DailyBriefCard> {
  bool _expanded = false;
  final PersonalityService _personality = const PersonalityService();

  DailyBrief get brief => widget.brief;

  @override
  Widget build(BuildContext context) {
    final usefulMemories = _personality.usefulMemories(
      brief.reasoningHighlights,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _personality.dailyTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth >= 720
                ? (constraints.maxWidth - AppSpacing.md) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                _DailyBriefSection(
                  width: cardWidth,
                  icon: Icons.event_available_outlined,
                  color: AppColors.information,
                  title: _personality.todayTitle,
                  lines: brief.todayEvents.isEmpty
                      ? [_personality.calmDay]
                      : _visible(
                          brief.todayEvents
                              .map(_personality.todayEvent)
                              .toList(),
                        ),
                ),
                if (brief.overdueItems.isNotEmpty ||
                    brief.todayTasks.isNotEmpty)
                  _DailyBriefSection(
                    width: cardWidth,
                    icon: Icons.task_alt_outlined,
                    color: AppColors.secondary,
                    title: _personality.tasksTitle,
                    lines: _visible([
                      ...brief.overdueItems.map(_personality.overdueTask),
                      ...brief.todayTasks.map(_personality.todayTask),
                    ]),
                  ),
                if (brief.shoppingItems.isNotEmpty)
                  _DailyBriefSection(
                    width: cardWidth,
                    icon: Icons.shopping_basket_outlined,
                    color: AppColors.warning,
                    title: _personality.shoppingTitle,
                    lines: [_personality.shoppingSummary(brief.shoppingItems)],
                  ),
                _DailyBriefSection(
                  width: cardWidth,
                  icon: Icons.auto_awesome_outlined,
                  color: AppColors.accent,
                  title: _personality.usefulMemoryTitle,
                  lines: usefulMemories.isEmpty
                      ? [_personality.noUsefulMemories]
                      : _visible(
                          usefulMemories
                              .map(_personality.reasoningSummary)
                              .toList(),
                        ),
                ),
                if (brief.upcomingEvents.isNotEmpty)
                  _DailyBriefSection(
                    width: cardWidth,
                    icon: Icons.upcoming_outlined,
                    color: AppColors.information,
                    title: _personality.upcomingTitle,
                    lines: _visible(
                      brief.upcomingEvents
                          .map(_personality.upcomingEvent)
                          .toList(),
                    ),
                  ),
                _DailyBriefSection(
                  width: cardWidth,
                  icon: Icons.bolt_outlined,
                  color: AppColors.primary,
                  title: _personality.openActionsTitle,
                  lines: brief.openActions.isEmpty
                      ? [_personality.noOpenActions]
                      : [_personality.actionSummary(brief.openActions)],
                ),
              ],
            );
          },
        ),
        if (!_expanded && _hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: TextButton(
              onPressed: () => setState(() => _expanded = true),
              child: const Text('Prikaži vse'),
            ),
          ),
      ],
    );
  }

  bool get _hasMore => [
        brief.todayEvents.length,
        brief.overdueItems.length + brief.todayTasks.length,
        brief.shoppingItems.length,
        _personality.usefulMemories(brief.reasoningHighlights).length,
        brief.upcomingEvents.length,
        brief.openActions.length,
      ].any((count) => count > 2);

  List<String> _visible(List<String> lines) =>
      _expanded ? lines : lines.take(2).toList();
}

class _DailyBriefSection extends StatelessWidget {
  const _DailyBriefSection({
    required this.width,
    required this.icon,
    required this.color,
    required this.title,
    required this.lines,
  });

  final double width;
  final IconData icon;
  final Color color;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ...lines.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(line),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionProposalSection extends StatelessWidget {
  const ActionProposalSection({
    super.key,
    required this.drafts,
    required this.saving,
    required this.onConfirm,
    required this.onMemoryOnly,
  });

  final List<ActionDraft> drafts;
  final bool saving;
  final VoidCallback onConfirm;
  final VoidCallback onMemoryOnly;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Predlagano dejanje',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            ...drafts.map(
              (draft) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _actionLabel(draft.actionType),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(draft.title),
                    if (draft.date?.isNotEmpty == true)
                      Text('Datum: ${draft.date}'),
                    if (draft.time?.isNotEmpty == true)
                      Text('Čas: ${draft.time}'),
                    if (draft.people.isNotEmpty)
                      Text('Osebe: ${draft.people.join(', ')}'),
                    if (draft.items.isNotEmpty)
                      Text('Elementi: ${draft.items.join(', ')}'),
                  ],
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: saving ? null : onConfirm,
                  child: const Text('Potrdi dejanje'),
                ),
                OutlinedButton(
                  onPressed: saving ? null : onMemoryOnly,
                  child: const Text('Samo shrani v spomin'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _actionLabel(String type) => switch (type) {
        ActionType.calendarEvent => 'Dodaj v koledar',
        ActionType.reminder => 'Ustvari opomnik',
        ActionType.task => 'Dodaj opravilo',
        ActionType.shoppingList => 'Dodaj na nakupovalni seznam',
        _ => '',
      };
}

class ReasoningInsightsSection extends StatelessWidget {
  const ReasoningInsightsSection({
    super.key,
    required this.insights,
  });

  final List<ReasoningInsight> insights;
  static const PersonalityService _personality = PersonalityService();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _personality.reasoningIntro,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            ...insights.map(
              (insight) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _personality.insightTitle(insight),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: insight.type ==
                                ReasoningInsightType.potentialDuplicate
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(insight.text),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(label: Text(insight.entityName)),
                        const Chip(
                          avatar: Icon(Icons.history, size: 16),
                          label: Text('Že shranjeni spomin'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoomPreviewCard extends StatelessWidget {
  const LoomPreviewCard({
    super.key,
    required this.item,
    this.onClassificationChanged,
  });

  final LoomItem item;
  final ValueChanged<Classification>? onClassificationChanged;

  @override
  Widget build(BuildContext context) {
    final details = [
      item.date,
      item.time,
      item.listName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');

    final subtitleParts = <String>[
      if (details.isNotEmpty) details,
      '${(item.confidence * 100).round()} % zanesljivost',
      if (item.people.isNotEmpty) 'Osebe: ${item.people.join(', ')}',
      if (item.items.isNotEmpty) 'Elementi: ${item.items.join(', ')}',
    ];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              _classificationColor(item.type).withValues(alpha: 0.12),
          child: Icon(
            AppIcons.classification(item.type),
            color: _classificationColor(item.type),
          ),
        ),
        title: Text(item.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<Classification>(
              value: item.type,
              isExpanded: true,
              onChanged: onClassificationChanged == null
                  ? null
                  : (value) {
                      if (value != null) onClassificationChanged!(value);
                    },
              items: Classification.values
                  .map(
                    (classification) => DropdownMenuItem(
                      value: classification,
                      child: Text(classification.label),
                    ),
                  )
                  .toList(),
            ),
            if (item.needsConfirmation)
              Text(
                'Preveri pred shranjevanjem',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (subtitleParts.isNotEmpty) Text(subtitleParts.join('\n')),
          ],
        ),
      ),
    );
  }

  static Color _classificationColor(Classification type) => switch (type) {
        Classification.event => AppColors.event,
        Classification.task => AppColors.task,
        Classification.reminder => AppColors.reminder,
        Classification.list => AppColors.shopping,
        Classification.preference => AppColors.accent,
        Classification.idea => AppColors.warning,
        Classification.memory => AppColors.primary,
      };
}

class _MemoryItemCard extends StatelessWidget {
  const _MemoryItemCard({
    required this.item,
  });

  final MemoryItem item;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      item.classification.label,
      '${(item.confidence * 100).round()} % zanesljivost',
      if (item.needsConfirmation) 'Potrebna je potrditev',
      if (item.people.isNotEmpty) 'Osebe: ${item.people.join(', ')}',
      if (item.date?.isNotEmpty ?? false) 'Datum: ${item.date}',
      if (item.time?.isNotEmpty ?? false) 'Čas: ${item.time}',
      if (item.items.isNotEmpty) 'Elementi: ${item.items.join(', ')}',
      if (item.description != null && item.description!.isNotEmpty)
        item.description!,
    ];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.check),
        ),
        title: Text(item.title),
        subtitle: Text(subtitleParts.join('\n')),
      ),
    );
  }
}
