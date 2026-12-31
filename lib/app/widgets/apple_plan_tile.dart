import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/widgets/plan_ui_helpers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/data/ics_exporter.dart';
import 'package:pmpp/modules/reminder/domain/ics_generator.dart';

/// Apple Reminders-inspired plan card with fast 1-tap status updates,
/// `-10% / +10%` progress nudges, inline subtasks, priority badge, and `.ics` export.
class ApplePlanTile extends StatelessWidget {
  const ApplePlanTile({
    super.key,
    required this.item,
    this.category,
    this.parentTitle,
    this.showHorizonBadge = false,
    required this.onToggleDone,
    required this.onChangeStatus,
    required this.onToggleSubTask,
    this.onStepProgress,
    this.onDeferTomorrow,
    required this.onEdit,
    required this.onDelete,
  });

  final PlanItem item;
  final PlanCategory? category;
  final String? parentTitle;
  final bool showHorizonBadge;
  final VoidCallback onToggleDone;
  final ValueChanged<PlanStatus> onChangeStatus;
  final ValueChanged<String> onToggleSubTask;
  final ValueChanged<int>? onStepProgress;
  final VoidCallback? onDeferTomorrow;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Future<void> _showAppleActionSheet(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final hasCalendarDate =
        (item.reminderAt ?? item.followUpAt ?? item.targetDate) != null;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetCtx) => CupertinoActionSheet(
        title: Text(item.title),
        message: Text(
          '${PlanUiHelpers.statusLabel(item.status, l10n)} • ${PlanUiHelpers.horizonLabel(item.horizon, l10n)}',
        ),
        actions: [
          ...PlanStatus.values.map(
            (status) => CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetCtx).pop();
                onChangeStatus(status);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PlanUiHelpers.statusIcon(status),
                    size: 18,
                    color: AppTheme.statusColor(
                      status,
                      Theme.of(context).brightness,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(PlanUiHelpers.statusLabel(status, l10n)),
                ],
              ),
            ),
          ),
          if (onDeferTomorrow != null && !item.isTerminal)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetCtx).pop();
                onDeferTomorrow!();
              },
              child: Text(l10n.t('انتقال به فردا', 'Move to Tomorrow')),
            ),
          if (kIsWeb &&
              !item.isTerminal &&
              (item.reminderAt != null ||
                  item.followUpAt != null ||
                  item.targetDate != null))
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(sheetCtx).pop();
                final ics = IcsGenerator.buildForPlan(item);
                if (ics != null) {
                  await exportIcsFile(
                    filename: 'pmp-alarm-${item.id.substring(0, 6)}.ics',
                    content: ics,
                  );
                }
              },
              child: Text(
                l10n.t('افزودن آلارم به تقویم آیفون (.ics)', 'Add to Calendar (.ics)'),
              ),
            ),
          if (hasCalendarDate)
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(sheetCtx).pop();
                final ics = IcsGenerator.buildForPlan(item);
                if (ics != null) {
                  await exportIcsFile(
                    filename: 'pmpp-${item.id.substring(0, 6)}.ics',
                    content: ics,
                  );
                }
              },
              child: Text(
                l10n.t(
                  'افزودن یادآور به تقویم آیفون (.ics)',
                  'Add to iPhone Calendar (.ics)',
                ),
              ),
            ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(sheetCtx).pop();
              onEdit();
            },
            child: Text(l10n.edit),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(sheetCtx).pop();
              onDelete();
            },
            child: Text(l10n.delete),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheetCtx).pop(),
          child: Text(l10n.cancel),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final statusColor = AppTheme.statusColor(item.status, b);
    final primaryText = AppTheme.primaryText(b);
    final secondaryText = AppTheme.secondaryText(b);
    final progress = item.effectiveProgress;
    final showProgress =
        item.status == PlanStatus.inProgress || item.subtasks.isNotEmpty || progress > 0;
    final canStepProgress =
        onStepProgress != null && item.subtasks.isEmpty && !item.isTerminal;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(b),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.priority == PlanPriority.high && !item.isTerminal
              ? PlanUiHelpers.priorityColor(PlanPriority.high, b)
                  .withValues(alpha: 0.45)
              : AppTheme.hairline(b),
          width: item.priority == PlanPriority.high && !item.isTerminal ? 1 : 0.6,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onEdit,
          onLongPress: () => _showAppleActionSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: onToggleDone,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12, top: 1),
                        child: Icon(
                          PlanUiHelpers.statusIcon(item.status),
                          color: statusColor,
                          size: 24,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              decoration: item.isTerminal
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: item.isTerminal
                                  ? secondaryText.withValues(alpha: 0.7)
                                  : primaryText,
                            ),
                          ),
                          if (parentTitle != null) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.link,
                                  size: 12,
                                  color: AppTheme.accent(b),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    parentTitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.accent(b),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(28, 28),
                      onPressed: () => _showAppleActionSheet(context),
                      child: Icon(
                        CupertinoIcons.ellipsis_circle,
                        size: 20,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),

                if (item.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: secondaryText),
                  ),
                ],

                if (item.isWaiting &&
                    (item.waitingFor != null || item.followUpAt != null)) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.statusWaiting.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.hourglass,
                          size: 13,
                          color: AppTheme.statusWaiting,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            [
                              if (item.waitingFor != null) item.waitingFor!,
                              if (item.followUpAt != null)
                                AppDateFormatter.formatShortDate(
                                  item.followUpAt!,
                                  l10n.lang,
                                ),
                            ].join(' • '),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.statusWaiting,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (item.subtasks.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...item.subtasks.map(
                    (sub) => GestureDetector(
                      onTap: () => onToggleSubTask(sub.id),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              sub.isDone
                                  ? CupertinoIcons.checkmark_alt_circle_fill
                                  : CupertinoIcons.circle,
                              size: 18,
                              color: sub.isDone
                                  ? AppTheme.statusDone
                                  : secondaryText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sub.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: sub.isDone ? secondaryText : primaryText,
                                  decoration: sub.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                if (showProgress && !item.isCancelled) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (canStepProgress) ...[
                        _MiniProgressBtn(
                          label: '-10%',
                          onTap: () => onStepProgress!(progress - 10),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress / 100,
                            minHeight: 5,
                            backgroundColor: AppTheme.hairline(b),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(statusColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppDateFormatter.localizeDigits('$progress%', l10n.lang),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: secondaryText,
                        ),
                      ),
                      if (canStepProgress) ...[
                        const SizedBox(width: 6),
                        _MiniProgressBtn(
                          label: '+10%',
                          onTap: () => onStepProgress!(progress + 10),
                        ),
                      ],
                    ],
                  ),
                ],

                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    // Tapping the status badge opens the quick status ActionSheet
                    GestureDetector(
                      onTap: () => _showAppleActionSheet(context),
                      child: _AppleMetaBadge(
                        icon: CupertinoIcons.chevron_down,
                        label: PlanUiHelpers.statusLabel(item.status, l10n),
                        color: statusColor,
                      ),
                    ),
                    if (item.priority != PlanPriority.medium && !item.isTerminal)
                      _AppleMetaBadge(
                        icon: PlanUiHelpers.priorityIcon(item.priority),
                        label: PlanUiHelpers.priorityLabel(item.priority, l10n),
                        color: PlanUiHelpers.priorityColor(item.priority, b),
                      ),
                    if (showHorizonBadge && item.horizon != PlanHorizon.daily)
                      _AppleMetaBadge(
                        icon: CupertinoIcons.flag_fill,
                        label: PlanUiHelpers.horizonLabel(item.horizon, l10n),
                        color: AppTheme.accent(b),
                      ),
                    if (category != null)
                      _AppleMetaBadge(
                        icon: PlanUiHelpers.categoryIcon(category!.iconKey),
                        label: category!.localizedName(l10n.lang),
                        color: Color(category!.colorHex),
                      ),
                    if (item.targetDate != null)
                      _AppleMetaBadge(
                        icon: CupertinoIcons.calendar,
                        label: AppDateFormatter.formatShortDate(
                          item.targetDate!,
                          l10n.lang,
                        ),
                        color: secondaryText,
                      ),
                    if (item.reminderAt != null && !item.isTerminal)
                      _AppleMetaBadge(
                        icon: CupertinoIcons.bell_fill,
                        label: AppDateFormatter.formatDateTime(
                          item.reminderAt!,
                          l10n.lang,
                        ),
                        color: AppTheme.statusWaiting,
                      ),
                    if (item.recurrence != PlanRecurrence.none)
                      _AppleMetaBadge(
                        icon: CupertinoIcons.repeat,
                        label: PlanUiHelpers.recurrenceLabel(
                          item.recurrence,
                          l10n,
                        ),
                        color: AppTheme.statusInProgress,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniProgressBtn extends StatelessWidget {
  const _MiniProgressBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.accent(b).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppTheme.accent(b),
          ),
        ),
      ),
    );
  }
}

class _AppleMetaBadge extends StatelessWidget {
  const _AppleMetaBadge({
    this.icon,
    required this.label,
    required this.color,
  });

  final IconData? icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
