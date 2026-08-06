import 'package:flutter/material.dart';

import '../models/classification.dart';

abstract final class AppIcons {
  static IconData classification(Classification type) => switch (type) {
        Classification.event => Icons.event_available_outlined,
        Classification.task => Icons.task_alt_outlined,
        Classification.list => Icons.shopping_basket_outlined,
        Classification.preference => Icons.favorite_outline,
        Classification.idea => Icons.tips_and_updates_outlined,
        Classification.memory => Icons.auto_stories_outlined,
        Classification.reminder => Icons.alarm_outlined,
      };
}
