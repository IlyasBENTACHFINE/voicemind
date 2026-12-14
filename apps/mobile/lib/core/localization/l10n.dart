import 'package:material_ui/material_ui.dart';

import '../../features/ai_processing/domain/extraction_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

export '../../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String get localeName => Localizations.localeOf(this).toLanguageTag();
}

const supportedLocales = [Locale('en'), Locale('fr'), Locale('ar')];

/// Localized labels for domain enums.
extension DomainLabels on AppLocalizations {
  String itemType(ItemType t) => switch (t) {
    ItemType.task => typeTask,
    ItemType.event => typeEvent,
    ItemType.reminder => typeReminder,
    ItemType.note => typeNote,
    ItemType.idea => typeIdea,
    ItemType.shoppingList => typeShopping,
  };

  String priority(int p) => switch (p) {
    1 => priorityLow,
    2 => priorityMedium,
    3 => priorityHigh,
    _ => priorityNone,
  };

  String category(String? c) => switch (c) {
    'work' => categoryWork,
    'personal' => categoryPersonal,
    'health' => categoryHealth,
    'finance' => categoryFinance,
    'home' => categoryHome,
    'learning' => categoryLearning,
    'shopping' => categoryShopping,
    'other' => categoryOther,
    _ => '—',
  };

  String recurrence(String? r) => switch (r) {
    'daily' => recurrenceDaily,
    'weekly' => recurrenceWeekly,
    'monthly' => recurrenceMonthly,
    'yearly' => recurrenceYearly,
    _ => recurrenceNone,
  };
}

abstract final class ItemVisuals {
  static IconData icon(ItemType t) => switch (t) {
    ItemType.task => Icons.check_circle_outline_rounded,
    ItemType.event => Icons.event_rounded,
    ItemType.reminder => Icons.notifications_none_rounded,
    ItemType.note => Icons.notes_rounded,
    ItemType.idea => Icons.lightbulb_outline_rounded,
    ItemType.shoppingList => Icons.shopping_bag_outlined,
  };

  static Color color(ItemType t) => switch (t) {
    ItemType.task => AppColors.task,
    ItemType.event => AppColors.event,
    ItemType.reminder => AppColors.reminder,
    ItemType.note => AppColors.note,
    ItemType.idea => AppColors.idea,
    ItemType.shoppingList => AppColors.shopping,
  };

  static Color priority(int p) => switch (p) {
    3 => AppColors.danger,
    2 => AppColors.warning,
    1 => AppColors.event,
    _ => Colors.transparent,
  };
}
