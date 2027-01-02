import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/app/app.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/repositories/plan_repository.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/security/domain/security_config.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:pmpp/modules/settings/domain/app_settings.dart';

class _MemPlanRepo implements PlanRepository {
  final _ctrl = StreamController<List<PlanItem>>.broadcast();
  @override
  Future<void> deletePlan(String id) async {}
  @override
  Future<List<PlanItem>> getAllPlans() async => const [];
  @override
  Future<void> saveMany(List<PlanItem> items) async {}
  @override
  Future<void> upsertPlan(PlanItem item) async {}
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

class _MemSettingsRepo implements SettingsRepository {
  AppSettings _settings = const AppSettings();
  @override
  Future<AppSettings> load() async => _settings;
  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}

class _MemSecurityRepo implements SecurityRepository {
  @override
  Future<bool> changePin({required String currentPin, required String newPin}) async =>
      false;
  @override
  Future<bool> disablePin(String currentPin) async => false;
  @override
  Future<SecurityConfig> enablePin(String newPin) async =>
      const SecurityConfig();
  @override
  Future<SecurityConfig> loadConfig() async => const SecurityConfig();
  @override
  Future<bool> verifyPin(String candidatePin) async => true;
}

void main() {
  testWidgets(
      'First launch shows icon-guided onboarding tour, supports Next/Skip in FA & EN, and Settings hides AI jargon',
      (tester) async {
    final planRepo = _MemPlanRepo();
    final catRepo = _MemCatRepo();
    final settingsRepo = _MemSettingsRepo();
    final securityRepo = _MemSecurityRepo();

    await tester.pumpWidget(
      PmppApp(
        planRepository: planRepo,
        categoryRepository: catRepo,
        settingsRepository: settingsRepo,
        securityRepository: securityRepo,
        aiEngine: const OfflineAiPlannerEngine(),
        clock: () => DateTime(2027, 1, 2, 12, 0),
      ),
    );
    await tester.pumpAndSettle();

    // Tour starts at step 1/6 with Persian Skip button
    expect(find.byKey(const Key('onboarding_skip_btn')), findsOneWidget);
    expect(find.text('رد کردن'), findsOneWidget);
    expect(find.text('برنامه‌های امروز را اینجا ببینید'), findsOneWidget);

    // Switch language directly on the tour -> English 'Skip' and 'Next'
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // Step through all 6 slides to 'Get Started'
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Get Started'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_btn')));
    await tester.pumpAndSettle();

    expect((await settingsRepo.load()).hasSeenOnboarding, isTrue);
    expect(find.byKey(const Key('onboarding_skip_btn')), findsNothing);

    // Go to Settings -> AI description is gone; Notifications & Replay Guide are present
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Modular AI'), findsNothing);
    expect(find.textContaining('هوش مصنوعی'), findsNothing);

    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Replay App Walkthrough Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Replay App Walkthrough Guide'), findsOneWidget);

    // Replay guide and test immediate Skip
    await tester.tap(find.text('Replay App Walkthrough Guide'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_skip_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_skip_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_skip_btn')), findsNothing);

    await planRepo.dispose();
    await catRepo.dispose();
  });
}
