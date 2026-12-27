import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/widgets/apple_plan_tile.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/data/ics_exporter.dart';
import 'package:pmpp/modules/reminder/domain/ics_generator.dart';
import 'package:provider/provider.dart';

/// Apple HIG screen dedicated to plans waiting on someone else's reply.
class WaitingScreen extends StatelessWidget {
  const WaitingScreen({
    super.key,
    required this.onEditPlan,
  });

  final ValueChanged<PlanItem> onEditPlan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final controller = context.watch<PlanningController>();
    final items = controller.waitingPlans;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverNavigationBar(
          heroTag: 'nav_waiting',
          transitionBetweenRoutes: false,
          largeTitle: Text(
            l10n.tabWaiting,
            style: TextStyle(color: AppTheme.primaryText(b)),
          ),
          backgroundColor: AppTheme.background(b).withValues(alpha: 0.88),
          border: Border(
            bottom: BorderSide(color: AppTheme.hairline(b), width: 0.5),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    CupertinoIcons.hourglass,
                    size: 50,
                    color: AppTheme.statusWaiting.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t(
                      'هیچ کاری در انتظار پاسخ نیست',
                      'Nothing waiting on others',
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
                      'کارهایی که منتظر جواب اطرافیان یا مسئول هستند اینجا جمع می‌شوند تا پیگیریشان یادت نرود.',
                      'Delegated or blocked plans collect here with follow-up dates so nothing slips.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.secondaryText(b),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = items[index];
                  final isDue = item.isFollowUpDue(controller.now);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isDue)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  CupertinoIcons.exclamationmark_circle_fill,
                                  size: 15,
                                  color: AppTheme.statusWaiting,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.t(
                                    'موعد پیگیری رسیده (${AppDateFormatter.formatShortDate(item.followUpAt!, l10n.lang)})',
                                    'Follow-up due (${AppDateFormatter.formatShortDate(item.followUpAt!, l10n.lang)})',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.statusWaiting,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ApplePlanTile(
                          item: item,
                          category:
                              controller.findCategoryById(item.categoryId),
                          parentTitle:
                              controller.findPlanById(item.parentId)?.title,
                          onToggleDone: () => controller.toggleDoneQuick(item),
                          onChangeStatus: (s) =>
                              controller.changeStatus(item, s),
                          onToggleSubTask: (subId) =>
                              controller.toggleSubTask(item, subId),
                          onEdit: () => onEditPlan(item),
                          onDelete: () => controller.deletePlan(item.id),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(24, 28),
                              onPressed: () async {
                                final ics = IcsGenerator.buildForPlan(item);
                                if (ics != null) {
                                  await exportIcsFile(
                                    filename:
                                        'pmpp-followup-${item.id.substring(0, 6)}.ics',
                                    content: ics,
                                  );
                                }
                              },
                              child: Text(
                                l10n.t('آلارم تقویم (.ics)', 'Calendar (.ics)'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(24, 28),
                              onPressed: () => controller.changeStatus(
                                item,
                                PlanStatus.inProgress,
                              ),
                              child: Text(
                                l10n.t('ادامه کار', 'Resume'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(24, 28),
                              onPressed: () => controller.changeStatus(
                                item,
                                PlanStatus.done,
                              ),
                              child: Text(
                                l10n.statusDone,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.statusDone,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
                childCount: items.length,
              ),
            ),
          ),
      ],
    );
  }
}
