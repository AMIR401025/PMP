import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';

/// Standard input contract sent to any [AiPlannerEngine] implementation.
class AiParseRequest {
  const AiParseRequest({
    required this.rawText,
    required this.categories,
    required this.now,
    required this.localeCode,
  });

  final String rawText;
  final List<PlanCategory> categories;
  final DateTime now;
  final String localeCode;
}

/// Editable preview draft produced by [AiPlannerEngine].
/// Never persisted directly without explicit user confirmation.
class AiPlanDraft {
  const AiPlanDraft({
    required this.tempId,
    required this.title,
    this.notes = '',
    this.horizon = PlanHorizon.daily,
    this.categoryId,
    this.status = PlanStatus.todo,
    this.priority = PlanPriority.medium,
    this.targetDate,
    this.reminderAt,
    this.waitingFor,
    this.followUpAt,
    this.recurrence = PlanRecurrence.none,
    this.subtaskTitles = const [],
  });

  final String tempId;
  final String title;
  final String notes;
  final PlanHorizon horizon;
  final String? categoryId;
  final PlanStatus status;
  final PlanPriority priority;
  final DateTime? targetDate;
  final DateTime? reminderAt;
  final String? waitingFor;
  final DateTime? followUpAt;
  final PlanRecurrence recurrence;
  final List<String> subtaskTitles;

  AiPlanDraft copyWith({
    String? tempId,
    String? title,
    String? notes,
    PlanHorizon? horizon,
    String? categoryId,
    bool clearCategoryId = false,
    PlanStatus? status,
    PlanPriority? priority,
    DateTime? targetDate,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    String? waitingFor,
    DateTime? followUpAt,
    PlanRecurrence? recurrence,
    List<String>? subtaskTitles,
  }) {
    return AiPlanDraft(
      tempId: tempId ?? this.tempId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      horizon: horizon ?? this.horizon,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      status: status ?? this.status,
      priority: priority ?? this.priority,
      targetDate: targetDate ?? this.targetDate,
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      waitingFor: waitingFor ?? this.waitingFor,
      followUpAt: followUpAt ?? this.followUpAt,
      recurrence: recurrence ?? this.recurrence,
      subtaskTitles: subtaskTitles ?? this.subtaskTitles,
    );
  }
}

/// Decoupled strategy contract for PMPP's dedicated AI planning module.
/// Swap or extend implementations (e.g., custom local/Python model) without
/// changing planning storage or UI.
abstract class AiPlannerEngine {
  Future<List<AiPlanDraft>> parse(AiParseRequest request);
}
