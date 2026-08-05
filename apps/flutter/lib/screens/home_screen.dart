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
import '../services/voice_service.dart';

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
        _error = 'Shranjeni podatki se niso mogli naložiti: $e';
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
        _error = 'Dnevni pregled se ni mogel naložiti: $e';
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
        _error = e.toString().replaceFirst('Exception: ', '');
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
        _error = e.toString().replaceFirst('Exception: ', '');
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
        _error = 'Shranjevanje ni uspelo: $e';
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
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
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
                          onPressed:
                              _openingVoiceTyping ? null : _startVoiceTyping,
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
                            _loading ? 'LOOM razmišlja …' : 'Naj Myndo razume',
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
    );
  }
}

class DailyBriefCard extends StatelessWidget {
  const DailyBriefCard({super.key, required this.brief});

  final DailyBrief brief;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Današnji pregled',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (brief.todayEvents.isNotEmpty)
              _DailyBriefSection(
                title: '📅 Danes',
                lines: brief.todayEvents.map(_memoryLine).toList(),
              ),
            if (brief.overdueItems.isNotEmpty || brief.todayTasks.isNotEmpty)
              _DailyBriefSection(
                title: '✅ Naloge',
                lines: [
                  ...brief.overdueItems.map(
                    (memory) => 'Zapadlo: ${_memoryLine(memory)}',
                  ),
                  ...brief.todayTasks.map(_memoryLine),
                ],
              ),
            if (brief.shoppingItems.isNotEmpty)
              _DailyBriefSection(
                title: '🛒 Nakupi',
                lines: brief.shoppingItems.map(_memoryLine).toList(),
              ),
            if (brief.reasoningHighlights.isNotEmpty)
              _DailyBriefSection(
                title: '💡 Koristen spomin',
                lines: brief.reasoningHighlights
                    .map((insight) => insight.text)
                    .toList(),
              ),
            if (brief.upcomingEvents.isNotEmpty)
              _DailyBriefSection(
                title: '📅 Prihajajoči dogodki',
                lines: brief.upcomingEvents.map(_memoryLine).toList(),
              ),
            if (brief.openActions.isNotEmpty)
              _DailyBriefSection(
                title: '⚡ Odprta dejanja',
                lines: brief.openActions.map((action) => action.title).toList(),
              ),
          ],
        ),
      ),
    );
  }

  static String _memoryLine(MemoryItem memory) {
    final prefix = [memory.date, memory.time]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(' ');
    return prefix.isEmpty ? memory.title : '$prefix · ${memory.title}';
  }
}

class _DailyBriefSection extends StatelessWidget {
  const _DailyBriefSection({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          ...lines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(line),
            ),
          ),
        ],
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
              'Koristen kontekst iz spomina',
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
                      insight.title,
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
        leading: const CircleAvatar(
          child: Icon(Icons.auto_awesome),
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
