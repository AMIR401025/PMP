import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/screens/dashboard_screen.dart';
import 'package:pmpp/app/widgets/unified_capture_sheet.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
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
  testWidgets('DashboardScreen displays KPI metrics and category progress bars',
      (tester) async {
    final now = DateTime(2026, 12, 27);
    final planRepo = _MemPlanRepo([
      PlanItem(
        id: 's1',
        title: 'جمع‌بندی فصل ۱ و ۲',
        horizon: PlanHorizon.shortTerm,
        categoryId: 'cat_study',
        status: PlanStatus.inProgress,
        progress: 50,
        createdAt: now,
        updatedAt: now,
      ),
      PlanItem(
        id: 'l1',
        title: 'پاس کردن درس بازیابی اطلاعات',
        horizon: PlanHorizon.longTerm,
        categoryId: 'cat_study',
        status: PlanStatus.todo,
        createdAt: now,
        updatedAt: now,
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
            body: DashboardScreen(
              onAddPlan: ({horizon = PlanHorizon.daily, parentId}) {},
              onEditPlan: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('داشبورد اهداف'), findsOneWidget);
    expect(find.textContaining('عملکرد ماهانه و سالانه'), findsOneWidget);
    expect(find.text('جمع‌بندی فصل ۱ و ۲'), findsOneWidget);
    expect(find.text('دانشگاه و درس'), findsAtLeastNWidgets(2));

    await tester.tap(find.text('بلندمدت'));
    await tester.pumpAndSettle();
    expect(find.text('پاس کردن درس بازیابی اطلاعات'), findsOneWidget);

    await planRepo.dispose();
    await catRepo.dispose();
  });

  testWidgets('UnifiedCaptureSheet previews AI drafts and persists only on confirm',
      (tester) async {
    final now = DateTime(2026, 12, 27);
    final planRepo = _MemPlanRepo([]);
    final catRepo = _MemCatRepo();
    final planningCtrl = PlanningController(
      planRepository: planRepo,
      categoryRepository: catRepo,
      clock: () => now,
    );
    await planningCtrl.init();
    final aiCtrl = AiDraftController(const OfflineAiPlannerEngine());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: planningCtrl),
          ChangeNotifierProvider.value(value: aiCtrl),
        ],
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
            body: Builder(
              builder: (ctx) => CupertinoButton(
                onPressed: () => UnifiedCaptureSheet.show(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'فردا مطالعه فصل ۲ بازیابی اطلاعات',
    );
    await tester.tap(find.text('تحلیل و پیش‌نمایش'));
    await tester.pumpAndSettle();

    expect(find.text('تأیید و ثبت'), findsOneWidget);
    expect(await planRepo.getAllPlans(), isEmpty);

    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأیید و ثبت'));
    await tester.pumpAndSettle();

    final saved = await planRepo.getAllPlans();
    expect(saved.length, 1);
    expect(saved.first.categoryId, 'cat_study');

    // Re-open capture sheet and switch to Standard Form -> stays drawer-sized (<= 88% height)
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فرم استاندارد'));
    await tester.pumpAndSettle();

    final sheetRect = tester.getRect(find.byType(UnifiedCaptureSheet));
    expect(sheetRect.top, greaterThan(50));

    await planRepo.dispose();
    await catRepo.dispose();
  });

  testWidgets('UnifiedCaptureSheet shrinks cleanly above iPhone XS keyboard',
      (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.reset);

    final now = DateTime(2026, 12, 27);
    final planRepo = _MemPlanRepo([]);
    final catRepo = _MemCatRepo();
    final planningCtrl = PlanningController(
      planRepository: planRepo,
      categoryRepository: catRepo,
      clock: () => now,
    );
    await planningCtrl.init();
    final aiCtrl = AiDraftController(const OfflineAiPlannerEngine());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: planningCtrl),
          ChangeNotifierProvider.value(value: aiCtrl),
        ],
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
            body: Builder(
              builder: (ctx) => CupertinoButton(
                onPressed: () => UnifiedCaptureSheet.show(
                  ctx,
                  startInAiTab: false,
                ),
                child: const Text('OpenForm'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OpenForm'));
    await tester.pumpAndSettle();

    final sheetRect =
        tester.getRect(find.byKey(const Key('capture_sheet_surface')));
    // Bottom of the visible sheet sits cleanly above the 340px keyboard (812 - 340 = 472)
    expect(sheetRect.bottom, lessThanOrEqualTo(472.5));

    await planRepo.dispose();
    await catRepo.dispose();
  });
}
