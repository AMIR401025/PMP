import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/analytics/data/analytics_repository.dart';
import 'package:pmpp/modules/analytics/domain/analytics_service.dart';
import 'package:pmpp/modules/analytics/domain/completion_record.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/entities/sub_task.dart';
import 'package:pmpp/modules/planning/domain/repositories/plan_repository.dart';
import 'package:pmpp/modules/planning/domain/services/plan_lifecycle_service.dart';
import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';
import 'package:pmpp/modules/reminder/domain/reminder_detector.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:pmpp/modules/settings/domain/app_settings.dart';
import 'package:uuid/uuid.dart';

/// Controls locale (`fa`/`en`), balanced Light/Dark theme, and onboarding state.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repository);

  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();
  bool _isInitialized = false;

  AppSettings get settings => _settings;
  Locale get locale => Locale(_settings.localeCode);
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    _settings = await _repository.load();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setLocaleCode(String code) async {
    _settings = _settings.copyWith(localeCode: code);
    notifyListeners();
    await _repository.save(_settings);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _repository.save(_settings);
  }

  Future<void> completeOnboarding() async {
    if (_settings.hasSeenOnboarding) return;
    _settings = _settings.copyWith(hasSeenOnboarding: true);
    notifyListeners();
    await _repository.save(_settings);
  }

  Future<void> replayOnboarding() async {
    _settings = _settings.copyWith(hasSeenOnboarding: false);
    notifyListeners();
    await _repository.save(_settings);
  }

  Future<void> reloadFromStorage() async {
    _settings = await _repository.load();
    notifyListeners();
  }
}

/// Controls optional Hashed-PIN app lock state without storing plaintext PINs.
class SecurityController extends ChangeNotifier {
  SecurityController(this._repository);

  final SecurityRepository _repository;
  bool _isPinEnabled = false;
  bool _isUnlocked = true;
  bool _isInitialized = false;

  bool get isPinEnabled => _isPinEnabled;
  bool get isUnlocked => _isUnlocked;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    final config = await _repository.loadConfig();
    _isPinEnabled = config.isEnabled;
    _isUnlocked = !config.isEnabled;
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> unlock(String candidatePin) async {
    final ok = await _repository.verifyPin(candidatePin);
    if (ok) {
      _isUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  void lock() {
    if (_isPinEnabled) {
      _isUnlocked = false;
      notifyListeners();
    }
  }

  Future<void> enablePin(String newPin) async {
    await _repository.enablePin(newPin);
    _isPinEnabled = true;
    _isUnlocked = true;
    notifyListeners();
  }

  Future<bool> disablePin(String currentPin) async {
    final ok = await _repository.disablePin(currentPin);
    if (ok) {
      _isPinEnabled = false;
      _isUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) {
    return _repository.changePin(currentPin: currentPin, newPin: newPin);
  }
}

/// Coordinates plans, categories, real-calendar day browsing, priority sorting,
/// rollover, reminders, monthly/yearly analytics, and backups.
class PlanningController extends ChangeNotifier {
  PlanningController({
    required this._planRepository,
    required this._categoryRepository,
    this._analyticsRepository,
    this._backupService,
    NotificationScheduler? notificationScheduler,
    DateTime Function()? clock,
  })  : _notificationScheduler =
            notificationScheduler ?? const NoOpNotificationScheduler(),
        _clock = clock ?? DateTime.now {
    _selectedDay = AppDateFormatter.startOfLocalDay(_clock());
  }

  final PlanRepository _planRepository;
  final CategoryRepository _categoryRepository;
  final AnalyticsRepository? _analyticsRepository;
  final BackupService? _backupService;
  final NotificationScheduler _notificationScheduler;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();

  StreamSubscription<List<PlanItem>>? _planSub;
  StreamSubscription<List<PlanCategory>>? _catSub;
  StreamSubscription<List<CompletionRecord>>? _logSub;

  List<PlanItem> _plans = const [];
  List<PlanCategory> _categories = const [];
  List<CompletionRecord> _completionLogs = const [];
  late DateTime _selectedDay;
  String _notificationLocale = 'fa';
  String _lastDueAlertSignature = '';
  bool _isLoading = true;
  bool _isRollingOver = false;

  List<PlanItem> get plans => _plans;
  List<PlanCategory> get categories => _categories;
  List<CompletionRecord> get completionLogs => _completionLogs;
  DateTime get selectedDay => _selectedDay;
  bool get isLoading => _isLoading;
  DateTime get now => _clock();
  bool get supportsLocalNotifications => _notificationScheduler.isSupported;

  bool get isViewingToday =>
      AppDateFormatter.isSameLocalDay(_selectedDay, now);

  Future<void> init() async {
    _categories = await _categoryRepository.getAll();
    _plans = await _planRepository.getAllPlans();
    await syncAutoRollover(notify: false);
    if (_analyticsRepository != null) {
      _completionLogs = await _analyticsRepository.getAll();
    }
    _isLoading = false;
    notifyListeners();
    unawaited(_syncNotifications());

    _catSub = _categoryRepository.watchAll().listen((items) {
      _categories = items;
      notifyListeners();
    });
    _planSub = _planRepository.watchPlans().listen((items) {
      _plans = items;
      _isLoading = false;
      notifyListeners();
      unawaited(syncAutoRollover());
      unawaited(_syncNotifications());
    });
    if (_analyticsRepository != null) {
      _logSub = _analyticsRepository.watchAll().listen((logs) {
        _completionLogs = logs;
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    _planSub?.cancel();
    _catSub?.cancel();
    _logSub?.cancel();
    super.dispose();
  }

  void setSelectedDay(DateTime day) {
    _selectedDay = AppDateFormatter.startOfLocalDay(day);
    notifyListeners();
  }

  void shiftSelectedDay(int deltaDays) {
    _selectedDay = AppDateFormatter.startOfLocalDay(
      _selectedDay.add(Duration(days: deltaDays)),
    );
    notifyListeners();
  }

  void syncNotificationLocale(String lang) {
    if (_notificationLocale == lang) return;
    _notificationLocale = lang;
    unawaited(_syncNotifications());
  }

  Future<bool> requestNotificationPermissions() =>
      _notificationScheduler.requestPermissions();

  Future<bool> areNotificationsEnabled() =>
      _notificationScheduler.areNotificationsEnabled();

  Future<void> sendTestNotification(String lang) =>
      _notificationScheduler.showInstantTestNotification(lang: lang);

  Future<void> _syncNotifications() => _syncNotificationsWith(_plans);

  Future<void> _syncNotificationsWith(List<PlanItem> sourcePlans) async {
    await _notificationScheduler.syncPlanNotifications(
      sourcePlans,
      lang: _notificationLocale,
      now: now,
    );
  }

  /// Checks whether any new reminder or follow-up has just reached its due time
  /// while the app is open (used by the foreground 20-second ticker).
  void checkDueAlerts() {
    final sig = dueAlerts
        .map((a) => '${a.item.id}:${a.scheduledAt.millisecondsSinceEpoch}')
        .join('|');
    if (sig != _lastDueAlertSignature) {
      _lastDueAlertSignature = sig;
      notifyListeners();
      unawaited(_syncNotifications());
    }
  }

  Future<void> dismissReminderAlert(ReminderAlert alert) async {
    final ts = now;
    final updated = alert.kind == ReminderAlertKind.reminderDue
        ? alert.item.copyWith(clearReminderAt: true, updatedAt: ts)
        : alert.item.copyWith(clearFollowUpAt: true, updatedAt: ts);
    _plans = _plans.map((p) => p.id == updated.id ? updated : p).toList();
    notifyListeners();
    await _planRepository.upsertPlan(updated);
    await _syncNotifications();
  }

  Future<void> dismissAllAlerts() async {
    final alerts = dueAlerts;
    if (alerts.isEmpty) return;
    final ts = now;
    final updatesById = <String, PlanItem>{};
    for (final a in alerts) {
      final base = updatesById[a.item.id] ?? a.item;
      updatesById[a.item.id] = a.kind == ReminderAlertKind.reminderDue
          ? base.copyWith(clearReminderAt: true, updatedAt: ts)
          : base.copyWith(clearFollowUpAt: true, updatedAt: ts);
    }
    _plans = _plans.map((p) => updatesById[p.id] ?? p).toList();
    notifyListeners();
    await _planRepository.saveMany(updatesById.values.toList());
    await _syncNotifications();
  }

  void resetToToday() {
    _selectedDay = AppDateFormatter.startOfLocalDay(now);
    notifyListeners();
    unawaited(syncAutoRollover());
  }

  /// Automatically moves any unfinished past plans (any status other than
  /// `done` or `cancelled`) forward to today's local date.
  Future<void> syncAutoRollover({bool notify = true}) async {
    if (_isRollingOver) return;
    final candidates = PlanLifecycleService.findRolloverCandidates(_plans, now);
    if (candidates.isEmpty) return;

    _isRollingOver = true;
    try {
      final ts = now;
      final rolled = candidates
          .map((c) => PlanLifecycleService.rolloverToDate(c, ts, ts))
          .toList();
      final byId = {for (final r in rolled) r.id: r};
      _plans = _plans.map((p) => byId[p.id] ?? p).toList();
      if (notify) notifyListeners();
      await _planRepository.saveMany(rolled);
    } finally {
      _isRollingOver = false;
    }
  }

  /// Plans scheduled for [selectedDay] (Daily + due Short-Term/Long-Term goals),
  /// sorted by priority with completed/cancelled items at the bottom.
  List<PlanItem> get todayPlans =>
      PlanLifecycleService.plansForDay(_plans, _selectedDay);

  List<PlanItem> get rolloverCandidates =>
      PlanLifecycleService.findRolloverCandidates(_plans, now);

  List<PlanItem> get waitingPlans => PlanLifecycleService.sortPlans(
        _plans.where((p) => p.status == PlanStatus.waiting).toList(),
      );

  List<ReminderAlert> get dueAlerts =>
      ReminderDetector.collectDueAlerts(_plans, now);

  DashboardSummary get dashboardSummary =>
      PlanLifecycleService.computeDashboardSummary(_plans);

  PerformanceReport buildPerformanceReport(String lang) =>
      AnalyticsService.buildReport(
        logs: _completionLogs,
        plans: _plans,
        now: now,
        lang: lang,
      );

  List<PlanItem> plansByHorizon(PlanHorizon horizon) =>
      PlanLifecycleService.sortPlans(
        _plans.where((p) => p.horizon == horizon).toList(),
      );

  List<PlanItem> childrenOf(String parentId) => PlanLifecycleService.sortPlans(
        _plans.where((p) => p.parentId == parentId).toList(),
      );

  PlanItem? findPlanById(String? id) {
    if (id == null) return null;
    for (final p in _plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  PlanCategory? findCategoryById(String? id) {
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  int rolledUpProgress(PlanItem parent) =>
      PlanLifecycleService.computeParentRollupProgress(parent, _plans);

  Future<void> saveCategory({
    String? id,
    required String nameFa,
    required String nameEn,
    required int colorHex,
    String iconKey = 'folder',
  }) async {
    final category = PlanCategory(
      id: id ?? 'cat_${_uuid.v4().substring(0, 8)}',
      nameFa: nameFa.trim(),
      nameEn: nameEn.trim(),
      colorHex: colorHex,
      iconKey: iconKey,
      isDefault: false,
      sortOrder: _categories.length,
    );
    await _categoryRepository.upsert(category);
  }

  Future<void> deleteCategory(String id) async {
    await _categoryRepository.delete(id);
  }

  Future<void> createPlan({
    required String title,
    String notes = '',
    PlanHorizon horizon = PlanHorizon.daily,
    String? categoryId,
    PlanStatus status = PlanStatus.todo,
    PlanPriority priority = PlanPriority.medium,
    int progress = 0,
    String? parentId,
    List<SubTask> subtasks = const [],
    String? waitingFor,
    DateTime? followUpAt,
    DateTime? targetDate,
    DateTime? reminderAt,
    PlanRecurrence recurrence = PlanRecurrence.none,
  }) async {
    final ts = now;
    final item = PlanItem(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes.trim(),
      horizon: horizon,
      categoryId:
          categoryId ?? (_categories.isNotEmpty ? _categories.first.id : null),
      status: status,
      priority: priority,
      progress: status == PlanStatus.done ? 100 : progress,
      parentId: parentId,
      subtasks: subtasks,
      waitingFor: waitingFor?.trim().isEmpty ?? true ? null : waitingFor!.trim(),
      followUpAt: followUpAt,
      targetDate: targetDate ?? _selectedDay,
      reminderAt: reminderAt,
      recurrence: recurrence,
      sortOrder: _plans.length,
      createdAt: ts,
      updatedAt: ts,
      completedAt: status == PlanStatus.done ? ts : null,
    );
    await _planRepository.upsertPlan(item);
    if (status == PlanStatus.done && _analyticsRepository != null) {
      await _analyticsRepository.recordCompletion(item, ts);
    }
    if (item.reminderAt != null || item.followUpAt != null) {
      await _notificationScheduler.requestPermissions(includeExactAlarm: false);
    }
    final nextPlans = [..._plans.where((p) => p.id != item.id), item];
    await _syncNotificationsWith(nextPlans);
  }

  Future<void> updatePlan(PlanItem item) async {
    final updated = item.copyWith(updatedAt: now);
    await _planRepository.upsertPlan(updated);
    if (updated.reminderAt != null || updated.followUpAt != null) {
      await _notificationScheduler.requestPermissions(includeExactAlarm: false);
    }
    final nextPlans = _plans.map((p) => p.id == updated.id ? updated : p).toList();
    await _syncNotificationsWith(nextPlans);
  }

  Future<void> updateProgressQuick(PlanItem item, int nextProgress) async {
    final clamped = nextProgress.clamp(0, 100);
    final ts = now;
    if (clamped == 100) {
      await changeStatus(item, PlanStatus.done);
      return;
    }
    final nextStatus =
        clamped > 0 && item.status == PlanStatus.todo
            ? PlanStatus.inProgress
            : (clamped < 100 && item.status == PlanStatus.done
                ? PlanStatus.inProgress
                : item.status);
    await _planRepository.upsertPlan(
      item.copyWith(
        progress: clamped,
        status: nextStatus,
        clearCompletedAt: nextStatus != PlanStatus.done,
        updatedAt: ts,
      ),
    );
  }

  Future<void> addSubTaskQuick(PlanItem item, String title) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final ts = now;
    final updatedSubs = [
      ...item.subtasks,
      SubTask(id: _uuid.v4(), title: clean),
    ];
    final doneCount = updatedSubs.where((s) => s.isDone).length;
    final pct = ((doneCount / updatedSubs.length) * 100).round();
    await _planRepository.upsertPlan(
      item.copyWith(
        subtasks: updatedSubs,
        progress: pct,
        status: item.status == PlanStatus.done
            ? PlanStatus.inProgress
            : item.status,
        clearCompletedAt: item.status == PlanStatus.done,
        updatedAt: ts,
      ),
    );
  }

  Future<void> deferToTomorrow(PlanItem item) {
    final tomorrow = AppDateFormatter.startOfLocalDay(now)
        .add(const Duration(days: 1));
    return _planRepository.upsertPlan(
      item.copyWith(targetDate: tomorrow, updatedAt: now),
    );
  }

  Future<void> changeStatus(
    PlanItem item,
    PlanStatus newStatus, {
    String? waitingFor,
    DateTime? followUpAt,
  }) async {
    final ts = now;
    final transitioned = PlanLifecycleService.applyStatusChange(
      item,
      newStatus,
      ts,
      waitingFor: waitingFor,
      followUpAt: followUpAt,
    );
    final toSave = <PlanItem>[transitioned];
    if (newStatus == PlanStatus.done && item.status != PlanStatus.done) {
      final next = PlanLifecycleService.buildNextRecurrence(
        completedItem: transitioned,
        newId: _uuid.v4(),
        now: ts,
      );
      if (next != null) toSave.add(next);
      if (_analyticsRepository != null) {
        await _analyticsRepository.recordCompletion(transitioned, ts);
      }
    } else if (newStatus != PlanStatus.done &&
        item.status == PlanStatus.done &&
        item.completedAt != null &&
        _analyticsRepository != null) {
      await _analyticsRepository.removeForPlanOnDay(
        item.id,
        item.completedAt!,
      );
    }
    await _planRepository.saveMany(toSave);
  }

  Future<void> toggleDoneQuick(PlanItem item) {
    final next =
        item.status == PlanStatus.done ? PlanStatus.todo : PlanStatus.done;
    return changeStatus(item, next);
  }

  Future<void> toggleSubTask(PlanItem item, String subTaskId) async {
    final ts = now;
    final updated = PlanLifecycleService.toggleSubTask(item, subTaskId, ts);
    final toSave = <PlanItem>[updated];
    if (updated.status == PlanStatus.done && item.status != PlanStatus.done) {
      final next = PlanLifecycleService.buildNextRecurrence(
        completedItem: updated,
        newId: _uuid.v4(),
        now: ts,
      );
      if (next != null) toSave.add(next);
      if (_analyticsRepository != null) {
        await _analyticsRepository.recordCompletion(updated, ts);
      }
    }
    await _planRepository.saveMany(toSave);
  }

  Future<void> rolloverItemToToday(PlanItem item) {
    return _planRepository.upsertPlan(
      PlanLifecycleService.rolloverToDate(item, now, now),
    );
  }

  Future<void> rolloverAllToToday() async {
    final candidates = rolloverCandidates;
    if (candidates.isEmpty) return;
    final ts = now;
    await _planRepository.saveMany(
      candidates
          .map((c) => PlanLifecycleService.rolloverToDate(c, ts, ts))
          .toList(),
    );
  }

  Future<void> confirmAiDrafts(List<AiPlanDraft> drafts) async {
    if (drafts.isEmpty) return;
    final ts = now;
    final items = <PlanItem>[];
    for (var i = 0; i < drafts.length; i++) {
      final d = drafts[i];
      if (d.title.trim().isEmpty) continue;
      final subs = d.subtaskTitles
          .where((s) => s.trim().isNotEmpty)
          .map((s) => SubTask(id: _uuid.v4(), title: s.trim()))
          .toList();
      items.add(
        PlanItem(
          id: _uuid.v4(),
          title: d.title.trim(),
          notes: d.notes.trim(),
          horizon: d.horizon,
          categoryId: d.categoryId,
          status: d.status,
          priority: d.priority,
          subtasks: subs,
          waitingFor: d.waitingFor,
          followUpAt: d.followUpAt,
          targetDate: d.targetDate ?? _selectedDay,
          reminderAt: d.reminderAt,
          recurrence: d.recurrence,
          sortOrder: _plans.length + i,
          createdAt: ts,
          updatedAt: ts,
        ),
      );
    }
    if (items.isNotEmpty) {
      await _planRepository.saveMany(items);
      if (items.any((p) => p.reminderAt != null || p.followUpAt != null)) {
        await _notificationScheduler.requestPermissions(
          includeExactAlarm: false,
        );
      }
      final newIds = items.map((e) => e.id).toSet();
      await _syncNotificationsWith([
        ..._plans.where((p) => !newIds.contains(p.id)),
        ...items,
      ]);
    }
  }

  Future<void> deletePlan(String id) => _planRepository.deletePlan(id);

  Future<String?> exportBackupJson() async {
    if (_backupService == null) return null;
    return _backupService.exportToJson(exportedAt: now);
  }

  Future<BackupRestoreSummary?> importBackupJson(String rawJson) async {
    if (_backupService == null) return null;
    final summary = await _backupService.importFromJson(rawJson);
    _categories = await _categoryRepository.getAll(seedIfEmpty: false);
    _plans = await _planRepository.getAllPlans();
    await syncAutoRollover(notify: false);
    if (_analyticsRepository != null) {
      _completionLogs = await _analyticsRepository.getAll();
    }
    notifyListeners();
    return summary;
  }
}

/// Manages AI draft preview state before user confirmation.
class AiDraftController extends ChangeNotifier {
  AiDraftController(this._engine);

  final AiPlannerEngine _engine;
  List<AiPlanDraft> _drafts = const [];
  bool _isAnalyzing = false;

  List<AiPlanDraft> get drafts => _drafts;
  bool get isAnalyzing => _isAnalyzing;

  Future<void> analyze({
    required String rawText,
    required List<PlanCategory> categories,
    required String localeCode,
  }) async {
    if (rawText.trim().isEmpty) return;
    _isAnalyzing = true;
    notifyListeners();
    try {
      _drafts = await _engine.parse(
        AiParseRequest(
          rawText: rawText,
          categories: categories,
          now: DateTime.now(),
          localeCode: localeCode,
        ),
      );
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void updateDraft(String tempId, AiPlanDraft updated) {
    _drafts = _drafts.map((d) => d.tempId == tempId ? updated : d).toList();
    notifyListeners();
  }

  void removeDraft(String tempId) {
    _drafts = _drafts.where((d) => d.tempId != tempId).toList();
    notifyListeners();
  }

  void clear() {
    _drafts = const [];
    notifyListeners();
  }
}
