import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/screens/dashboard_screen.dart';
import 'package:pmpp/app/screens/settings_screen.dart';
import 'package:pmpp/app/screens/today_screen.dart';
import 'package:pmpp/app/screens/waiting_screen.dart';
import 'package:pmpp/app/widgets/onboarding_tour_overlay.dart';
import 'package:pmpp/app/widgets/pin_lock_screen.dart';
import 'package:pmpp/app/widgets/unified_capture_sheet.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/platform/safe_area_insets.dart';
import 'package:pmpp/core/platform/web_viewport_insets.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/analytics/data/analytics_repository.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/repositories/plan_repository.dart';
import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:provider/provider.dart';

/// Root PMP application assembling modular controllers, balanced Apple HIG
/// theme, safe-area & iOS keyboard viewport bridge, Hashed PIN gate, and shell.
class PmppApp extends StatefulWidget {
  const PmppApp({
    super.key,
    required this.planRepository,
    required this.categoryRepository,
    required this.settingsRepository,
    required this.securityRepository,
    required this.aiEngine,
    this.analyticsRepository,
    this.backupService,
    this.notificationScheduler,
    this.clock,
  });

  final PlanRepository planRepository;
  final CategoryRepository categoryRepository;
  final SettingsRepository settingsRepository;
  final SecurityRepository securityRepository;
  final AiPlannerEngine aiEngine;
  final AnalyticsRepository? analyticsRepository;
  final BackupService? backupService;
  final NotificationScheduler? notificationScheduler;
  final DateTime Function()? clock;

  @override
  State<PmppApp> createState() => _PmppAppState();
}

class _PmppAppState extends State<PmppApp> {
  final WebKeyboardInsetTracker _keyboardTracker = WebKeyboardInsetTracker();

  @override
  void dispose() {
    _keyboardTracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _keyboardTracker),
        ChangeNotifierProvider(
          create: (_) => SettingsController(widget.settingsRepository)..init(),
        ),
        ChangeNotifierProvider(
          create: (_) => SecurityController(widget.securityRepository)..init(),
        ),
        ChangeNotifierProvider(
          create: (_) => PlanningController(
            planRepository: widget.planRepository,
            categoryRepository: widget.categoryRepository,
            analyticsRepository: widget.analyticsRepository,
            backupService: widget.backupService,
            notificationScheduler: widget.notificationScheduler,
            clock: widget.clock,
          )..init(),
        ),
        ChangeNotifierProvider(
          create: (_) => AiDraftController(widget.aiEngine),
        ),
      ],
      child: Consumer2<SettingsController, WebKeyboardInsetTracker>(
        builder: (context, settingsCtrl, kbTracker, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'PMP',
            locale: settingsCtrl.locale,
            supportedLocales: const [Locale('fa'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settingsCtrl.settings.themeMode,
            builder: (ctx, child) {
              if (child == null) return const SizedBox.shrink();
              final media = MediaQuery.of(ctx);
              final webInsets = readPlatformSafeAreaInsets();
              final topInset = math.max(media.padding.top, webInsets.top);
              final bottomInset =
                  math.max(media.padding.bottom, webInsets.bottom);
              final keyboardInset =
                  math.max(media.viewInsets.bottom, kbTracker.keyboardInset);

              if (topInset == media.padding.top &&
                  bottomInset == media.padding.bottom &&
                  keyboardInset == media.viewInsets.bottom) {
                return child;
              }
              return MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(
                    top: topInset,
                    bottom: bottomInset,
                  ),
                  viewPadding: media.viewPadding.copyWith(
                    top: math.max(media.viewPadding.top, topInset),
                    bottom: math.max(media.viewPadding.bottom, bottomInset),
                  ),
                  viewInsets: media.viewInsets.copyWith(
                    bottom: keyboardInset,
                  ),
                ),
                child: child,
              );
            },
            home: const _SecurityGate(),
          );
        },
      ),
    );
  }
}

class _SecurityGate extends StatelessWidget {
  const _SecurityGate();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final security = context.watch<SecurityController>();
    final settingsCtrl = context.watch<SettingsController>();

    if (!security.isInitialized || !settingsCtrl.isInitialized) {
      return const Scaffold(
        body: Center(child: CupertinoActivityIndicator()),
      );
    }

    if (security.isPinEnabled && !security.isUnlocked) {
      return PinLockScreen(
        title: l10n.enterPinTitle,
        onPinCompleted: security.unlock,
      );
    }

    return Stack(
      children: [
        const _PmppAppleShell(),
        if (!settingsCtrl.settings.hasSeenOnboarding)
          Positioned.fill(
            child: OnboardingTourOverlay(
              onFinish: settingsCtrl.completeOnboarding,
            ),
          ),
      ],
    );
  }
}

class _PmppAppleShell extends StatefulWidget {
  const _PmppAppleShell();

  @override
  State<_PmppAppleShell> createState() => _PmppAppleShellState();
}

class _PmppAppleShellState extends State<_PmppAppleShell>
    with WidgetsBindingObserver {
  int _tabIndex = 0;
  Timer? _alertTicker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _alertTicker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) {
        context.read<PlanningController>().checkDueAlerts();
      }
    });
  }

  @override
  void dispose() {
    _alertTicker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final ctrl = context.read<PlanningController>();
      ctrl.syncAutoRollover();
      ctrl.checkDueAlerts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final planningCtrl = context.watch<PlanningController>();
    planningCtrl.syncNotificationLocale(l10n.lang);
    final waitingCount = planningCtrl.waitingPlans.length;

    final pages = [
      TodayScreen(
        onAddPressed: () => UnifiedCaptureSheet.show(
          context,
          initialTargetDate: planningCtrl.selectedDay,
        ),
        onEditPlan: (item) =>
            UnifiedCaptureSheet.show(context, existing: item),
      ),
      DashboardScreen(
        onAddPlan: ({horizon = PlanHorizon.shortTerm, parentId}) =>
            UnifiedCaptureSheet.show(
          context,
          initialHorizon: horizon,
          initialParentId: parentId,
          startInAiTab: false,
        ),
        onEditPlan: (item) =>
            UnifiedCaptureSheet.show(context, existing: item),
      ),
      WaitingScreen(
        onEditPlan: (item) =>
            UnifiedCaptureSheet.show(context, existing: item),
      ),
      const SettingsScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      floatingActionButton: _tabIndex == 3
          ? null
          : FloatingActionButton(
              elevation: 2,
              backgroundColor: AppTheme.accent(b),
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              onPressed: () => UnifiedCaptureSheet.show(
                context,
                initialTargetDate: planningCtrl.selectedDay,
              ),
              child: const Icon(CupertinoIcons.plus, size: 26),
            ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: CupertinoTabBar(
            currentIndex: _tabIndex,
            onTap: (i) => setState(() => _tabIndex = i),
            backgroundColor: AppTheme.background(b).withValues(alpha: 0.84),
            activeColor: AppTheme.accent(b),
            inactiveColor: AppTheme.secondaryText(b),
            border: Border(
              top: BorderSide(color: AppTheme.hairline(b), width: 0.5),
            ),
            items: [
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.today),
                label: l10n.tabToday,
              ),
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.chart_bar_alt_fill),
                label: l10n.tabDashboard,
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: waitingCount > 0,
                  backgroundColor: AppTheme.statusWaiting,
                  label: Text('$waitingCount'),
                  child: const Icon(CupertinoIcons.hourglass),
                ),
                label: l10n.tabWaiting,
              ),
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.settings),
                label: l10n.tabSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
