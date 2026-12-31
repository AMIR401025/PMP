import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/screens/today_screen.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/entities/sub_task.dart';
import 'package:pmpp/modules/planning/domain/repositories/plan_repository.dart';
import 'package:provider/provider.dart';

class _MemPlanRepo implements PlanRepository {
  _MemPlanRepo(this._items);
  final List<PlanItem> _items;
  final _ctrl = StreamController<List<PlanItem>>.broadcast();

  @override
  Future<void> deletePlan(String id) async {
    _items.removeWhere((e) => e.id == id);
    _ctrl.add(List.unmodifiable(_items));
  }

  @override
  Future<List<PlanItem>> getAllPlans() async => List.unmodifiable(_items);

  @override
  Future<void> saveMany(List<PlanItem> items) async {
    for (final item in items) {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx == -1) {
        _items.add(item);
      } else {
        _items[idx] = item;
      }
    }
    _ctrl.add(List.unmodifiable(_items));
  }

  @override
  Future<void> upsertPlan(PlanItem item) => saveMany([item]);

  @override
  Stream<List<PlanItem>> watchPlans() => _ctrl.stream;

  Future<void> dispose() => _ctrl.close();
}

class _MemCatRepo implements CategoryRepository {
  final _ctrl = StreamController<List<PlanCategory>>.broadcast();

  @override
  Future<void> delete(String id) async {}

  @override
  Future<List<PlanCategory>> getAll({bool seedIfEmpty = true}) async =>
      PlanCategory.defaults;

  @override
  Future<void> upsert(PlanCategory category) async {}

  @override
  Stream<List<PlanCategory>> watchAll() => _ctrl.stream;

  Future<void> dispose() => _ctrl.close();
}

void main() {
  testWidgets(
      'TodayScreen displays Jalali header, category filters, rollover, and subtasks',
      (tester) async {
    final now = DateTime(2026, 12, 27, 10, 0);
    final planRepo = _MemPlanRepo([
      PlanItem(
        id: 't1',
        title: 'مطالعه فصل ۱ بازیابی اطلاعات',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        targetDate: DateTime(2026, 12, 27),
        reminderAt: DateTime(2026, 12, 27, 9, 0), // due before 10:00
        subtasks: const [SubTask(id: 's1', title: 'خلاصه‌نویسی')],
        createdAt: now,
        updatedAt: now,
      ),
      PlanItem(
        id: 't2',
        title: 'پیاده‌سازی API پروژه',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_project',
        targetDate: DateTime(2026, 12, 27),
        createdAt: now,
        updatedAt: now,
      ),
      PlanItem(
        id: 'old1',
        title: 'مرور مقاله دیروز',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        targetDate: DateTime(2026, 12, 26),
        createdAt: DateTime(2026, 12, 26),
        updatedAt: DateTime(2026, 12, 26),
      ),
      PlanItem(
        id: 'old_wait',
        title: 'منتظر تایید استاد دیروز',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        status: PlanStatus.waiting,
        waitingFor: 'استاد',
        targetDate: DateTime(2026, 12, 26),
        createdAt: DateTime(2026, 12, 26),
        updatedAt: DateTime(2026, 12, 26),
      ),
      PlanItem(
        id: 'old_done',
        title: 'کار انجام‌شده دیروز',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        status: PlanStatus.done,
        targetDate: DateTime(2026, 12, 26),
        createdAt: DateTime(2026, 12, 26),
        updatedAt: DateTime(2026, 12, 26),
        completedAt: DateTime(2026, 12, 26),
      ),
      PlanItem(
        id: 'old_cancel',
        title: 'کار ردشده دیروز',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        status: PlanStatus.cancelled,
        targetDate: DateTime(2026, 12, 26),
        createdAt: DateTime(2026, 12, 26),
        updatedAt: DateTime(2026, 12, 26),
      ),
    ]);
    final catRepo = _MemCatRepo();
    final planningCtrl = PlanningController(
      planRepository: planRepo,
      categoryRepository: catRepo,
      clock: () => now,
    );
    await planningCtrl.init();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: planningCtrl,
        child: MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          home: Scaffold(
            body: TodayScreen(
              onAddPressed: () {},
              onEditPlan: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Shamsi date header + today plans + auto-rolled unfinished (todo & waiting)
    // while past done & cancelled stay on yesterday and are not moved to Today.
    expect(find.textContaining('۶ دی ۱۴۰۵'), findsOneWidget);
    // Due alert shows with a Dismiss ('بستن') button and disappears when tapped
    expect(find.text('مطالعه فصل ۱ بازیابی اطلاعات'), findsAtLeastNWidgets(1));
    expect(find.byKey(const Key('dismiss_all_alerts_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dismiss_all_alerts_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dismiss_all_alerts_btn')), findsNothing);
    expect(planningCtrl.dueAlerts, isEmpty);

    expect(find.text('مطالعه فصل ۱ بازیابی اطلاعات'), findsOneWidget);
    expect(find.text('پیاده‌سازی API پروژه'), findsOneWidget);
    expect(find.text('مرور مقاله دیروز'), findsOneWidget);
    expect(find.text('منتظر تایید استاد دیروز'), findsOneWidget);
    expect(find.text('کار انجام‌شده دیروز'), findsNothing);
    expect(find.text('کار ردشده دیروز'), findsNothing);
    expect(planningCtrl.rolloverCandidates, isEmpty);

    // Filter by Study & Uni category -> hides Project task
    await tester.tap(find.text('دانشگاه و درس').first);
    await tester.pumpAndSettle();
    expect(find.text('مطالعه فصل ۱ بازیابی اطلاعات'), findsOneWidget);
    expect(find.text('پیاده‌سازی API پروژه'), findsNothing);

    // Reset filter to All -> project task reappears
    await tester.tap(find.text('همه'));
    await tester.pumpAndSettle();
    expect(find.text('پیاده‌سازی API پروژه'), findsOneWidget);

    await planRepo.dispose();
    await catRepo.dispose();
  });
}
