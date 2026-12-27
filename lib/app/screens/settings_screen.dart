import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/widgets/apple_grouped_section.dart';
import 'package:pmpp/app/widgets/pin_lock_screen.dart';
import 'package:pmpp/app/widgets/plan_ui_helpers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/storage/backup_io.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Complete Apple HIG InsetGrouped Settings screen:
/// Language/Calendar, Balanced Theme, Custom Categories, Hashed PIN Lock,
/// JSON Backup/Restore, and Offline AI status.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final planning = context.read<PlanningController>();
    final nameFaCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    var selectedColor = 0xFF007AFF;
    var selectedIcon = 'folder';

    const palette = [
      0xFF007AFF,
      0xFF5856D6,
      0xFF2E9E5B,
      0xFFE08B1F,
      0xFFFF3B30,
      0xFF0D9488,
    ];
    const icons = ['folder', 'book', 'hammer', 'calendar', 'person', 'heart', 'star'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final b = Theme.of(ctx).brightness;
          return Container(
            decoration: BoxDecoration(
              color: AppTheme.background(b),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: Text(l10n.cancel),
                    ),
                    Text(
                      l10n.addCategory,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryText(b),
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () async {
                        final fa = nameFaCtrl.text.trim();
                        final en = nameEnCtrl.text.trim();
                        if (fa.isEmpty && en.isEmpty) return;
                        await planning.saveCategory(
                          nameFa: fa.isEmpty ? en : fa,
                          nameEn: en.isEmpty ? fa : en,
                          colorHex: selectedColor,
                          iconKey: selectedIcon,
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      },
                      child: Text(
                        l10n.save,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppleGroupedSection(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: TextField(
                        controller: nameFaCtrl,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l10n.t('نام فارسی دسته (مثلاً: ورزش)', 'Persian name'),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: TextField(
                        controller: nameEnCtrl,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l10n.t('نام انگلیسی (اختیاری)', 'English name (optional)'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: palette.map((hex) {
                    final active = selectedColor == hex;
                    return GestureDetector(
                      onTap: () => setSheetState(() => selectedColor = hex),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: active
                              ? Border.all(
                                  color: AppTheme.primaryText(b),
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: icons.map((key) {
                    final active = selectedIcon == key;
                    return ChoiceChip(
                      label: Icon(
                        PlanUiHelpers.categoryIcon(key),
                        size: 16,
                        color: active ? Colors.white : Color(selectedColor),
                      ),
                      selected: active,
                      selectedColor: Color(selectedColor),
                      onSelected: (_) => setSheetState(() => selectedIcon = key),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
    nameFaCtrl.dispose();
    nameEnCtrl.dispose();
  }

  Future<void> _handlePinToggle(BuildContext context, bool enable) async {
    final l10n = AppLocalizations.of(context);
    final security = context.read<SecurityController>();

    if (enable) {
      await Navigator.of(context).push<void>(
        CupertinoPageRoute(
          fullscreenDialog: true,
          builder: (routeCtx) => PinLockScreen(
            title: l10n.setPinTitle,
            onCancel: () => Navigator.of(routeCtx).pop(),
            onPinCompleted: (pin) async {
              await security.enablePin(pin);
              if (routeCtx.mounted) Navigator.of(routeCtx).pop();
              return true;
            },
          ),
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        CupertinoPageRoute(
          fullscreenDialog: true,
          builder: (routeCtx) => PinLockScreen(
            title: l10n.enterPinTitle,
            onCancel: () => Navigator.of(routeCtx).pop(),
            onPinCompleted: (pin) async {
              final ok = await security.disablePin(pin);
              if (ok && routeCtx.mounted) Navigator.of(routeCtx).pop();
              return ok;
            },
          ),
        ),
      );
    }
  }

  Future<void> _handleExportBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final planning = context.read<PlanningController>();
    final json = await planning.exportBackupJson();
    if (json == null || !context.mounted) return;

    final stamp = AppDateFormatter.formatNumericDate(DateTime.now(), 'en');
    final downloaded = await downloadBackupFile(
      filename: 'pmpp-backup-$stamp.json',
      jsonContent: json,
    );
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? l10n.t('فایل بکاپ دانلود شد.', 'Backup file downloaded.')
              : l10n.t(
                  'خروجی بکاپ آماده شد.',
                  'Backup JSON generated.',
                ),
        ),
      ),
    );
  }

  Future<void> _handleImportBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final planning = context.read<PlanningController>();
    final settingsCtrl = context.read<SettingsController>();

    final raw = await pickBackupFileText();
    if (raw == null || !context.mounted) return;

    try {
      final summary = await planning.importBackupJson(raw);
      await settingsCtrl.reloadFromStorage();
      if (!context.mounted || summary == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppDateFormatter.localizeDigits(
              l10n.t(
                'بازیابی موفق: ${summary.planCount} برنامه و ${summary.categoryCount} دسته‌بندی',
                'Restored ${summary.planCount} plans and ${summary.categoryCount} categories',
              ),
              l10n.lang,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'فایل بکاپ معتبر نیست؛ داده‌های فعلی دست‌نخورده ماندند.',
              'Invalid backup file. Existing data preserved.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final settingsCtrl = context.watch<SettingsController>();
    final securityCtrl = context.watch<SecurityController>();
    final planningCtrl = context.watch<PlanningController>();
    final settings = settingsCtrl.settings;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverNavigationBar(
          heroTag: 'nav_settings',
          transitionBetweenRoutes: false,
          largeTitle: Text(
            l10n.tabSettings,
            style: TextStyle(color: AppTheme.primaryText(b)),
          ),
          backgroundColor: AppTheme.background(b).withValues(alpha: 0.88),
          border: Border(
            bottom: BorderSide(color: AppTheme.hairline(b), width: 0.5),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Language & Calendar
              AppleGroupedSection(
                header: l10n.t('زبان و تقویم', 'Language & Calendar'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<String>(
                        groupValue: settings.localeCode,
                        children: const {
                          'fa': Padding(
                            padding: EdgeInsets.symmetric(vertical: 7),
                            child: Text('فارسی • شمسی'),
                          ),
                          'en': Padding(
                            padding: EdgeInsets.symmetric(vertical: 7),
                            child: Text('English • Gregorian'),
                          ),
                        },
                        onValueChanged: (v) {
                          if (v != null) settingsCtrl.setLocaleCode(v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Appearance (Balanced Apple Themes)
              AppleGroupedSection(
                header: l10n.t('پوسته ظاهری متعادل', 'Balanced Appearance'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<ThemeMode>(
                        groupValue: settings.themeMode,
                        children: {
                          ThemeMode.system: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(l10n.t('سیستم', 'System')),
                          ),
                          ThemeMode.light: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(l10n.t('روشن ملایم', 'Warm Light')),
                          ),
                          ThemeMode.dark: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(l10n.t('تاریک نرم', 'Soft Dark')),
                          ),
                        },
                        onValueChanged: (v) {
                          if (v != null) settingsCtrl.setThemeMode(v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Subject Categories Manager
              AppleGroupedSection(
                header: l10n.categoriesTitle,
                children: [
                  ...planningCtrl.categories.map(
                    (cat) => ListTile(
                      dense: true,
                      leading: Icon(
                        PlanUiHelpers.categoryIcon(cat.iconKey),
                        color: Color(cat.colorHex),
                        size: 20,
                      ),
                      title: Text(cat.localizedName(l10n.lang)),
                      trailing: cat.isDefault
                          ? null
                          : IconButton(
                              icon: const Icon(
                                CupertinoIcons.trash,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              onPressed: () =>
                                  planningCtrl.deleteCategory(cat.id),
                            ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      CupertinoIcons.plus_circle_fill,
                      color: AppTheme.accent(b),
                      size: 20,
                    ),
                    title: Text(
                      l10n.addCategory,
                      style: TextStyle(
                        color: AppTheme.accent(b),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _showAddCategoryDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Security (Hashed PIN Lock)
              AppleGroupedSection(
                header: l10n.securitySection,
                footer: l10n.pinLockSubtitle,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.lock_shield_fill,
                              size: 20,
                              color: AppTheme.accent(b),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l10n.pinLockEnable,
                              style: TextStyle(
                                fontSize: 15,
                                color: AppTheme.primaryText(b),
                              ),
                            ),
                          ],
                        ),
                        CupertinoSwitch(
                          value: securityCtrl.isPinEnabled,
                          onChanged: (v) => _handlePinToggle(context, v),
                        ),
                      ],
                    ),
                  ),
                  if (securityCtrl.isPinEnabled)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        CupertinoIcons.lock_fill,
                        size: 18,
                        color: AppTheme.accent(b),
                      ),
                      title: Text(l10n.t('قفل فوری برنامه', 'Lock App Now')),
                      onTap: securityCtrl.lock,
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Local Backup & Restore
              AppleGroupedSection(
                header: l10n.backupSection,
                footer: l10n.backupHint,
                children: [
                  ListTile(
                    dense: true,
                    leading: Icon(
                      CupertinoIcons.cloud_download,
                      size: 20,
                      color: AppTheme.accent(b),
                    ),
                    title: Text(l10n.exportBackup),
                    trailing: Icon(
                      l10n.isPersian
                          ? CupertinoIcons.chevron_back
                          : CupertinoIcons.chevron_forward,
                      size: 16,
                      color: AppTheme.secondaryText(b),
                    ),
                    onTap: () => _handleExportBackup(context),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      CupertinoIcons.cloud_upload,
                      size: 20,
                      color: AppTheme.accent(b),
                    ),
                    title: Text(l10n.importBackup),
                    trailing: Icon(
                      l10n.isPersian
                          ? CupertinoIcons.chevron_back
                          : CupertinoIcons.chevron_forward,
                      size: 16,
                      color: AppTheme.secondaryText(b),
                    ),
                    onTap: () => _handleImportBackup(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Offline AI & iPhone PWA Info
              AppleGroupedSection(
                header: l10n.t('ماژول هوش مصنوعی و نصب آیفون', 'Modular AI & iPhone PWA'),
                children: [
                  ListTile(
                    dense: true,
                    leading: Icon(
                      CupertinoIcons.sparkles,
                      size: 20,
                      color: AppTheme.accent(b),
                    ),
                    title: Text(l10n.aiTabLabel),
                    subtitle: Text(
                      l10n.t(
                        'موتور آفلاین سریع و مستقل فعال است (آماده اتصال به مدل اختصاصی در آینده)',
                        'Fast decoupled offline engine active (ready for custom model swap)',
                      ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      CupertinoIcons.device_phone_portrait,
                      size: 20,
                      color: AppTheme.accent(b),
                    ),
                    title: Text(
                      l10n.t(
                        'نصب روی آیفون XS (PWA)',
                        'Install on iPhone XS (PWA)',
                      ),
                    ),
                    subtitle: Text(
                      l10n.t(
                        'در Safari روی Share بزنید و Add to Home Screen را انتخاب کنید.',
                        'In iOS Safari, tap Share -> Add to Home Screen.',
                      ),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
