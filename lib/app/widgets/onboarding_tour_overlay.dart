import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

class _TourStep {
  const _TourStep({
    required this.icon,
    required this.secondaryIcon,
    required this.color,
    required this.titleFa,
    required this.titleEn,
    required this.bodyFa,
    required this.bodyEn,
    required this.badgeFa,
    required this.badgeEn,
  });

  final IconData icon;
  final IconData secondaryIcon;
  final Color color;
  final String titleFa;
  final String titleEn;
  final String bodyFa;
  final String bodyEn;
  final String badgeFa;
  final String badgeEn;
}

/// First-launch interactive icon-guided walkthrough teaching users how each
/// icon and tab in PMP works, with a 1-tap `رد کردن` / `Skip` button.
class OnboardingTourOverlay extends StatefulWidget {
  const OnboardingTourOverlay({
    super.key,
    required this.onFinish,
  });

  final VoidCallback onFinish;

  @override
  State<OnboardingTourOverlay> createState() => _OnboardingTourOverlayState();
}

class _OnboardingTourOverlayState extends State<OnboardingTourOverlay> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_TourStep> _steps = [
    _TourStep(
      icon: CupertinoIcons.today,
      secondaryIcon: CupertinoIcons.calendar,
      color: Color(0xFF007AFF),
      badgeFa: 'نمای روزانه و تقویم',
      badgeEn: 'Today & Calendar',
      titleFa: 'برنامه‌های امروز را اینجا ببینید',
      titleEn: 'Your Daily Focus & Real Calendar',
      bodyFa:
          'در تب «امروز» کارهای همان روز و اهدافی که تاریخشان رسیده را می‌بینید. با فلش‌های بالای تقویم یا لمس تاریخ به روزهای قبل و بعد بروید؛ کارهای ناتمام روزهای گذشته هم خودکار به امروز منتقل می‌شوند.',
      bodyEn:
          'See today’s plans plus goals whose target date has arrived. Tap the date or arrows to browse days—unfinished past tasks automatically roll over to Today.',
    ),
    _TourStep(
      icon: CupertinoIcons.plus_circle_fill,
      secondaryIcon: CupertinoIcons.sparkles,
      color: Color(0xFF5856D6),
      badgeFa: 'ثبت سریع و هوشمند',
      badgeEn: 'Quick & Smart Capture',
      titleFa: 'با دکمه + برنامه جدید بسازید',
      titleEn: 'Create Plans with the + Button',
      bodyFa:
          'با لمس + می‌توانید یک جمله بنویسید (مثلاً: «فردا ساعت ۱۰ یادآور تماس») تا خودکار زمان و دسته‌بندی استخراج شود، یا از «فرم استاندارد» استفاده کنید.',
      bodyEn:
          'Tap + to type a natural sentence (like “Tomorrow at 10 am remind me to call”) for instant preview, or switch to the Standard Form anytime.',
    ),
    _TourStep(
      icon: CupertinoIcons.checkmark_circle_fill,
      secondaryIcon: CupertinoIcons.arrow_up_circle_fill,
      color: Color(0xFF2E9E5B),
      badgeFa: 'تیک سریع، درصد و اولویت',
      badgeEn: 'Fast Done, Progress & Priority',
      titleFa: 'مدیریت فوری روی هر کارت',
      titleEn: '1-Tap Updates Right on Each Card',
      bodyFa:
          'دایره کنار کار را لمس کنید تا سریع انجام‌شده شود (کارهای تکمیل‌شده به پایین لیست می‌روند). با دکمه‌های ‎-۱۰٪ / +۱۰٪‎ پیشرفت را تغییر دهید یا با لمس وضعیت، حالت کار را عوض کنید.',
      bodyEn:
          'Tap the circle to mark done (completed items move to the bottom). Use -10% / +10% nudges or tap the status badge to switch state.',
    ),
    _TourStep(
      icon: CupertinoIcons.chart_bar_alt_fill,
      secondaryIcon: CupertinoIcons.flag_fill,
      color: Color(0xFF0D9488),
      badgeFa: 'داشبورد اهداف و گزارش',
      badgeEn: 'Goals Dashboard & Analytics',
      titleFa: 'اهداف بلندمدت و عملکرد ماهانه',
      titleEn: 'Long-Term Goals & Monthly Chart',
      bodyFa:
          'در تب «داشبورد اهداف» برنامه‌های کوتاه‌مدت، بلندمدت و پیشرفت زیرکارها را دنبال کنید و نمودار عملکرد ماهانه و سالانه خود را ببینید.',
      bodyEn:
          'Track short-term and long-term goals, roll up subtask progress, and review your 12-month and yearly completion chart.',
    ),
    _TourStep(
      icon: CupertinoIcons.hourglass,
      secondaryIcon: CupertinoIcons.arrow_turn_up_right,
      color: Color(0xFFE08B1F),
      badgeFa: 'لیست در انتظار پاسخ',
      badgeEn: 'Waiting on Others',
      titleFa: 'کارهای منتظر جواب را فراموش نکنید',
      titleEn: 'Never Lose Track of Replies',
      bodyFa:
          'کارهایی که منتظر پاسخ یا هماهنگی دیگران است در تب «در انتظار» جمع می‌شوند و در تاریخ پیگیری به شما هشدار می‌دهند.',
      bodyEn:
          'Tasks blocked on someone else collect in the Waiting tab with follow-up dates so nothing slips through the cracks.',
    ),
    _TourStep(
      icon: CupertinoIcons.bell_fill,
      secondaryIcon: CupertinoIcons.settings,
      color: Color(0xFFFF3B30),
      badgeFa: 'یادآور و تنظیمات',
      badgeEn: 'Reminders & Settings',
      titleFa: 'نوتیفیکیشن، تم و امنیت شخصی',
      titleEn: 'Alerts, Theme, Language & PIN',
      bodyFa:
          'در تب «تنظیمات» نوتیفیکیشن یادآورها را فعال کنید تا سر ساعت خبرتان کند. همچنین زبان (فارسی/شمسی یا انگلیسی/میلادی)، تم روشن/تاریک، رمز قفل و بکاپ هم اینجاست.',
      bodyEn:
          'Enable notifications in Settings for timely reminders, switch language/calendar, pick light or dark theme, set a PIN lock, and back up your data.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentIndex < _steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinish();
    }
  }

  void _previousStep() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final settingsCtrl = context.watch<SettingsController>();
    final isLast = _currentIndex == _steps.length - 1;
    final step = _steps[_currentIndex];

    return Material(
      color: AppTheme.background(b).withValues(alpha: 0.96),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: Language switch + Skip button ('رد کردن' / 'Skip')
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: const Size(32, 32),
                    color: AppTheme.surface(b),
                    borderRadius: BorderRadius.circular(18),
                    onPressed: () {
                      final next = l10n.isPersian ? 'en' : 'fa';
                      settingsCtrl.setLocaleCode(next);
                    },
                    child: Text(
                      l10n.isPersian ? 'EN' : 'فارسی',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accent(b),
                      ),
                    ),
                  ),
                  Text(
                    AppDateFormatter.localizeDigits(
                      '${_currentIndex + 1} / ${_steps.length}',
                      l10n.lang,
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryText(b),
                    ),
                  ),
                  CupertinoButton(
                    key: const Key('onboarding_skip_btn'),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: const Size(32, 32),
                    onPressed: widget.onFinish,
                    child: Text(
                      l10n.t('رد کردن', 'Skip'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.secondaryText(b),
                      ),
                    ),
                  ),
                ],
              ),

              // Step icon-guided carousel
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _steps.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (ctx, idx) {
                    final item = _steps[idx];
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Visual Apple Icon Spotlight
                            Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    color: item.color.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: item.color.withValues(alpha: 0.3),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    size: 52,
                                    color: item.color,
                                  ),
                                ),
                                PositionedDirectional(
                                  end: -6,
                                  bottom: -2,
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppTheme.surface(b),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppTheme.hairline(b),
                                        width: 0.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.08),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      item.secondaryIcon,
                                      size: 20,
                                      color: item.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                l10n.t(item.badgeFa, item.badgeEn),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: item.color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              l10n.t(item.titleFa, item.titleEn),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryText(b),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surface(b),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppTheme.hairline(b),
                                  width: 0.7,
                                ),
                              ),
                              child: Text(
                                l10n.t(item.bodyFa, item.bodyEn),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.6,
                                  color: AppTheme.secondaryText(b),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Dots indicator showing all 6 icons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_steps.length, (i) {
                  final active = i == _currentIndex;
                  return GestureDetector(
                    onTap: () => _pageController.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active
                            ? step.color
                            : AppTheme.secondaryText(b).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),

              // Bottom navigation: Back + Next / Get Started
              Row(
                children: [
                  if (_currentIndex > 0) ...[
                    Expanded(
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        color: AppTheme.surface(b),
                        borderRadius: BorderRadius.circular(14),
                        onPressed: _previousStep,
                        child: Text(
                          l10n.t('قبلی', 'Back'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryText(b),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: CupertinoButton.filled(
                      key: const Key('onboarding_next_btn'),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      borderRadius: BorderRadius.circular(14),
                      onPressed: _nextStep,
                      child: Text(
                        isLast
                            ? l10n.t('شروع برنامه', 'Get Started')
                            : l10n.t('بعدی', 'Next'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
