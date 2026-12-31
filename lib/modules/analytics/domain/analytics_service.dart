import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/modules/analytics/domain/completion_record.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:shamsi_date/shamsi_date.dart';

/// Single month bar in the yearly performance chart.
class MonthlyBucket {
  const MonthlyBucket({
    required this.monthNumber,
    required this.label,
    required this.completedCount,
  });

  final int monthNumber;
  final String label;
  final int completedCount;
}

/// Aggregated monthly and yearly completion report localized to Jalali (`fa`)
/// or Gregorian (`en`) calendar years.
class PerformanceReport {
  const PerformanceReport({
    required this.yearLabel,
    required this.currentMonthCount,
    required this.currentYearCount,
    required this.activePlannedCount,
    required this.yearlyCompletionRate,
    required this.monthlyBuckets,
  });

  final String yearLabel;
  final int currentMonthCount;
  final int currentYearCount;
  final int activePlannedCount;
  final int yearlyCompletionRate;
  final List<MonthlyBucket> monthlyBuckets;
}

/// Pure analytics computation combining persistent [CompletionRecord] logs
/// with live [PlanItem] records for monthly & yearly reporting.
class AnalyticsService {
  const AnalyticsService._();

  static const List<String> _enMonthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _faMonthsShort = [
    'فرو',
    'ارد',
    'خرد',
    'تیر',
    'مرد',
    'شهر',
    'مهر',
    'آبا',
    'آذر',
    'دی',
    'بهم',
    'اسف',
  ];

  static PerformanceReport buildReport({
    required List<CompletionRecord> logs,
    required List<PlanItem> plans,
    required DateTime now,
    required String lang,
  }) {
    final localNow = now.toLocal();
    final isFa = lang == 'fa';
    final currentYear = isFa ? Jalali.fromDateTime(localNow).year : localNow.year;
    final currentMonth =
        isFa ? Jalali.fromDateTime(localNow).month : localNow.month;

    // Deduplicate completions by planId + calendar day so toggling doesn't double-count
    final completionDates = <String, DateTime>{};
    for (final log in logs) {
      final dt = log.completedAt.toLocal();
      completionDates['${log.planId}_${dt.year}_${dt.month}_${dt.day}'] = dt;
    }
    for (final plan in plans) {
      if (plan.status == PlanStatus.done && plan.completedAt != null) {
        final dt = plan.completedAt!.toLocal();
        completionDates['${plan.id}_${dt.year}_${dt.month}_${dt.day}'] = dt;
      }
    }

    final countsByMonth = List<int>.filled(12, 0);
    var yearTotal = 0;
    var monthTotal = 0;

    for (final dt in completionDates.values) {
      final y = isFa ? Jalali.fromDateTime(dt).year : dt.year;
      final m = isFa ? Jalali.fromDateTime(dt).month : dt.month;
      if (y == currentYear) {
        yearTotal++;
        countsByMonth[(m - 1).clamp(0, 11)]++;
        if (m == currentMonth) {
          monthTotal++;
        }
      }
    }

    final activeCount = plans.where((p) => !p.isTerminal).length;
    final denominator = yearTotal + activeCount;
    final rate = denominator == 0 ? 0 : ((yearTotal / denominator) * 100).round();

    final buckets = List<MonthlyBucket>.generate(12, (i) {
      final monthNum = i + 1;
      final label = isFa ? _faMonthsShort[i] : _enMonthsShort[i];
      return MonthlyBucket(
        monthNumber: monthNum,
        label: label,
        completedCount: countsByMonth[i],
      );
    });

    return PerformanceReport(
      yearLabel: AppDateFormatter.localizeDigits('$currentYear', lang),
      currentMonthCount: monthTotal,
      currentYearCount: yearTotal,
      activePlannedCount: activeCount,
      yearlyCompletionRate: rate,
      monthlyBuckets: buckets,
    );
  }
}
