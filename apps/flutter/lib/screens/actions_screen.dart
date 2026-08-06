import 'package:flutter/material.dart';

import '../models/action_draft.dart';
import '../services/action_engine_service.dart';
import '../services/memory_service.dart';
import '../services/personality_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class ActionsScreen extends StatefulWidget {
  const ActionsScreen({super.key, this.actionEngine, this.initialActions});

  final ActionEngineService? actionEngine;
  final List<ActionDraft>? initialActions;

  static bool matchesFilter(ActionDraft action, String filter) {
    return switch (filter) {
      'calendar' => action.actionType == ActionType.calendarEvent,
      'reminders' => action.actionType == ActionType.reminder,
      'tasks' => action.actionType == ActionType.task,
      'shopping' => action.actionType == ActionType.shoppingList,
      'completed' => action.status == ActionStatus.completed,
      'cancelled' => action.status == ActionStatus.cancelled,
      _ => true,
    };
  }

  @override
  State<ActionsScreen> createState() => _ActionsScreenState();
}

class _ActionsScreenState extends State<ActionsScreen> {
  static const PersonalityService _personality = PersonalityService();
  late final ActionEngineService _engine = widget.actionEngine ??
      ActionEngineService(MemoryService.instance.database);
  late List<ActionDraft> _actions = List.of(widget.initialActions ?? const []);
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    if (widget.initialActions == null) _load();
  }

  Future<void> _load() async {
    final actions = await _engine.getAll();
    if (mounted) setState(() => _actions = actions);
  }

  List<ActionDraft> get _visible => _actions.where((action) {
        return ActionsScreen.matchesFilter(action, _filter);
      }).toList();

  Future<void> _complete(ActionDraft action) async {
    await _engine.complete(action.id);
    await _load();
  }

  Future<void> _cancel(ActionDraft action) async {
    await _engine.cancel(action.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dejanja')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const {
                    'all': 'Vsa',
                    'calendar': 'Koledar',
                    'reminders': 'Opomniki',
                    'tasks': 'Opravila',
                    'shopping': 'Nakupi',
                    'completed': 'Zaključena',
                    'cancelled': 'Preklicana',
                  }.entries.map((entry) {
                    return _ActionFilterChip(
                      label: entry.value,
                      selected: _filter == entry.key,
                      onSelected: () => setState(() => _filter = entry.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (_visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        _filter == 'all'
                            ? _personality.noOpenActions
                            : _personality.noFilteredActions,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ..._visible.map(
                  (action) => ActionDraftCard(
                    action: action,
                    onComplete: () => _complete(action),
                    onCancel: () => _cancel(action),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionFilterChip extends StatelessWidget {
  const _ActionFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class ActionDraftCard extends StatelessWidget {
  const ActionDraftCard({
    super.key,
    required this.action,
    required this.onComplete,
    required this.onCancel,
  });

  final ActionDraft action;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canChangeStatus = action.status == ActionStatus.confirmed;
    final details = [
      actionTypeLabel(action.actionType),
      if (action.date?.isNotEmpty == true) action.date!,
      if (action.time?.isNotEmpty == true) action.time!,
      'Status: ${statusLabel(action.status)}',
    ];
    final muted = action.status == ActionStatus.completed ||
        action.status == ActionStatus.cancelled;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: muted ? 0.68 : 1,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        scale: muted ? 0.99 : 1,
        child: Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_typeIcon(action.actionType),
                        color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        action.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Chip(
                      backgroundColor:
                          _statusColor(action.status).withValues(alpha: 0.12),
                      side: BorderSide.none,
                      avatar: Icon(
                        _statusIcon(action.status),
                        size: 16,
                        color: _statusColor(action.status),
                      ),
                      label: Text(statusLabel(action.status)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(details.take(details.length - 1).join(' · ')),
                if (canChangeStatus) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: onComplete,
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Zaključi'),
                      ),
                      TextButton.icon(
                        onPressed: onCancel,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Prekliči'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static IconData _typeIcon(String type) => switch (type) {
        ActionType.calendarEvent => Icons.calendar_today_outlined,
        ActionType.reminder => Icons.notifications_none,
        ActionType.task => Icons.check_circle_outline,
        ActionType.shoppingList => Icons.shopping_bag_outlined,
        _ => Icons.bolt_outlined,
      };

  static Color _statusColor(String status) => switch (status) {
        ActionStatus.confirmed => AppColors.information,
        ActionStatus.completed => AppColors.success,
        ActionStatus.cancelled => AppColors.danger,
        _ => AppColors.warning,
      };

  static IconData _statusIcon(String status) => switch (status) {
        ActionStatus.confirmed => Icons.schedule_outlined,
        ActionStatus.completed => Icons.check_circle_outline,
        ActionStatus.cancelled => Icons.cancel_outlined,
        _ => Icons.edit_outlined,
      };

  static String actionTypeLabel(String type) => switch (type) {
        ActionType.calendarEvent => 'Koledar',
        ActionType.reminder => 'Opomnik',
        ActionType.task => 'Opravilo',
        ActionType.shoppingList => 'Nakupovalni seznam',
        _ => 'Brez dejanja',
      };

  static String statusLabel(String status) => switch (status) {
        ActionStatus.confirmed => 'Potrjeno',
        ActionStatus.completed => 'Zaključeno',
        ActionStatus.cancelled => 'Preklicano',
        _ => 'Osnutek',
      };
}
