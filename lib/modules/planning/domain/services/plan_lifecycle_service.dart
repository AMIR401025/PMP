import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/entities/sub_task.dart';

/// Aggregated metrics powering the Short-Term & Long-Term Dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.activeGoalCount,
    required this.inProgressCount,
    required this.completedCount,
    required this.averageProgress,
    required this.categoryProgress,
  });

  final int activeGoalCount;
  final int inProgressCount;
  final int completedCount;
  final int averageProgress;
  final Map<String, int> categoryProgress;
}

/// Pure domain business rules for plan lifecycles, priority sorting,
/// calendar-based Today surfacing, smart rollover, and recurrence.
class PlanLifecycleService {
  const PlanLifecycleService._();

  /// Returns all plans scheduled for [day]:
  /// - Daily items targeting [day] (or created on [day] when unscheduled)
  /// - Short-Term and Long-Term goals whose `targetDate` falls on [day]
  ///   (so reaching a goal's date surfaces it on Today automatically while
  ///    preserving it in the Short-Term/Long-Term Dashboard).
  static List<PlanItem> plansForDay(List<PlanItem> items, DateTime day) {
    final normalizedDay = AppDateFormatter.startOfLocalDay(day);
    final matches = items.where((item) {
      if (item.horizon == PlanHorizon.daily) {
        final target = item.targetDate ?? item.createdAt;
        return AppDateFormatter.isSameLocalDay(target, normalizedDay);
      }
      if (item.targetDate == null) return false;
      return AppDateFormatter.isSameLocalDay(item.targetDate!, normalizedDay);
    }).toList();
    return sortPlans(matches);
  }

  /// Sorts plans so active tasks (`inProgress`, `todo`, `waiting`) appear first
  /// ordered by [PlanPriority] (`high` -> `medium` -> `low`), while completed
  /// (`done`) and struck-through (`cancelled`) items sink to the bottom.
  static List<PlanItem> sortPlans(List<PlanItem> items) {
    final sorted = List<PlanItem>.of(items);
    sorted.sort((a, b) {
      final termCmp = _terminalRank(a.status).compareTo(_terminalRank(b.status));
      if (termCmp != 0) return termCmp;

      if (!a.isTerminal) {
        final priCmp = a.priority.sortRank.compareTo(b.priority.sortRank);
        if (priCmp != 0) return priCmp;

        final statusCmp =
            _activeStatusRank(a.status).compareTo(_activeStatusRank(b.status));
        if (statusCmp != 0) return statusCmp;
      }

      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      if (orderCmp != 0) return orderCmp;
      return b.createdAt.compareTo(a.createdAt);
    });
    return sorted;
  }

  static int _terminalRank(PlanStatus status) {
    if (status == PlanStatus.done) return 1;
    if (status == PlanStatus.cancelled) return 2;
    return 0;
  }

  static int _activeStatusRank(PlanStatus status) {
    switch (status) {
      case PlanStatus.inProgress:
        return 0;
      case PlanStatus.todo:
        return 1;
      case PlanStatus.waiting:
        return 2;
      case PlanStatus.done:
      case PlanStatus.cancelled:
        return 3;
    }
  }

  /// Returns all past-due plans that are still unfinished (any status except
  /// `done` or `cancelled`, including `todo`, `inProgress`, and `waiting`)
  /// so they automatically carry over to Today.
  static List<PlanItem> findRolloverCandidates(
    List<PlanItem> items,
    DateTime now,
  ) {
    final todayStart = AppDateFormatter.startOfLocalDay(now);
    return items.where((item) {
      if (item.isTerminal) return false;
      final DateTime? target = item.horizon == PlanHorizon.daily
          ? (item.targetDate ?? item.createdAt)
          : item.targetDate;
      if (target == null) return false;
      return AppDateFormatter.startOfLocalDay(target).isBefore(todayStart);
    }).toList();
  }

  static PlanItem rolloverToDate(
    PlanItem item,
    DateTime targetDay,
    DateTime now,
  ) {
    return item.copyWith(
      targetDate: AppDateFormatter.startOfLocalDay(targetDay),
      updatedAt: now,
    );
  }

  static PlanItem applyStatusChange(
    PlanItem item,
    PlanStatus newStatus,
    DateTime now, {
    String? waitingFor,
    DateTime? followUpAt,
  }) {
    if (newStatus == PlanStatus.done) {
      return item.copyWith(
        status: PlanStatus.done,
        progress: 100,
        completedAt: now,
        updatedAt: now,
      );
    }

    if (newStatus == PlanStatus.waiting) {
      return item.copyWith(
        status: PlanStatus.waiting,
        waitingFor: waitingFor ?? item.waitingFor,
        followUpAt:
            followUpAt ?? item.followUpAt ?? now.add(const Duration(days: 2)),
        clearCompletedAt: true,
        updatedAt: now,
      );
    }

    return item.copyWith(
      status: newStatus,
      progress: item.status == PlanStatus.done && item.subtasks.isEmpty
          ? 0
          : item.progress,
      clearCompletedAt: true,
      updatedAt: now,
    );
  }

  static PlanItem toggleSubTask(
    PlanItem item,
    String subTaskId,
    DateTime now,
  ) {
    final updatedSubtasks = item.subtasks
        .map((s) => s.id == subTaskId ? s.copyWith(isDone: !s.isDone) : s)
        .toList();

    final allDone =
        updatedSubtasks.isNotEmpty && updatedSubtasks.every((s) => s.isDone);
    final anyDone = updatedSubtasks.any((s) => s.isDone);

    var nextStatus = item.status;
    DateTime? nextCompletedAt = item.completedAt;
    if (allDone) {
      nextStatus = PlanStatus.done;
      nextCompletedAt = now;
    } else if (anyDone && item.status == PlanStatus.todo) {
      nextStatus = PlanStatus.inProgress;
      nextCompletedAt = null;
    } else if (!allDone && item.status == PlanStatus.done) {
      nextStatus = anyDone ? PlanStatus.inProgress : PlanStatus.todo;
      nextCompletedAt = null;
    }

    final doneCount = updatedSubtasks.where((s) => s.isDone).length;
    final pct = updatedSubtasks.isEmpty
        ? item.progress
        : ((doneCount / updatedSubtasks.length) * 100).round();

    return item.copyWith(
      subtasks: updatedSubtasks,
      status: nextStatus,
      progress: pct,
      completedAt: nextCompletedAt,
      clearCompletedAt: nextCompletedAt == null,
      updatedAt: now,
    );
  }

  static PlanItem? buildNextRecurrence({
    required PlanItem completedItem,
    required String newId,
    required DateTime now,
  }) {
    if (completedItem.recurrence == PlanRecurrence.none) return null;

    final baseDate = completedItem.targetDate ?? now;
    final nextTarget = _advanceDate(baseDate, completedItem.recurrence);
    final nextReminder = completedItem.reminderAt == null
        ? null
        : _advanceDate(completedItem.reminderAt!, completedItem.recurrence);

    final resetSubtasks = completedItem.subtasks
        .map((s) => SubTask(id: s.id, title: s.title, isDone: false))
        .toList();

    return PlanItem(
      id: newId,
      title: completedItem.title,
      notes: completedItem.notes,
      horizon: completedItem.horizon,
      categoryId: completedItem.categoryId,
      status: PlanStatus.todo,
      priority: completedItem.priority,
      progress: 0,
      parentId: completedItem.parentId,
      subtasks: resetSubtasks,
      targetDate: nextTarget,
      reminderAt: nextReminder,
      recurrence: completedItem.recurrence,
      sortOrder: completedItem.sortOrder,
      createdAt: now,
      updatedAt: now,
    );
  }

  static int computeParentRollupProgress(
    PlanItem parent,
    List<PlanItem> allItems,
  ) {
    final children = allItems
        .where((item) =>
            item.parentId == parent.id && item.status != PlanStatus.cancelled)
        .toList();
    if (children.isEmpty) return parent.effectiveProgress;
    final total = children.fold<int>(0, (sum, c) => sum + c.effectiveProgress);
    return (total / children.length).round();
  }

  static DashboardSummary computeDashboardSummary(List<PlanItem> allItems) {
    final strategicGoals = allItems
        .where((p) =>
            p.horizon != PlanHorizon.daily && p.status != PlanStatus.cancelled)
        .toList();

    if (strategicGoals.isEmpty) {
      return const DashboardSummary(
        activeGoalCount: 0,
        inProgressCount: 0,
        completedCount: 0,
        averageProgress: 0,
        categoryProgress: {},
      );
    }

    var completed = 0;
    var inProgress = 0;
    var totalPct = 0;
    final catTotals = <String, List<int>>{};

    for (final goal in strategicGoals) {
      final pct = computeParentRollupProgress(goal, allItems);
      totalPct += pct;
      if (goal.status == PlanStatus.done) completed++;
      if (goal.status == PlanStatus.inProgress) inProgress++;

      final catKey = goal.categoryId ?? 'uncategorized';
      catTotals.putIfAbsent(catKey, () => []).add(pct);
    }

    final catAverages = <String, int>{};
    for (final entry in catTotals.entries) {
      final sum = entry.value.fold<int>(0, (a, b) => a + b);
      catAverages[entry.key] = (sum / entry.value.length).round();
    }

    return DashboardSummary(
      activeGoalCount: strategicGoals.length - completed,
      inProgressCount: inProgress,
      completedCount: completed,
      averageProgress: (totalPct / strategicGoals.length).round(),
      categoryProgress: catAverages,
    );
  }

  static DateTime _advanceDate(DateTime date, PlanRecurrence recurrence) {
    switch (recurrence) {
      case PlanRecurrence.none:
        return date;
      case PlanRecurrence.daily:
        return date.add(const Duration(days: 1));
      case PlanRecurrence.weekly:
        return date.add(const Duration(days: 7));
      case PlanRecurrence.monthly:
        final nextMonth = date.month == 12 ? 1 : date.month + 1;
        final nextYear = date.month == 12 ? date.year + 1 : date.year;
        final maxDay = DateTime(nextYear, nextMonth + 1, 0).day;
        final clampedDay = date.day > maxDay ? maxDay : date.day;
        return DateTime(
          nextYear,
          nextMonth,
          clampedDay,
          date.hour,
          date.minute,
          date.second,
        );
    }
  }
}
