/// Planning time horizon in PMPP's 3-tier hierarchy.
enum PlanHorizon {
  daily,
  shortTerm,
  longTerm;

  static PlanHorizon fromName(String? value) {
    return PlanHorizon.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanHorizon.daily,
    );
  }
}

/// Five-state task lifecycle designed for real-world execution.
enum PlanStatus {
  todo,
  inProgress,
  waiting,
  done,
  cancelled;

  static PlanStatus fromName(String? value) {
    return PlanStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanStatus.todo,
    );
  }
}

/// Execution priority controlling ordering among active plans.
enum PlanPriority {
  high,
  medium,
  low;

  int get sortRank {
    switch (this) {
      case PlanPriority.high:
        return 0;
      case PlanPriority.medium:
        return 1;
      case PlanPriority.low:
        return 2;
    }
  }

  static PlanPriority fromName(String? value) {
    return PlanPriority.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanPriority.medium,
    );
  }
}

/// Automatic repetition cadence upon completion.
enum PlanRecurrence {
  none,
  daily,
  weekly,
  monthly;

  static PlanRecurrence fromName(String? value) {
    return PlanRecurrence.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanRecurrence.none,
    );
  }
}
