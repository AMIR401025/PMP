import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/l10n_calendar/calendar_grid_service.dart';
import 'package:pmpp/core/theme/app_theme.dart';

/// Custom Apple-styled calendar picker rendering 100% Jalali (Shamsi) in `'fa'`
/// and 100% Gregorian in `'en'`, with zero reliance on Material's Gregorian-only dialog.
class AppleDatePickerSheet extends StatefulWidget {
  const AppleDatePickerSheet({
    super.key,
    required this.initialDate,
    this.includeTime = false,
  });

  final DateTime initialDate;
  final bool includeTime;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    bool includeTime = false,
  }) {
    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppleDatePickerSheet(
        initialDate: initialDate,
        includeTime: includeTime,
      ),
    );
  }

  @override
  State<AppleDatePickerSheet> createState() => _AppleDatePickerSheetState();
}

class _AppleDatePickerSheetState extends State<AppleDatePickerSheet> {
  late DateTime _anchorMonth;
  late DateTime _selectedDate;
  late int _hour;
  late int _minute;

  @override
  void initState() {
    super.initState();
    final local = widget.initialDate.toLocal();
    _selectedDate = DateTime(local.year, local.month, local.day);
    _anchorMonth = _selectedDate;
    _hour = local.hour;
    _minute = local.minute;
  }

  void _selectQuickDay(int offsetDays) {
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, now.day)
        .add(Duration(days: offsetDays));
    setState(() {
      _selectedDate = target;
      _anchorMonth = target;
    });
  }

  void _confirm() {
    final result = widget.includeTime
        ? DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            _hour,
            _minute,
          )
        : _selectedDate;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final accent = AppTheme.accent(b);
    final grid = CalendarGridService.buildMonthGrid(
      anchorDate: _anchorMonth,
      lang: l10n.lang,
    );

    final totalSlots = grid.leadingEmptyCells + grid.days.length;
    final rowCount = (totalSlots / 7).ceil();

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(b),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.hairline(b),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
              Text(
                AppDateFormatter.formatFullDate(_selectedDate, l10n.lang),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: AppTheme.primaryText(b),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _confirm,
                child: Text(
                  l10n.save,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Quick Apple-style pills
          Wrap(
            spacing: 8,
            children: [
              _QuickPill(
                label: l10n.todayShortcut,
                onTap: () => _selectQuickDay(0),
              ),
              _QuickPill(
                label: l10n.tomorrowShortcut,
                onTap: () => _selectQuickDay(1),
              ),
              _QuickPill(
                label: l10n.nextWeekShortcut,
                onTap: () => _selectQuickDay(7),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Month navigation bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _anchorMonth = CalendarGridService.shiftMonth(
                    anchorDate: _anchorMonth,
                    deltaMonths: -1,
                    lang: l10n.lang,
                  );
                }),
                icon: Icon(
                  l10n.isPersian
                      ? CupertinoIcons.chevron_right
                      : CupertinoIcons.chevron_left,
                  size: 20,
                  color: accent,
                ),
              ),
              Text(
                grid.headerTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryText(b),
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _anchorMonth = CalendarGridService.shiftMonth(
                    anchorDate: _anchorMonth,
                    deltaMonths: 1,
                    lang: l10n.lang,
                  );
                }),
                icon: Icon(
                  l10n.isPersian
                      ? CupertinoIcons.chevron_left
                      : CupertinoIcons.chevron_right,
                  size: 20,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Weekday header row
          Row(
            children: grid.weekdayHeaders
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryText(b),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),

          // Calendar days grid
          for (var row = 0; row < rowCount; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: List.generate(7, (col) {
                  final idx = row * 7 + col;
                  final dayIdx = idx - grid.leadingEmptyCells;
                  if (dayIdx < 0 || dayIdx >= grid.days.length) {
                    return const Expanded(child: SizedBox(height: 38));
                  }
                  final cell = grid.days[dayIdx];
                  final isSelected = AppDateFormatter.isSameLocalDay(
                    cell.date,
                    _selectedDate,
                  );
                  final isToday = AppDateFormatter.isSameLocalDay(
                    cell.date,
                    DateTime.now(),
                  );

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedDate = cell.date),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? accent
                              : (isToday
                                  ? accent.withValues(alpha: 0.14)
                                  : Colors.transparent),
                        ),
                        child: Text(
                          cell.displayNumber,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isToday ? accent : AppTheme.primaryText(b)),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

          if (widget.includeTime) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: DateTime(2026, 1, 1, _hour, _minute),
                onDateTimeChanged: (dt) {
                  _hour = dt.hour;
                  _minute = dt.minute;
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final accent = AppTheme.accent(b);
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
      ),
      backgroundColor: accent.withValues(alpha: 0.1),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: onTap,
    );
  }
}
