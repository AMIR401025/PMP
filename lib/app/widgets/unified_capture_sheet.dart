import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/app/widgets/apple_date_picker_sheet.dart';
import 'package:pmpp/app/widgets/apple_grouped_section.dart';
import 'package:pmpp/app/widgets/plan_ui_helpers.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/entities/sub_task.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

/// Unified Apple iOS Modal Sheet providing both:
/// - Tab 0: Dedicated Offline AI Sentence-to-Plan Preview -> Confirm
/// - Tab 1: Standard Plan Form with priority, 100% Jalali Date Picker, and keyboard-safe scroll
class UnifiedCaptureSheet extends StatefulWidget {
  const UnifiedCaptureSheet({
    super.key,
    this.existing,
    this.initialHorizon = PlanHorizon.daily,
    this.initialParentId,
    this.initialTargetDate,
    this.startInAiTab = true,
  });

  final PlanItem? existing;
  final PlanHorizon initialHorizon;
  final String? initialParentId;
  final DateTime? initialTargetDate;
  final bool startInAiTab;

  static Future<void> show(
    BuildContext context, {
    PlanItem? existing,
    PlanHorizon initialHorizon = PlanHorizon.daily,
    String? initialParentId,
    DateTime? initialTargetDate,
    bool startInAiTab = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      builder: (_) => UnifiedCaptureSheet(
        existing: existing,
        initialHorizon: initialHorizon,
        initialParentId: initialParentId,
        initialTargetDate: initialTargetDate,
        startInAiTab: existing == null ? startInAiTab : false,
      ),
    );
  }

  @override
  State<UnifiedCaptureSheet> createState() => _UnifiedCaptureSheetState();
}

class _UnifiedCaptureSheetState extends State<UnifiedCaptureSheet> {
  final _uuid = const Uuid();
  late int _activeTab; // 0 = AI, 1 = Standard Form

  final _aiInputController = TextEditingController();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _waitingForController;
  late final TextEditingController _subtaskController;

  final _aiFocus = FocusNode();
  final _titleFocus = FocusNode();
  final _notesFocus = FocusNode();
  final _waitingFocus = FocusNode();
  final _subtaskFocus = FocusNode();

  late PlanHorizon _horizon;
  late PlanStatus _status;
  late PlanPriority _priority;
  late PlanRecurrence _recurrence;
  late int _progress;
  String? _categoryId;
  String? _parentId;
  DateTime? _targetDate;
  DateTime? _reminderAt;
  DateTime? _followUpAt;
  late List<SubTask> _subtasks;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.existing != null ? 1 : (widget.startInAiTab ? 0 : 1);

    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _waitingForController = TextEditingController(text: e?.waitingFor ?? '');
    _subtaskController = TextEditingController();

    _horizon = e?.horizon ?? widget.initialHorizon;
    _status = e?.status ?? PlanStatus.todo;
    _priority = e?.priority ?? PlanPriority.medium;
    _recurrence = e?.recurrence ?? PlanRecurrence.none;
    _progress = e?.progress ?? 0;
    _categoryId = e?.categoryId;
    _parentId = e?.parentId ?? widget.initialParentId;
    _targetDate = e?.targetDate ??
        widget.initialTargetDate ??
        AppDateFormatter.startOfLocalDay(DateTime.now());
    _reminderAt = e?.reminderAt;
    _followUpAt = e?.followUpAt;
    _subtasks = List<SubTask>.from(e?.subtasks ?? const []);

    for (final node in [
      _aiFocus,
      _titleFocus,
      _notesFocus,
      _waitingFocus,
      _subtaskFocus,
    ]) {
      node.addListener(() => _scrollFocusedFieldIntoView(node));
    }
  }

  void _scrollFocusedFieldIntoView(FocusNode node) {
    if (!node.hasFocus) return;
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      final ctx = node.context;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.25,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _aiFocus.dispose();
    _titleFocus.dispose();
    _notesFocus.dispose();
    _waitingFocus.dispose();
    _subtaskFocus.dispose();
    _aiInputController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    _waitingForController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _saveManual() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final planning = context.read<PlanningController>();
    final existing = widget.existing;

    if (existing == null) {
      await planning.createPlan(
        title: title,
        notes: _notesController.text,
        horizon: _horizon,
        categoryId: _categoryId,
        status: _status,
        priority: _priority,
        progress: _progress,
        parentId: _parentId,
        subtasks: _subtasks,
        waitingFor: _waitingForController.text,
        followUpAt: _status == PlanStatus.waiting ? _followUpAt : null,
        targetDate: _targetDate,
        reminderAt: _reminderAt,
        recurrence: _recurrence,
      );
    } else {
      await planning.updatePlan(
        existing.copyWith(
          title: title,
          notes: _notesController.text.trim(),
          horizon: _horizon,
          categoryId: _categoryId,
          clearCategoryId: _categoryId == null,
          status: _status,
          priority: _priority,
          progress: _status == PlanStatus.done ? 100 : _progress,
          parentId: _parentId,
          clearParentId: _parentId == null,
          subtasks: _subtasks,
          waitingFor: _waitingForController.text.trim(),
          clearWaitingFor: _waitingForController.text.trim().isEmpty,
          followUpAt: _status == PlanStatus.waiting ? _followUpAt : null,
          clearFollowUpAt: _status != PlanStatus.waiting || _followUpAt == null,
          targetDate: _targetDate,
          reminderAt: _reminderAt,
          clearReminderAt: _reminderAt == null,
          recurrence: _recurrence,
        ),
      );
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _runAiAnalysis() async {
    final planning = context.read<PlanningController>();
    final ai = context.read<AiDraftController>();
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    await ai.analyze(
      rawText: _aiInputController.text,
      categories: planning.categories,
      localeCode: l10n.lang,
    );
  }

  Future<void> _confirmAiDrafts() async {
    final ai = context.read<AiDraftController>();
    final planning = context.read<PlanningController>();
    await planning.confirmAiDrafts(ai.drafts);
    ai.clear();
    if (mounted) Navigator.of(context).pop();
  }

  void _addSubtask() {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(SubTask(id: _uuid.v4(), title: text));
      _subtaskController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final planning = context.watch<PlanningController>();
    final ai = context.watch<AiDraftController>();
    final effectiveCategoryId = _categoryId ??
        (planning.categories.isNotEmpty ? planning.categories.first.id : null);
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final maxSheetHeight = (media.size.height - keyboardInset) * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        key: const Key('capture_sheet_surface'),
        constraints: BoxConstraints(
          maxHeight: maxSheetHeight.clamp(280.0, media.size.height * 0.88),
        ),
        decoration: BoxDecoration(
          color: AppTheme.background(b),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pinned grabber, header, and segmented switch
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.hairline(b),
                        borderRadius: BorderRadius.circular(2),
                      ),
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
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? l10n.t('افزودن برنامه', 'New Plan')
                              : l10n.t('ویرایش برنامه', 'Edit Plan'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryText(b),
                          ),
                        ),
                      ),
                      if (_activeTab == 1)
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: _saveManual,
                          child: Text(
                            l10n.save,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        )
                      else if (ai.drafts.isNotEmpty)
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: _confirmAiDrafts,
                          child: Text(
                            l10n.t('ثبت', 'Add'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                  if (widget.existing == null) ...[
                    const SizedBox(height: 8),
                    CupertinoSlidingSegmentedControl<int>(
                      groupValue: _activeTab,
                      children: {
                        0: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Text(l10n.aiTabLabel),
                        ),
                        1: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Text(l10n.manualTabLabel),
                        ),
                      },
                      onValueChanged: (v) {
                        if (v != null) {
                          FocusScope.of(context).unfocus();
                          setState(() => _activeTab = v);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 0.6, thickness: 0.6, color: AppTheme.hairline(b)),
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
                  16,
                  media.padding.bottom + 24,
                ),
                child: _activeTab == 0
                    ? _buildAiTab(context, l10n, b, planning, ai)
                    : _buildManualTab(
                        context,
                        l10n,
                        b,
                        planning,
                        effectiveCategoryId,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiTab(
    BuildContext context,
    AppLocalizations l10n,
    Brightness b,
    PlanningController planning,
    AiDraftController ai,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(CupertinoIcons.sparkles, size: 18, color: AppTheme.accent(b)),
            const SizedBox(width: 6),
            Text(
              l10n.aiOfflineBadge,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.accent(b),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.aiPreviewNotice,
          style: TextStyle(fontSize: 12, color: AppTheme.secondaryText(b)),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface(b),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.hairline(b), width: 0.6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: TextField(
            controller: _aiInputController,
            focusNode: _aiFocus,
            scrollPadding: const EdgeInsets.only(bottom: 140),
            maxLines: 3,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: l10n.aiInputHint,
              hintStyle: TextStyle(
                fontSize: 13,
                color: AppTheme.secondaryText(b),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        CupertinoButton.filled(
          onPressed: ai.isAnalyzing ? null : _runAiAnalysis,
          child: Text(l10n.aiAnalyzeBtn),
        ),

        if (ai.drafts.isNotEmpty) ...[
          const SizedBox(height: 14),
          ...ai.drafts.map(
            (draft) => _AiDraftCard(
              draft: draft,
              planning: planning,
              onUpdate: (updated) => ai.updateDraft(draft.tempId, updated),
              onRemove: () => ai.removeDraft(draft.tempId),
            ),
          ),
          const SizedBox(height: 10),
          CupertinoButton.filled(
            onPressed: _confirmAiDrafts,
            child: Text(l10n.confirmAndAdd),
          ),
        ],
      ],
    );
  }

  Widget _buildManualTab(
    BuildContext context,
    AppLocalizations l10n,
    Brightness b,
    PlanningController planning,
    String? effectiveCategoryId,
  ) {
    final availableParents = planning.plans
        .where((p) =>
            p.id != widget.existing?.id &&
            p.horizon != PlanHorizon.daily &&
            !p.isCancelled)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleGroupedSection(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: TextField(
                controller: _titleController,
                focusNode: _titleFocus,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: l10n.t(
                    'عنوان برنامه (مثلاً: جلسه، خرید یا مطالعه)...',
                    'Plan title (e.g., Meeting, Errand, Reading)...',
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: TextField(
                controller: _notesController,
                focusNode: _notesFocus,
                scrollPadding: const EdgeInsets.only(bottom: 140),
                maxLines: 2,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: l10n.t(
                    'یادداشت یا جزئیات بیشتر (اختیاری)...',
                    'Notes or details (optional)...',
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Priority selector
        Text(
          l10n.t('اولویت انجام', 'Priority'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.secondaryText(b),
          ),
        ),
        const SizedBox(height: 6),
        CupertinoSlidingSegmentedControl<PlanPriority>(
          groupValue: _priority,
          children: {
            for (final p in PlanPriority.values)
              p: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(PlanUiHelpers.priorityLabel(p, l10n)),
              ),
          },
          onValueChanged: (v) {
            if (v != null) setState(() => _priority = v);
          },
        ),
        const SizedBox(height: 14),

        Text(
          l10n.categoriesTitle,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.secondaryText(b),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: planning.categories.map((cat) {
            final selected = effectiveCategoryId == cat.id;
            final color = Color(cat.colorHex);
            return ChoiceChip(
              avatar: Icon(
                PlanUiHelpers.categoryIcon(cat.iconKey),
                size: 14,
                color: selected ? Colors.white : color,
              ),
              label: Text(
                cat.localizedName(l10n.lang),
                style: TextStyle(
                  color: selected ? Colors.white : AppTheme.primaryText(b),
                  fontSize: 12,
                ),
              ),
              selected: selected,
              selectedColor: color,
              backgroundColor: AppTheme.surface(b),
              side: BorderSide(color: AppTheme.hairline(b), width: 0.6),
              onSelected: (_) => setState(() => _categoryId = cat.id),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        CupertinoSlidingSegmentedControl<PlanHorizon>(
          groupValue: _horizon,
          children: {
            for (final h in PlanHorizon.values)
              h: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(PlanUiHelpers.horizonLabel(h, l10n)),
              ),
          },
          onValueChanged: (v) {
            if (v != null) setState(() => _horizon = v);
          },
        ),
        const SizedBox(height: 14),

        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: PlanStatus.values.map((s) {
            final selected = _status == s;
            final c = AppTheme.statusColor(s, b);
            return ChoiceChip(
              label: Text(PlanUiHelpers.statusLabel(s, l10n)),
              selected: selected,
              selectedColor: c.withValues(alpha: 0.2),
              backgroundColor: AppTheme.surface(b),
              side: BorderSide(
                color: selected ? c : AppTheme.hairline(b),
                width: 0.6,
              ),
              onSelected: (_) => setState(() => _status = s),
            );
          }).toList(),
        ),

        if (_status == PlanStatus.waiting) ...[
          const SizedBox(height: 12),
          AppleGroupedSection(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: TextField(
                  controller: _waitingForController,
                  focusNode: _waitingFocus,
                  scrollPadding: const EdgeInsets.only(bottom: 140),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: l10n.t(
                      'منتظر پاسخ چه کسی هستید؟ (مثلاً: همکار، پشتیبانی...)',
                      'Waiting on whom? (e.g., Colleague, Support...)',
                    ),
                  ),
                ),
              ),
              ListTile(
                dense: true,
                title: Text(l10n.t('تاریخ پیگیری', 'Follow-up date')),
                trailing: Text(
                  _followUpAt == null
                      ? l10n.t('انتخاب', 'Select')
                      : AppDateFormatter.formatShortDate(
                          _followUpAt!,
                          l10n.lang,
                        ),
                  style: TextStyle(color: AppTheme.accent(b)),
                ),
                onTap: () async {
                  final picked = await AppleDatePickerSheet.show(
                    context,
                    initialDate:
                        _followUpAt ?? DateTime.now().add(const Duration(days: 2)),
                  );
                  if (picked != null) setState(() => _followUpAt = picked);
                },
              ),
            ],
          ),
        ],

        if (_status == PlanStatus.inProgress && _subtasks.isEmpty) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.t('درصد پیشرفت', 'Progress')),
              Text(AppDateFormatter.localizeDigits('$_progress%', l10n.lang)),
            ],
          ),
          CupertinoSlider(
            value: _progress.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (v) => setState(() => _progress = v.round()),
          ),
        ],

        const SizedBox(height: 12),
        AppleGroupedSection(
          children: [
            ListTile(
              dense: true,
              leading: const Icon(CupertinoIcons.calendar, size: 18),
              title: Text(l10n.t('تاریخ هدف', 'Target date')),
              trailing: Text(
                _targetDate == null
                    ? '-'
                    : AppDateFormatter.formatShortDate(_targetDate!, l10n.lang),
                style: TextStyle(color: AppTheme.accent(b)),
              ),
              onTap: () async {
                final picked = await AppleDatePickerSheet.show(
                  context,
                  initialDate: _targetDate ?? DateTime.now(),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(CupertinoIcons.bell, size: 18),
              title: Text(l10n.t('زمان یادآور', 'Reminder time')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _reminderAt == null
                        ? l10n.t('تنظیم نشده', 'None')
                        : AppDateFormatter.formatDateTime(
                            _reminderAt!,
                            l10n.lang,
                          ),
                    style: TextStyle(color: AppTheme.accent(b)),
                  ),
                  if (_reminderAt != null) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => setState(() => _reminderAt = null),
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 16,
                        color: AppTheme.secondaryText(b),
                      ),
                    ),
                  ],
                ],
              ),
              onTap: () async {
                final baseDay = _targetDate ?? DateTime.now();
                final now = DateTime.now();
                final defaultInitial = _reminderAt ??
                    (AppDateFormatter.isSameLocalDay(baseDay, now)
                        ? now.add(const Duration(minutes: 10))
                        : DateTime(baseDay.year, baseDay.month, baseDay.day, 9, 0));
                final picked = await AppleDatePickerSheet.show(
                  context,
                  initialDate: defaultInitial,
                  includeTime: true,
                );
                if (picked != null) setState(() => _reminderAt = picked);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: DropdownButtonFormField<PlanRecurrence>(
                initialValue: _recurrence,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  labelText: l10n.t('تکرار', 'Repeat'),
                ),
                items: PlanRecurrence.values
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(PlanUiHelpers.recurrenceLabel(r, l10n)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _recurrence = v);
                },
              ),
            ),
            if (availableParents.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: DropdownButtonFormField<String?>(
                  initialValue: availableParents.any((p) => p.id == _parentId)
                      ? _parentId
                      : null,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    labelText: l10n.t('اتصال به هدف بالادستی', 'Parent Goal'),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.t('مستقل', 'Standalone')),
                    ),
                    ...availableParents.map(
                      (p) => DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text(p.title, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _parentId = v),
                ),
              ),
          ],
        ),

        const SizedBox(height: 14),
        AppleGroupedSection(
          header: l10n.t('زیرکارها (مراحل)', 'Subtasks'),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _subtaskController,
                      focusNode: _subtaskFocus,
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      onSubmitted: (_) => _addSubtask(),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: l10n.t(
                          'افزودن مرحله جدید...',
                          'Add a step...',
                        ),
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _addSubtask,
                    child: const Icon(CupertinoIcons.plus_circle_fill),
                  ),
                ],
              ),
            ),
            ..._subtasks.map(
              (sub) => ListTile(
                dense: true,
                leading: GestureDetector(
                  onTap: () => setState(() {
                    _subtasks = _subtasks
                        .map((x) => x.id == sub.id
                            ? x.copyWith(isDone: !x.isDone)
                            : x)
                        .toList();
                  }),
                  child: Icon(
                    sub.isDone
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    size: 20,
                    color: sub.isDone
                        ? AppTheme.statusDone
                        : AppTheme.secondaryText(b),
                  ),
                ),
                title: Text(sub.title),
                trailing: IconButton(
                  icon: const Icon(CupertinoIcons.minus_circle, size: 18),
                  onPressed: () => setState(
                    () => _subtasks.removeWhere((x) => x.id == sub.id),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AiDraftCard extends StatelessWidget {
  const _AiDraftCard({
    required this.draft,
    required this.planning,
    required this.onUpdate,
    required this.onRemove,
  });

  final AiPlanDraft draft;
  final PlanningController planning;
  final ValueChanged<AiPlanDraft> onUpdate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface(b),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.hairline(b), width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: draft.title,
                  scrollPadding: const EdgeInsets.only(bottom: 140),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    labelText: l10n.t('عنوان پیش‌نویس', 'Draft title'),
                  ),
                  onChanged: (v) => onUpdate(draft.copyWith(title: v)),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onRemove,
                child: const Icon(
                  CupertinoIcons.xmark_circle_fill,
                  color: Colors.redAccent,
                  size: 20,
                ),
              ),
            ],
          ),
          const Divider(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              DropdownButton<String?>(
                value: planning.categories.any((c) => c.id == draft.categoryId)
                    ? draft.categoryId
                    : null,
                underline: const SizedBox.shrink(),
                hint: Text(l10n.categoriesTitle),
                items: planning.categories
                    .map(
                      (c) => DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.localizedName(l10n.lang)),
                      ),
                    )
                    .toList(),
                onChanged: (id) => onUpdate(draft.copyWith(categoryId: id)),
              ),
              DropdownButton<PlanHorizon>(
                value: draft.horizon,
                underline: const SizedBox.shrink(),
                items: PlanHorizon.values
                    .map(
                      (h) => DropdownMenuItem(
                        value: h,
                        child: Text(PlanUiHelpers.horizonLabel(h, l10n)),
                      ),
                    )
                    .toList(),
                onChanged: (h) {
                  if (h != null) onUpdate(draft.copyWith(horizon: h));
                },
              ),
              DropdownButton<PlanPriority>(
                value: draft.priority,
                underline: const SizedBox.shrink(),
                items: PlanPriority.values
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(PlanUiHelpers.priorityLabel(p, l10n)),
                      ),
                    )
                    .toList(),
                onChanged: (p) {
                  if (p != null) onUpdate(draft.copyWith(priority: p));
                },
              ),
              DropdownButton<PlanStatus>(
                value: draft.status,
                underline: const SizedBox.shrink(),
                items: const [
                  PlanStatus.todo,
                  PlanStatus.inProgress,
                  PlanStatus.waiting,
                ]
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(PlanUiHelpers.statusLabel(s, l10n)),
                      ),
                    )
                    .toList(),
                onChanged: (s) {
                  if (s != null) onUpdate(draft.copyWith(status: s));
                },
              ),
              if (draft.targetDate != null)
                ActionChip(
                  label: Text(
                    AppDateFormatter.formatShortDate(
                      draft.targetDate!,
                      l10n.lang,
                    ),
                  ),
                  onPressed: () async {
                    final picked = await AppleDatePickerSheet.show(
                      context,
                      initialDate: draft.targetDate!,
                    );
                    if (picked != null) {
                      onUpdate(draft.copyWith(targetDate: picked));
                    }
                  },
                ),
              ActionChip(
                avatar: Icon(
                  CupertinoIcons.bell,
                  size: 14,
                  color: draft.reminderAt != null
                      ? AppTheme.accent(b)
                      : AppTheme.secondaryText(b),
                ),
                label: Text(
                  draft.reminderAt == null
                      ? l10n.t('افزودن یادآور', '+ Reminder')
                      : AppDateFormatter.formatDateTime(
                          draft.reminderAt!,
                          l10n.lang,
                        ),
                ),
                onPressed: () async {
                  final baseDay = draft.targetDate ?? DateTime.now();
                  final now = DateTime.now();
                  final defaultInitial = draft.reminderAt ??
                      (AppDateFormatter.isSameLocalDay(baseDay, now)
                          ? now.add(const Duration(minutes: 10))
                          : DateTime(baseDay.year, baseDay.month, baseDay.day, 9, 0));
                  final picked = await AppleDatePickerSheet.show(
                    context,
                    initialDate: defaultInitial,
                    includeTime: true,
                  );
                  if (picked != null) {
                    onUpdate(draft.copyWith(reminderAt: picked));
                  }
                },
              ),
              if (draft.reminderAt != null)
                IconButton(
                  tooltip: l10n.t('حذف یادآور', 'Clear reminder'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 16,
                    color: AppTheme.secondaryText(b),
                  ),
                  onPressed: () =>
                      onUpdate(draft.copyWith(clearReminderAt: true)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
