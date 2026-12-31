import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/widgets/apple_grouped_section.dart';
import 'package:pmpp/app/widgets/apple_plan_tile.dart';
import 'package:pmpp/app/widgets/plan_ui_helpers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/analytics/domain/analytics_service.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:provider/provider.dart';

/// Apple-styled Short-Term & Long-Term Dashboard featuring KPI tiles,
/// Monthly & Yearly Performance Analytics, category breakdown, and goal trees.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onAddPlan,
    required this.onEditPlan,
  });

  final void Function({PlanHorizon horizon, String? parentId}) onAddPlan;
  final ValueChanged<PlanItem> onEditPlan;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  PlanHorizon _selectedHorizon = PlanHorizon.shortTerm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final controller = context.watch<PlanningController>();
    final summary = controller.dashboardSummary;
    final report = controller.buildPerformanceReport(l10n.lang);
    final goals = controller.plansByHorizon(_selectedHorizon);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverNavigationBar(
          heroTag: 'nav_dashboard',
          transitionBetweenRoutes: false,
          largeTitle: Text(
            l10n.tabDashboard,
            style: TextStyle(color: AppTheme.primaryText(b)),
          ),
          backgroundColor: AppTheme.background(b).withValues(alpha: 0.88),
          border: Border(
            bottom: BorderSide(color: AppTheme.hairline(b), width: 0.5),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => widget.onAddPlan(horizon: _selectedHorizon),
            child: Icon(
              CupertinoIcons.plus_circle_fill,
              size: 26,
              color: AppTheme.accent(b),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // KPI summary row
              Row(
                children: [
                  Expanded(
                    child: _KpiTile(
                      label: l10n.t('اهداف فعال', 'Active Goals'),
                      value: AppDateFormatter.localizeDigits(
                        '${summary.activeGoalCount}',
                        l10n.lang,
                      ),
                      color: AppTheme.accent(b),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _KpiTile(
                      label: l10n.t('در حال اجرا', 'In Progress'),
                      value: AppDateFormatter.localizeDigits(
                        '${summary.inProgressCount}',
                        l10n.lang,
                      ),
                      color: AppTheme.statusInProgress,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _KpiTile(
                      label: l10n.t('میانگین پیشرفت', 'Avg Progress'),
                      value: AppDateFormatter.localizeDigits(
                        '${summary.averageProgress}%',
                        l10n.lang,
                      ),
                      color: AppTheme.statusDone,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              _PerformanceAnalyticsCard(report: report),

              if (summary.categoryProgress.isNotEmpty) ...[
                const SizedBox(height: 16),
                AppleGroupedSection(
                  header: l10n.t(
                    'پیشرفت اهداف به تفکیک دسته‌بندی',
                    'Progress by Category',
                  ),
                  children: summary.categoryProgress.entries.map((entry) {
                    final cat = controller.findCategoryById(entry.key);
                    final label = cat?.localizedName(l10n.lang) ??
                        l10n.t('سایر', 'Other');
                    final color = cat != null
                        ? Color(cat.colorHex)
                        : AppTheme.secondaryText(b);
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (cat != null) ...[
                                Icon(
                                  PlanUiHelpers.categoryIcon(cat.iconKey),
                                  size: 14,
                                  color: color,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryText(b),
                                  ),
                                ),
                              ),
                              Text(
                                AppDateFormatter.localizeDigits(
                                  '${entry.value}%',
                                  l10n.lang,
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: entry.value / 100,
                              minHeight: 5,
                              backgroundColor: AppTheme.hairline(b),
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<PlanHorizon>(
                  groupValue: _selectedHorizon,
                  children: {
                    PlanHorizon.shortTerm: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(l10n.horizonShortTerm),
                    ),
                    PlanHorizon.longTerm: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(l10n.horizonLongTerm),
                    ),
                  },
                  onValueChanged: (v) {
                    if (v != null) setState(() => _selectedHorizon = v);
                  },
                ),
              ),
              const SizedBox(height: 14),

              if (goals.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 38),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.flag,
                        size: 46,
                        color: AppTheme.accent(b).withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _selectedHorizon == PlanHorizon.shortTerm
                            ? l10n.t(
                                'هنوز برنامه کوتاه‌مدتی ثبت نشده است',
                                'No short-term plans yet',
                              )
                            : l10n.t(
                                'هنوز هدف بلندمدتی ثبت نشده است',
                                'No long-term goals yet',
                              ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryText(b),
                        ),
                      ),
                      const SizedBox(height: 10),
                      CupertinoButton.filled(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        onPressed: () =>
                            widget.onAddPlan(horizon: _selectedHorizon),
                        child: Text(l10n.t('افزودن هدف', 'Add Goal')),
                      ),
                    ],
                  ),
                )
              else
                ...goals.map((goal) {
                  final children = controller.childrenOf(goal.id);
                  final rollup = controller.rolledUpProgress(goal);
                  final childHorizon = _selectedHorizon == PlanHorizon.longTerm
                      ? PlanHorizon.shortTerm
                      : PlanHorizon.daily;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ApplePlanTile(
                          item: goal,
                          category:
                              controller.findCategoryById(goal.categoryId),
                          parentTitle:
                              controller.findPlanById(goal.parentId)?.title,
                          onToggleDone: () => controller.toggleDoneQuick(goal),
                          onChangeStatus: (s) =>
                              controller.changeStatus(goal, s),
                          onToggleSubTask: (subId) =>
                              controller.toggleSubTask(goal, subId),
                          onStepProgress: (pct) =>
                              controller.updateProgressQuick(goal, pct),
                          onEdit: () => widget.onEditPlan(goal),
                          onDelete: () => controller.deletePlan(goal.id),
                        ),
                        if (children.isNotEmpty || !goal.isTerminal) ...[
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 14),
                            child: AppleGroupedSection(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        AppDateFormatter.localizeDigits(
                                          l10n.t(
                                            'برنامه‌های متصل (${children.length}) • پیشرفت کلی $rollup%',
                                            'Linked (${children.length}) • Rollup $rollup%',
                                          ),
                                          l10n.lang,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.secondaryText(b),
                                        ),
                                      ),
                                      CupertinoButton(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(24, 24),
                                        onPressed: () => widget.onAddPlan(
                                          horizon: childHorizon,
                                          parentId: goal.id,
                                        ),
                                        child: Text(
                                          l10n.t('+ افزودن زیربرنامه', '+ Add linked'),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...children.map(
                                  (child) => InkWell(
                                    onTap: () => widget.onEditPlan(child),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () => controller
                                                .toggleDoneQuick(child),
                                            child: Icon(
                                              PlanUiHelpers.statusIcon(
                                                child.status,
                                              ),
                                              size: 18,
                                              color: AppTheme.statusColor(
                                                child.status,
                                                b,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              child.title,
                                              style: TextStyle(
                                                fontSize: 13,
                                                decoration: child.isTerminal
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                color: child.isTerminal
                                                    ? AppTheme.secondaryText(b)
                                                    : AppTheme.primaryText(b),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ]),
          ),
        ),
      ],
    );
  }
}

class _PerformanceAnalyticsCard extends StatelessWidget {
  const _PerformanceAnalyticsCard({required this.report});

  final PerformanceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final accent = AppTheme.accent(b);
    final maxCount = report.monthlyBuckets.fold<int>(
      1,
      (prev, item) => math.max(prev, item.completedCount),
    );

    return AppleGroupedSection(
      header: l10n.t(
        'عملکرد ماهانه و سالانه (${report.yearLabel})',
        'Monthly & Yearly Performance (${report.yearLabel})',
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Row(
            children: [
              Expanded(
                child: _AnalyticsStat(
                  label: l10n.t('تکمیل این ماه', 'This Month'),
                  value: AppDateFormatter.localizeDigits(
                    '${report.currentMonthCount}',
                    l10n.lang,
                  ),
                  color: accent,
                ),
              ),
              Expanded(
                child: _AnalyticsStat(
                  label: l10n.t('کل امسال', 'This Year'),
                  value: AppDateFormatter.localizeDigits(
                    '${report.currentYearCount}',
                    l10n.lang,
                  ),
                  color: AppTheme.statusDone,
                ),
              ),
              Expanded(
                child: _AnalyticsStat(
                  label: l10n.t('نرخ تکمیل', 'Completion Rate'),
                  value: AppDateFormatter.localizeDigits(
                    '${report.yearlyCompletionRate}%',
                    l10n.lang,
                  ),
                  color: AppTheme.statusInProgress,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 14),
          child: SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: report.monthlyBuckets.map((bucket) {
                final ratio = bucket.completedCount / maxCount;
                final barHeight =
                    bucket.completedCount == 0 ? 4.0 : (ratio * 52.0).clamp(8.0, 52.0);
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (bucket.completedCount > 0)
                        Text(
                          AppDateFormatter.localizeDigits(
                            '${bucket.completedCount}',
                            l10n.lang,
                          ),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryText(b),
                          ),
                        ),
                      const SizedBox(height: 2),
                      Container(
                        width: 12,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: bucket.completedCount > 0
                              ? accent
                              : AppTheme.hairline(b),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        bucket.label,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.secondaryText(b),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsStat extends StatelessWidget {
  const _AnalyticsStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.secondaryText(b),
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface(b),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.hairline(b), width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.secondaryText(b),
            ),
          ),
        ],
      ),
    );
  }
}
