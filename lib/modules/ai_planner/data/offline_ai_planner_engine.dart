import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';

/// Instant (<5ms), 100% offline Persian & English rule-based AI planner engine.
/// Converts raw planning text into structured [AiPlanDraft] previews.
class OfflineAiPlannerEngine implements AiPlannerEngine {
  const OfflineAiPlannerEngine();

  @override
  Future<List<AiPlanDraft>> parse(AiParseRequest request) async {
    final trimmed = request.rawText.trim();
    if (trimmed.isEmpty) return const [];

    final clauses = _splitClauses(trimmed);
    final drafts = <AiPlanDraft>[];

    for (var i = 0; i < clauses.length; i++) {
      final clause = clauses[i].trim();
      if (clause.isEmpty) continue;
      drafts.add(
        _parseClause(
          clause,
          index: i,
          now: request.now,
          categories: request.categories,
        ),
      );
    }
    return drafts;
  }

  List<String> _splitClauses(String text) {
    final normalized = text
        .replaceAll('؛', '\n')
        .replaceAll(';', '\n')
        .replaceAll('،', '\n')
        .replaceAll('ضمناً', '\n')
        .replaceAll('ضمنا', '\n')
        .replaceAll('همچنین', '\n')
        .replaceAll('همینطور', '\n')
        .replaceAll(RegExp(r'\balso\b', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'\band then\b', caseSensitive: false), '\n')
        .replaceAll(', ', '\n');

    return normalized
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  AiPlanDraft _parseClause(
    String clause, {
    required int index,
    required DateTime now,
    required List<PlanCategory> categories,
  }) {
    final lower = clause.toLowerCase();
    final todayStart = AppDateFormatter.startOfLocalDay(now);

    var horizon = PlanHorizon.daily;
    var status = PlanStatus.todo;
    var priority = PlanPriority.medium;
    var recurrence = PlanRecurrence.none;
    DateTime targetDate = todayStart;
    String? waitingFor;
    DateTime? followUpAt;

    if (_containsAny(lower, ['فوری', 'مهم', 'ضروری', 'حتماً', 'حتما', 'urgent', 'asap', 'high priority'])) {
      priority = PlanPriority.high;
    } else if (_containsAny(lower, ['کم اهمیت', 'بعداً', 'بعدا', 'کم‌اولویت', 'low priority', 'whenever'])) {
      priority = PlanPriority.low;
    }

    // 1. Recurrence detection
    if (_containsAny(lower, ['هر روز', 'روزانه', 'every day', 'daily'])) {
      recurrence = PlanRecurrence.daily;
    } else if (_containsAny(lower, ['هر هفته', 'هفتگی', 'every week', 'weekly'])) {
      recurrence = PlanRecurrence.weekly;
      horizon = PlanHorizon.shortTerm;
    } else if (_containsAny(lower, ['هر ماه', 'ماهانه', 'every month', 'monthly'])) {
      recurrence = PlanRecurrence.monthly;
      horizon = PlanHorizon.shortTerm;
    }

    // 2. Horizon & relative date detection
    if (_containsAny(lower, [
      'بلندمدت',
      'بلند مدت',
      'امسال',
      'فصلی',
      'این ترم',
      'long term',
      'long-term',
      'this year',
      'quarter',
      'semester',
    ])) {
      horizon = PlanHorizon.longTerm;
      targetDate = todayStart.add(const Duration(days: 30));
    } else if (_containsAny(lower, [
      'تا آخر هفته',
      'این هفته',
      'هفته آینده',
      'هفته بعد',
      'کوتاه مدت',
      'کوتاه‌مدت',
      'ماه آینده',
      'this week',
      'next week',
      'short term',
      'short-term',
      'end of week',
    ])) {
      horizon = PlanHorizon.shortTerm;
      targetDate = todayStart.add(const Duration(days: 5));
    } else if (_containsAny(lower, ['پس‌فردا', 'پس فردا', 'day after tomorrow'])) {
      horizon = PlanHorizon.daily;
      targetDate = todayStart.add(const Duration(days: 2));
    } else if (_containsAny(lower, ['فردا', 'tomorrow'])) {
      horizon = PlanHorizon.daily;
      targetDate = todayStart.add(const Duration(days: 1));
    }

    // 3. Status detection (Waiting / InProgress / Todo)
    if (_containsAny(lower, [
      'منتظر',
      'جواب',
      'پاسخ',
      'پیگیری',
      'waiting',
      'follow up',
      'follow-up',
      'reply from',
    ])) {
      status = PlanStatus.waiting;
      waitingFor = _extractWaitingFor(clause);
      followUpAt = targetDate.add(const Duration(days: 2));
    } else if (_containsAny(lower, [
      'در حال',
      'پروژه',
      'حجیم',
      'فصل',
      'in progress',
      'working on',
    ])) {
      status = PlanStatus.inProgress;
    }

    // 4. Reminder / Time detection (Persian & English)
    final reminderAt = _extractReminderAt(
      clause,
      targetDate: targetDate,
      now: now,
    );

    // 5. Inline subtask extraction (e.g., "title (step1 + step2)" or "steps: a - b")
    final extracted = _extractSubtasks(clause);
    final cleanTitle = _cleanTitle(extracted.mainClause);

    // 6. Category inference (matches custom category names first, then domain cues)
    final categoryId = _inferCategoryId(lower, categories);

    return AiPlanDraft(
      tempId: 'ai_draft_${now.microsecondsSinceEpoch}_$index',
      title: cleanTitle.isEmpty ? clause : cleanTitle,
      horizon: horizon,
      categoryId: categoryId,
      status: status,
      priority: priority,
      targetDate: targetDate,
      reminderAt: reminderAt,
      waitingFor: waitingFor,
      followUpAt: followUpAt,
      recurrence: recurrence,
      subtaskTitles: extracted.subtasks,
    );
  }

  String? _inferCategoryId(String lowerClause, List<PlanCategory> categories) {
    if (categories.isEmpty) return null;

    // First check exact word/name match against user's dynamic categories
    for (final cat in categories) {
      final faTokens = cat.nameFa
          .toLowerCase()
          .split(RegExp(r'[\s/]+'))
          .where((t) => t.length >= 2);
      final enTokens = cat.nameEn
          .toLowerCase()
          .split(RegExp(r'[\s/]+'))
          .where((t) => t.length >= 2);
      if (faTokens.any(lowerClause.contains) || enTokens.any(lowerClause.contains)) {
        return cat.id;
      }
    }

    // Domain keyword mapping to default category IDs when present
    final keywordToCatId = <String, List<String>>{
      'cat_study': [
        'درس',
        'دانشگاه',
        'فصل',
        'مطالعه',
        'امتحان',
        'بازیابی اطلاعات',
        'کتاب',
        'study',
        'exam',
        'course',
        'chapter',
        'university',
      ],
      'cat_project': [
        'پروژه',
        'کد',
        'برنامه',
        'گیت',
        'باگ',
        'سایت',
        'اپ',
        'project',
        'code',
        'dev',
        'build',
        'research',
        'تحقیق',
      ],
      'cat_event': [
        'رویداد',
        'مسابقه',
        'هماهنگی',
        'جلسه',
        'استاد',
        'مسئول',
        'event',
        'meeting',
        'contest',
        'advisor',
      ],
      'cat_personal': [
        'شخصی',
        'خرید',
        'ورزش',
        'خانه',
        'personal',
        'gym',
        'errand',
      ],
    };

    for (final entry in keywordToCatId.entries) {
      final exists = categories.any((c) => c.id == entry.key);
      if (exists && _containsAny(lowerClause, entry.value)) {
        return entry.key;
      }
    }
    return categories.first.id;
  }

  ({String mainClause, List<String> subtasks}) _extractSubtasks(String clause) {
    final stepMatch = RegExp(
      r'(?:مراحل|زیرکارها|steps)\s*:\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(clause);
    if (stepMatch == null) {
      return (mainClause: clause, subtasks: const []);
    }
    final mainPart = clause.substring(0, stepMatch.start).trim();
    final rawSteps = stepMatch.group(1) ?? '';
    final steps = rawSteps
        .split(RegExp(r'[+/|]+|\s-\s'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return (mainClause: mainPart.isEmpty ? clause : mainPart, subtasks: steps);
  }

  String _extractWaitingFor(String clause) {
    final faMatch =
        RegExp(r'منتظر\s+(?:جواب|پاسخ)?\s*([^\n،]+)').firstMatch(clause);
    if (faMatch != null && faMatch.group(1) != null) {
      return faMatch.group(1)!.trim();
    }
    final enMatch = RegExp(
      r'waiting\s+(?:on|for)\s+([^\n,]+)',
      caseSensitive: false,
    ).firstMatch(clause);
    if (enMatch != null && enMatch.group(1) != null) {
      return enMatch.group(1)!.trim();
    }
    return clause.trim();
  }

  String _cleanTitle(String clause) {
    var result = clause.trim();
    final prefixes = [
      RegExp(r'^(باید|میخوام|می‌خوام|قراره)\s+'),
      RegExp(r'^(امروز|فردا|پس‌فردا|پس فردا)\s+(صبح|ظهر|عصر|شب)?\s*'),
      RegExp(r'^(today|tomorrow|next week)\s+', caseSensitive: false),
    ];
    for (final pattern in prefixes) {
      result = result.replaceFirst(pattern, '');
    }
    return result.trim();
  }

  DateTime? _extractReminderAt(
    String clause, {
    required DateTime targetDate,
    required DateTime now,
  }) {
    final ascii = _toAsciiDigits(clause).toLowerCase();
    final hasReminderCue = _containsAny(ascii, [
      'یادآور',
      'یاداوری',
      'یادآوری',
      'نوتیف',
      'هشدار',
      'خبرم کن',
      'remind',
      'notify',
      'alarm',
    ]);

    // Match Persian "ساعت 18:30", "ساعت 5 عصر", "ساعت 21 و نیم", or English "at 5:30 pm"
    final faTimeMatch = RegExp(
      r'ساعت\s*(\d{1,2})(?::(\d{2}))?(?:\s*و\s*نیم)?(?:\s*(صبح|ظهر|عصر|بعدازظهر|شب))?',
    ).firstMatch(ascii);
    final enTimeMatch = RegExp(
      r'\bat\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\b',
    ).firstMatch(ascii);

    int? hour;
    int minute = 0;

    if (faTimeMatch != null) {
      hour = int.tryParse(faTimeMatch.group(1) ?? '');
      if (faTimeMatch.group(2) != null) {
        minute = int.tryParse(faTimeMatch.group(2)!) ?? 0;
      } else if (faTimeMatch.group(0)!.contains('نیم')) {
        minute = 30;
      }
      final period = faTimeMatch.group(3);
      if (hour != null) {
        if ((period == 'عصر' || period == 'بعدازظهر' || period == 'شب') &&
            hour >= 1 &&
            hour <= 11) {
          hour += 12;
        } else if (period == 'ظهر' && hour >= 1 && hour <= 11) {
          hour += 12;
        }
      }
    } else if (enTimeMatch != null) {
      hour = int.tryParse(enTimeMatch.group(1) ?? '');
      if (enTimeMatch.group(2) != null) {
        minute = int.tryParse(enTimeMatch.group(2)!) ?? 0;
      }
      final mer = enTimeMatch.group(3);
      if (hour != null) {
        if (mer == 'pm' && hour >= 1 && hour <= 11) {
          hour += 12;
        } else if (mer == 'am' && hour == 12) {
          hour = 0;
        }
      }
    }

    if (hour != null && hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
      return DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        hour,
        minute,
      );
    }

    if (hasReminderCue) {
      final defaultSlot = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        9,
        0,
      );
      if (AppDateFormatter.isSameLocalDay(targetDate, now) &&
          !defaultSlot.isAfter(now)) {
        final soon = now.add(const Duration(hours: 1));
        return DateTime(soon.year, soon.month, soon.day, soon.hour, soon.minute);
      }
      return defaultSlot;
    }

    return null;
  }

  String _toAsciiDigits(String input) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return out;
  }

  bool _containsAny(String haystack, List<String> needles) {
    return needles.any(haystack.contains);
  }
}
