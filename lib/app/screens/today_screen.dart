import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/widgets/apple_grouped_section.dart';
import 'package:pmpp/app/widgets/apple_plan_tile.dart';
import 'package:pmpp/app/widgets/plan_ui_helpers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:provider/provider.dart';

/// Apple HIG "Today" screen with collapsing Large Title bar, full Shamsi /
/// Gregorian date summary, category filter pills, smart rollover, and alerts.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.onAddPressed,
    required this.onEditPlan,
  });

  final VoidCallback onAddPressed;
  final ValueChanged<PlanItem> onEditPlan;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final controller = context.watch<PlanningController>();

    final allToday = controller.todayPlans;
    final filteredToday = _selectedCategoryId == null
        ? allToday
        : allToday.where((p) => p.categoryId == _selectedCategoryId).toList();

    final rollover = controller.rolloverCandidates;
    final alerts = controller.dueAlerts;
    final doneCount = allToday.where((p) => p.isCompleted).length;
    final activeCount = allToday.where((p) => !p.isCancelled).length;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverNavigationBar(
          heroTag: 'nav_today',
          transitionBetweenRoutes: false,
          largeTitle: Text(
            l10n.tabToday,
            style: TextStyle(color: AppTheme.primaryText(b)),
          ),
          backgroundColor: AppTheme.background(b).withValues(alpha: 0.88),
          border: Border(
            bottom: BorderSide(color: AppTheme.hairline(b), width: 0.5),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: widget.onAddPressed,
            child: Icon(
              CupertinoIcons.plus_circle_fill,
              size: 26,
              color: AppTheme.accent(b),
            ),
          ),
        ),
        if (controller.isLoading)
          const SliverFillRemaining(
            child: Center(child: CupertinoActivityIndicator()),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Date + circular progress card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface(b),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.hairline(b), width: 0.6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppDateFormatter.formatFullDate(
                                controller.now,
                                l10n.lang,
                              ),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryText(b),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppDateFormatter.localizeDigits(
                                l10n.t(
                                  '$doneCount از $activeCount برنامه امروز انجام شد',
                                  '$doneCount of $activeCount plans completed today',
                                ),
                                l10n.lang,
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.secondaryText(b),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                          value: activeCount == 0 ? 0 : doneCount / activeCount,
                          strokeWidth: 4.5,
                          backgroundColor: AppTheme.hairline(b),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.accent(b),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (alerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.statusWaiting.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.statusWaiting.withValues(alpha: 0.35),
                        width: 0.6,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.bell_fill,
                          size: 18,
                          color: AppTheme.statusWaiting,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppDateFormatter.localizeDigits(
                              l10n.t(
                                '${alerts.length} یادآور یا پیگیریِ منتظر پاسخ موعدش رسیده است',
                                '${alerts.length} reminder or follow-up alert(s) due',
                              ),
                              l10n.lang,
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryText(b),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (rollover.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AppleGroupedSection(
                    header: l10n.t(
                      'کارهای ناتمام روزهای قبل',
                      'Unfinished from previous days',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppDateFormatter.localizeDigits(
                                l10n.t(
                                  '${rollover.length} مورد باقی‌مانده',
                                  '${rollover.length} pending item(s)',
                                ),
                                l10n.lang,
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.secondaryText(b),
                              ),
                            ),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: controller.rolloverAllToToday,
                              child: Text(
                                l10n.t('انتقال همه به امروز', 'Move all to today'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...rollover.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppTheme.primaryText(b),
                                  ),
                                ),
                              ),
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(24, 24),
                                onPressed: () =>
                                    controller.rolloverItemToToday(item),
                                child: Text(
                                  l10n.t('به امروز', 'Today'),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(24, 24),
                                onPressed: () => controller.changeStatus(
                                  item,
                                  PlanStatus.cancelled,
                                ),
                                child: Icon(
                                  CupertinoIcons.xmark_circle,
                                  size: 18,
                                  color: AppTheme.secondaryText(b),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // Horizontal category filter pills
                const SizedBox(height: 14),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryFilterPill(
                        label: l10n.allCategories,
                        color: AppTheme.accent(b),
                        selected: _selectedCategoryId == null,
                        onTap: () => setState(() => _selectedCategoryId = null),
                      ),
                      ...controller.categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: _CategoryFilterPill(
                            icon: PlanUiHelpers.categoryIcon(cat.iconKey),
                            label: cat.localizedName(l10n.lang),
                            color: Color(cat.colorHex),
                            selected: _selectedCategoryId == cat.id,
                            onTap: () =>
                                setState(() => _selectedCategoryId = cat.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                if (filteredToday.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 42),
                    child: Column(
                      children: [
                        Icon(
                          CupertinoIcons.checkmark_seal,
                          size: 48,
                          color: AppTheme.accent(b).withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.t(
                            'برنامه‌ای در این نما نیست',
                            'Nothing scheduled here yet',
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryText(b),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.t(
                            'با دکمه + در بالا یا پایین صفحه برنامه یا جمله هوشمند اضافه کن.',
                            'Tap + to add manually or convert a sentence with AI.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.secondaryText(b),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filteredToday.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ApplePlanTile(
                        item: item,
                        category: controller.findCategoryById(item.categoryId),
                        parentTitle:
                            controller.findPlanById(item.parentId)?.title,
                        onToggleDone: () => controller.toggleDoneQuick(item),
                        onChangeStatus: (s) => controller.changeStatus(item, s),
                        onToggleSubTask: (subId) =>
                            controller.toggleSubTask(item, subId),
                        onEdit: () => widget.onEditPlan(item),
                        onDelete: () => controller.deletePlan(item.id),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
      ],
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  const _CategoryFilterPill({
    this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : AppTheme.surface(b),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : AppTheme.hairline(b),
            width: 0.6,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected ? Colors.white : color,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppTheme.primaryText(b),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
