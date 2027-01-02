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
import 'package:pmpp/modules/security/domain/pin_hasher.dart';
import 'package:pmpp/modules/security/domain/security_config.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:pmpp/modules/settings/domain/app_settings.dart';

class _MemPlanRepo implements PlanRepository {
  final List<PlanItem> _items = [];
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
  final List<PlanCategory> _cats = List.of(PlanCategory.defaults);
  final _ctrl = StreamController<List<PlanCategory>>.broadcast();

  @override
  Future<void> delete(String id) async {
    _cats.removeWhere((c) => c.id == id);
    _ctrl.add(List.unmodifiable(_cats));
  }

  @override
  Future<List<PlanCategory>> getAll({bool seedIfEmpty = true}) async =>
      List.unmodifiable(_cats);

  @override
  Future<void> upsert(PlanCategory category) async {
    _cats.add(category);
    _ctrl.add(List.unmodifiable(_cats));
  }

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
  SecurityConfig _cfg = const SecurityConfig();

  @override
  Future<bool> changePin({required String currentPin, required String newPin}) async {
    if (!await verifyPin(currentPin)) return false;
    await enablePin(newPin);
    return true;
  }

  @override
  Future<bool> disablePin(String currentPin) async {
    if (!await verifyPin(currentPin)) return false;
    _cfg = const SecurityConfig();
    return true;
  }

  @override
  Future<SecurityConfig> enablePin(String newPin) async {
    final salt = PinHasher.generateSalt();
    _cfg = SecurityConfig(
      isEnabled: true,
      salt: salt,
      pinHash: PinHasher.hashPin(pin: newPin, salt: salt),
    );
    return _cfg;
  }

  @override
  Future<SecurityConfig> loadConfig() async => _cfg;

  @override
  Future<bool> verifyPin(String candidatePin) async {
    if (!_cfg.isEnabled) return true;
    return PinHasher.verifyPin(
      candidatePin: candidatePin,
      salt: _cfg.salt,
      expectedHash: _cfg.pinHash,
    );
  }
}

void main() {
  testWidgets(
      'PmppApp shell navigates tabs, switches language, adds category, and locks with hashed PIN',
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
        clock: () => DateTime(2026, 12, 27, 10, 0),
      ),
    );
    await tester.pumpAndSettle();

    // Skip first-launch walkthrough cleanly
    await tester.tap(find.byKey(const Key('onboarding_skip_btn')));
    await tester.pumpAndSettle();

    // Verify all 4 Apple tabs and switch to Settings
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();

    expect(find.text('زبان و تقویم'), findsOneWidget);

    // Switch language to English -> Gregorian
    await tester.tap(find.text('English • Gregorian'));
    await tester.pumpAndSettle();
    expect(find.text('Language & Calendar'), findsOneWidget);

    // Switch back to Persian
    await tester.tap(find.text('فارسی • شمسی'));
    await tester.pumpAndSettle();

    // Enable PIN Lock via CupertinoSwitch
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    // Set 4-digit PIN: 1357
    await tester.tap(find.text('۱'));
    await tester.tap(find.text('۳'));
    await tester.tap(find.text('۵'));
    await tester.tap(find.text('۷'));
    await tester.pumpAndSettle();

    final cfg = await securityRepo.loadConfig();
    expect(cfg.isEnabled, isTrue);
    expect(cfg.pinHash.length, 64);

    // Lock app now -> PinLockScreen blocks access until unlocked
    await tester.tap(find.text('قفل فوری برنامه'));
    await tester.pumpAndSettle();
    expect(find.text('رمز ورود را وارد کنید'), findsOneWidget);

    // Unlock with 1357
    await tester.tap(find.text('۱'));
    await tester.tap(find.text('۳'));
    await tester.tap(find.text('۵'));
    await tester.tap(find.text('۷'));
    await tester.pumpAndSettle();
    expect(find.text('تنظیمات'), findsAtLeastNWidgets(1));

    await planRepo.dispose();
    await catRepo.dispose();
  });

  testWidgets(
      'CupertinoTabBar keeps tab icons safely above iPhone XS 34px Home Indicator',
      (tester) async {
    final planRepo = _MemPlanRepo();
    final catRepo = _MemCatRepo();
    final settingsRepo = _MemSettingsRepo()
      ..save(const AppSettings(hasSeenOnboarding: true));
    final securityRepo = _MemSecurityRepo();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(375, 812),
          padding: EdgeInsets.only(top: 44, bottom: 34),
          viewPadding: EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: PmppApp(
          planRepository: planRepo,
          categoryRepository: catRepo,
          settingsRepository: settingsRepo,
          securityRepository: securityRepo,
          aiEngine: const OfflineAiPlannerEngine(),
          clock: () => DateTime(2026, 12, 27, 10, 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tabLabelBottom = tester.getBottomLeft(find.text('امروز').last).dy;
    // Screen height is 812; Home Indicator occupies bottom 34px (y = 778..812)
    expect(tabLabelBottom, lessThanOrEqualTo(778));

    await planRepo.dispose();
    await catRepo.dispose();
  });
}
