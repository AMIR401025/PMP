import 'package:flutter/cupertino.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';

/// Maps PMPP domain enums and category icon keys to Apple SF-style Cupertino
/// icons and bilingual labels.
class PlanUiHelpers {
  const PlanUiHelpers._();

  static String statusLabel(PlanStatus status, AppLocalizations l10n) {
    switch (status) {
      case PlanStatus.todo:
        return l10n.statusTodo;
      case PlanStatus.inProgress:
        return l10n.statusInProgress;
      case PlanStatus.waiting:
        return l10n.statusWaiting;
      case PlanStatus.done:
        return l10n.statusDone;
      case PlanStatus.cancelled:
        return l10n.statusCancelled;
    }
  }

  static String horizonLabel(PlanHorizon horizon, AppLocalizations l10n) {
    switch (horizon) {
      case PlanHorizon.daily:
        return l10n.horizonDaily;
      case PlanHorizon.shortTerm:
        return l10n.horizonShortTerm;
      case PlanHorizon.longTerm:
        return l10n.horizonLongTerm;
    }
  }

  static String recurrenceLabel(
    PlanRecurrence recurrence,
    AppLocalizations l10n,
  ) {
    switch (recurrence) {
      case PlanRecurrence.none:
        return l10n.t('بدون تکرار', 'One-time');
      case PlanRecurrence.daily:
        return l10n.t('هر روز', 'Daily');
      case PlanRecurrence.weekly:
        return l10n.t('هر هفته', 'Weekly');
      case PlanRecurrence.monthly:
        return l10n.t('هر ماه', 'Monthly');
    }
  }

  static IconData statusIcon(PlanStatus status) {
    switch (status) {
      case PlanStatus.todo:
        return CupertinoIcons.circle;
      case PlanStatus.inProgress:
        return CupertinoIcons.timer;
      case PlanStatus.waiting:
        return CupertinoIcons.hourglass;
      case PlanStatus.done:
        return CupertinoIcons.checkmark_circle_fill;
      case PlanStatus.cancelled:
        return CupertinoIcons.xmark_circle_fill;
    }
  }

  static IconData categoryIcon(String key) {
    switch (key) {
      case 'book':
        return CupertinoIcons.book_fill;
      case 'hammer':
        return CupertinoIcons.hammer_fill;
      case 'calendar':
        return CupertinoIcons.calendar;
      case 'person':
        return CupertinoIcons.person_fill;
      case 'heart':
        return CupertinoIcons.heart_fill;
      case 'star':
        return CupertinoIcons.star_fill;
      case 'briefcase':
        return CupertinoIcons.briefcase_fill;
      default:
        return CupertinoIcons.folder_fill;
    }
  }
}
