import 'package:flutter/widgets.dart';

/// Bilingual (`fa` RTL / `en` LTR) localized strings for all PMPP modules.
class AppLocalizations {
  const AppLocalizations(this.lang);

  final String lang;

  bool get isPersian => lang == 'fa';

  static AppLocalizations of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppLocalizations(code == 'fa' ? 'fa' : 'en');
  }

  String t(String fa, String en) => isPersian ? fa : en;

  String get appTitle => 'PMP';
  String get appSubtitle => t('برنامه‌ریزی شخصی', 'Program Management Plan');

  // Navigation tabs
  String get tabToday => t('امروز', 'Today');
  String get tabDashboard => t('داشبورد اهداف', 'Dashboard');
  String get tabWaiting => t('در انتظار', 'Waiting');
  String get tabSettings => t('تنظیمات', 'Settings');

  // Horizons
  String get horizonDaily => t('روزانه', 'Daily');
  String get horizonShortTerm => t('کوتاه‌مدت', 'Short-Term');
  String get horizonLongTerm => t('بلندمدت', 'Long-Term');

  // Statuses
  String get statusTodo => t('در صف', 'Todo');
  String get statusInProgress => t('در حال انجام', 'In Progress');
  String get statusWaiting => t('منتظر پاسخ', 'Waiting');
  String get statusDone => t('انجام‌شده', 'Done');
  String get statusCancelled => t('خط‌خورده', 'Cancelled');

  // Categories
  String get allCategories => t('همه', 'All');
  String get categoriesTitle => t('دسته‌بندی‌های موضوعی', 'Categories');
  String get addCategory => t('دسته جدید', 'New Category');
  String get categoryNameLabel => t('نام دسته‌بندی', 'Category name');

  // Security / PIN
  String get securitySection => t('امنیت و قفل برنامه', 'Security & App Lock');
  String get pinLockEnable => t('قفل ورود با رمز (PIN)', 'PIN Passcode Lock');
  String get pinLockSubtitle => t(
        'رمز فقط به صورت هش‌شده ذخیره می‌شود و رمز اصلی نگهداری نمی‌شود.',
        'Stored strictly as a salted SHA-256 hash; plaintext is never saved.',
      );
  String get enterPinTitle => t('رمز ورود را وارد کنید', 'Enter Passcode');
  String get setPinTitle => t('تعیین رمز ۴ رقمی', 'Set 4-Digit Passcode');
  String get wrongPinError => t('رمز اشتباه است', 'Incorrect passcode');

  // Storage & Backup
  String get backupSection => t('پشتیبان‌گیری محلی', 'Local Backup & Restore');
  String get exportBackup => t('خروجی فایل بکاپ (JSON)', 'Export JSON Backup');
  String get importBackup => t('بازیابی از بکاپ (JSON)', 'Restore JSON Backup');
  String get backupHint => t(
        'تمام اطلاعات روی گوشی شما ذخیره می‌شوند؛ برای اطمینان بیشتر گاهی بکاپ بگیرید.',
        'All data stays on-device. Export periodic JSON backups for extra safety.',
      );

  // Calendar / Picker
  String get todayShortcut => t('امروز', 'Today');
  String get tomorrowShortcut => t('فردا', 'Tomorrow');
  String get nextWeekShortcut => t('هفته آینده', 'Next Week');

  // AI Module
  String get aiTabLabel => t('ثبت هوشمند', 'Smart Capture');
  String get manualTabLabel => t('فرم استاندارد', 'Standard Form');
  String get aiOfflineBadge => t('موتور آفلاین و آنی', 'Instant Offline Engine');
  String get aiPreviewNotice => t(
        'جمله‌ات را تحلیل می‌کنیم؛ تا تأیید نهایی شما هیچ چیز ذخیره نمی‌شود.',
        'Analyzed locally. Nothing is saved until you confirm.',
      );
  String get aiInputHint => t(
        'مثلاً: فردا ساعت ۱۰ یادآور تماس کاری، ضمناً این هفته پیگیری خرید و منتظر جواب همکارم',
        'e.g., Tomorrow at 10 am remind me to call client, also follow up waiting on colleague reply',
      );
  String get aiAnalyzeBtn => t('تحلیل و پیش‌نمایش', 'Analyze & Preview');
  String get confirmAndAdd => t('تأیید و ثبت', 'Confirm & Save');

  // Common actions
  String get save => t('ذخیره', 'Save');
  String get cancel => t('انصراف', 'Cancel');
  String get delete => t('حذف', 'Delete');
  String get edit => t('ویرایش', 'Edit');
}
