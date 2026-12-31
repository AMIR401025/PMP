import 'plan_enums.dart';
import 'sub_task.dart';

/// Core domain entity representing a daily, short-term, or long-term plan
/// categorized by subject, priority, and tracked across a 5-state lifecycle.
class PlanItem {
  const PlanItem({
    required this.id,
    required this.title,
    this.notes = '',
    this.horizon = PlanHorizon.daily,
    this.categoryId,
    this.status = PlanStatus.todo,
    this.priority = PlanPriority.medium,
    this.progress = 0,
    this.parentId,
    this.subtasks = const [],
    this.waitingFor,
    this.followUpAt,
    this.targetDate,
    this.reminderAt,
    this.recurrence = PlanRecurrence.none,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String notes;
  final PlanHorizon horizon;
  final String? categoryId;
  final PlanStatus status;
  final PlanPriority priority;
  final int progress;
  final String? parentId;
  final List<SubTask> subtasks;
  final String? waitingFor;
  final DateTime? followUpAt;
  final DateTime? targetDate;
  final DateTime? reminderAt;
  final PlanRecurrence recurrence;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  bool get isCompleted => status == PlanStatus.done;
  bool get isCancelled => status == PlanStatus.cancelled;
  bool get isTerminal => isCompleted || isCancelled;
  bool get isWaiting => status == PlanStatus.waiting;

  int get effectiveProgress {
    if (status == PlanStatus.done) return 100;
    if (subtasks.isNotEmpty) {
      final doneCount = subtasks.where((s) => s.isDone).length;
      return ((doneCount / subtasks.length) * 100).round();
    }
    return progress.clamp(0, 100);
  }

  bool isFollowUpDue(DateTime now) {
    if (status != PlanStatus.waiting || followUpAt == null) return false;
    return !followUpAt!.isAfter(now);
  }

  PlanItem copyWith({
    String? id,
    String? title,
    String? notes,
    PlanHorizon? horizon,
    String? categoryId,
    bool clearCategoryId = false,
    PlanStatus? status,
    PlanPriority? priority,
    int? progress,
    String? parentId,
    bool clearParentId = false,
    List<SubTask>? subtasks,
    String? waitingFor,
    bool clearWaitingFor = false,
    DateTime? followUpAt,
    bool clearFollowUpAt = false,
    DateTime? targetDate,
    bool clearTargetDate = false,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    PlanRecurrence? recurrence,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return PlanItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      horizon: horizon ?? this.horizon,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      status: status ?? this.status,
      priority: priority ?? this.priority,
      progress: progress ?? this.progress,
      parentId: clearParentId ? null : (parentId ?? this.parentId),
      subtasks: subtasks ?? this.subtasks,
      waitingFor: clearWaitingFor ? null : (waitingFor ?? this.waitingFor),
      followUpAt: clearFollowUpAt ? null : (followUpAt ?? this.followUpAt),
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      recurrence: recurrence ?? this.recurrence,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'horizon': horizon.name,
        'categoryId': categoryId,
        'status': status.name,
        'priority': priority.name,
        'progress': progress,
        'parentId': parentId,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'waitingFor': waitingFor,
        'followUpAt': followUpAt?.toIso8601String(),
        'targetDate': targetDate?.toIso8601String(),
        'reminderAt': reminderAt?.toIso8601String(),
        'recurrence': recurrence.name,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory PlanItem.fromJson(Map<String, dynamic> json) {
    final rawSubtasks = json['subtasks'] as List<dynamic>? ?? const [];
    return PlanItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      horizon: PlanHorizon.fromName(json['horizon'] as String?),
      categoryId: json['categoryId'] as String?,
      status: PlanStatus.fromName(json['status'] as String?),
      priority: PlanPriority.fromName(json['priority'] as String?),
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      parentId: json['parentId'] as String?,
      subtasks: rawSubtasks
          .whereType<Map<String, dynamic>>()
          .map(SubTask.fromJson)
          .toList(),
      waitingFor: json['waitingFor'] as String?,
      followUpAt: _parseDate(json['followUpAt']),
      targetDate: _parseDate(json['targetDate']),
      reminderAt: _parseDate(json['reminderAt']),
      recurrence: PlanRecurrence.fromName(json['recurrence'] as String?),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
      completedAt: _parseDate(json['completedAt']),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
