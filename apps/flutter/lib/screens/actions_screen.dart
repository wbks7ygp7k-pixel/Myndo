import 'package:flutter/material.dart';

import '../models/action_draft.dart';
import '../services/action_engine_service.dart';
import '../services/memory_service.dart';

class ActionsScreen extends StatefulWidget {
  const ActionsScreen({super.key, this.actionEngine, this.initialActions});

  final ActionEngineService? actionEngine;
  final List<ActionDraft>? initialActions;

  @override
  State<ActionsScreen> createState() => _ActionsScreenState();
}

class _ActionsScreenState extends State<ActionsScreen> {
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
        return _ActionsScreenState.matchesFilter(action, _filter);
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
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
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
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Ni dejanj za izbrani filter.')),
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
    );
  }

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
    return Card(
      child: ListTile(
        title: Text(action.title),
        subtitle: Text(details.join(' · ')),
        trailing: canChangeStatus
            ? Wrap(
                spacing: 6,
                children: [
                  TextButton(
                      onPressed: onComplete, child: const Text('Zaključi')),
                  TextButton(
                      onPressed: onCancel, child: const Text('Prekliči')),
                ],
              )
            : null,
      ),
    );
  }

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
