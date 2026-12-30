import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../data/sleep_diary_models.dart';
import 'sleep_diary_controller.dart';

/// Phase 11: Self-reported Sleep Diary with calendar view, optional fields,
/// explicit calculated/self-reported estimate labelling, and non-diagnostic
/// wellness disclaimer.
class SleepDiaryScreen extends ConsumerStatefulWidget {
  const SleepDiaryScreen({super.key});

  @override
  ConsumerState<SleepDiaryScreen> createState() => _SleepDiaryScreenState();
}

class _SleepDiaryScreenState extends ConsumerState<SleepDiaryScreen> {
  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  DateTime? _bedtime;
  DateTime? _wakeTime;
  int? _manualDurationMinutes;
  bool _durationIsCalculated = false;
  int? _sleepQuality;
  int? _morningEnergy;
  int? _nightAwakenings;
  bool _relaxationDone = false;
  bool _routineDone = false;
  bool _courseDone = false;
  final TextEditingController _notesCtrl = TextEditingController();
  String? _loadedKey;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _syncForm(SleepProgressSnapshot snapshot) {
    final key = SleepDiaryEntry.formatDateKey(_selectedDate);
    if (_loadedKey == key) return;
    _loadedKey = key;

    final entry = snapshot.entryForDate(_selectedDate);
    _bedtime = entry?.bedtime;
    _wakeTime = entry?.wakeTime;
    _manualDurationMinutes = entry?.sleepDurationMinutes;
    _durationIsCalculated = entry?.durationIsCalculated ?? false;
    _sleepQuality = entry?.sleepQuality;
    _morningEnergy = entry?.morningEnergy;
    _nightAwakenings = entry?.nightAwakenings;
    _relaxationDone = entry?.relaxationCompleted ?? false;
    _routineDone = entry?.routineCompleted ?? false;
    _courseDone = entry?.courseCompleted ?? false;
    _notesCtrl.text = entry?.notes ?? '';
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '—';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Future<void> _pickTime({required bool isBedtime}) async {
    final existing = isBedtime ? _bedtime : _wakeTime;
    final initial = existing != null
        ? TimeOfDay(hour: existing.hour, minute: existing.minute)
        : TimeOfDay(hour: isBedtime ? 22 : 6, minute: 30);

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;

    setState(() {
      final candidate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        picked.hour,
        picked.minute,
      );
      if (isBedtime) {
        _bedtime = candidate;
      } else {
        _wakeTime = candidate;
      }
      final calculated = SleepDiaryEntry.calculateDurationMinutes(
        bedtime: _bedtime,
        wakeTime: _wakeTime,
      );
      if (calculated != null) {
        _manualDurationMinutes = calculated;
        _durationIsCalculated = true;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
      _loadedKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final diaryAsync = ref.watch(sleepDiaryControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.sleepDiaryTitle),
        actions: [
          IconButton(
            tooltip: strings.viewReportsChartsBtn,
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => context.push(AppRoutes.progress),
          ),
        ],
      ),
      body: SafeArea(
        child: diaryAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.sleepDiaryTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(sleepDiaryControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            _syncForm(snapshot);
            final hasExisting = snapshot.entryForDate(_selectedDate) != null;
            final durationLabel = _manualDurationMinutes == null
                ? '—'
                : '${_manualDurationMinutes! ~/ 60}h ${(_manualDurationMinutes! % 60).toString().padLeft(2, '0')}m';

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                // Subtle privacy / non-diagnostic banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.privacy_tip_outlined,
                        color: scheme.secondary,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          strings.sleepEstimateDisclaimer,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Calendar strip header + modern rounded day pills
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${strings.diaryCalendarHeading} — ${SleepDiaryEntry.formatDateKey(_selectedDate)}',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: const Text('Pick'),
                      onPressed: _pickDate,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  height: 60,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final now = DateTime.now();
                      final day = DateTime(
                        now.year,
                        now.month,
                        now.day,
                      ).subtract(Duration(days: 13 - idx));
                      final isSelected =
                          SleepDiaryEntry.formatDateKey(day) ==
                          SleepDiaryEntry.formatDateKey(_selectedDate);
                      final hasEntry = snapshot.entryForDate(day) != null;
                      const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                      final weekday = weekdays[day.weekday - 1];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() {
                          _selectedDate = day;
                          _loadedKey = null;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 46,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? scheme.secondary
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? scheme.secondary
                                  : scheme.outlineVariant.withValues(
                                      alpha: 0.45,
                                    ),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                weekday,
                                style: textTheme.labelSmall?.copyWith(
                                  color: isSelected
                                      ? scheme.onSecondary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${day.day}',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? scheme.onSecondary
                                      : scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hasEntry
                                      ? (isSelected
                                            ? scheme.onSecondary
                                            : scheme.secondary)
                                      : Colors.transparent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Bedtime & Wake-up pickers + calculated duration hero
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.surfaceContainerHigh,
                        scheme.surfaceContainer,
                      ],
                    ),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _pickTime(isBedtime: true),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: scheme.surface.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.bedtime_rounded,
                                          size: 16,
                                          color: scheme.secondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            strings.bedtimeLabel,
                                            style: textTheme.labelSmall,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatTime(_bedtime),
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _pickTime(isBedtime: false),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: scheme.surface.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.wb_sunny_rounded,
                                          size: 16,
                                          color: scheme.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            strings.wakeTimeLabel,
                                            style: textTheme.labelSmall,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatTime(_wakeTime),
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.estimatedDurationLabel,
                                  style: textTheme.titleSmall,
                                ),
                                Text(
                                  _durationIsCalculated
                                      ? strings.calculatedTag
                                      : strings.selfReportedTag,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            durationLabel,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Optional Ratings: Quality, Energy, Night Awakenings
                NidraquellCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.sleepQualityLabel,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: List.generate(5, (i) {
                          final val = i + 1;
                          final selected = _sleepQuality == val;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: i < 4 ? 6 : 0),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(
                                  () => _sleepQuality = selected ? null : val,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.secondary
                                        : scheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$val',
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? scheme.onSecondary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        strings.morningEnergyLabel,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: List.generate(5, (i) {
                          final val = i + 1;
                          final selected = _morningEnergy == val;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: i < 4 ? 6 : 0),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(
                                  () => _morningEnergy = selected ? null : val,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.primary
                                        : scheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$val',
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? scheme.onPrimary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            strings.nightAwakeningsLabel,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_rounded),
                                  onPressed: () => setState(() {
                                    final curr = _nightAwakenings ?? 0;
                                    _nightAwakenings = curr > 0 ? curr - 1 : 0;
                                  }),
                                ),
                                Text(
                                  '${_nightAwakenings ?? 0}',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_rounded),
                                  onPressed: () => setState(() {
                                    _nightAwakenings =
                                        (_nightAwakenings ?? 0) + 1;
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Daily Completion Toggles
                NidraquellCard(
                  child: Column(
                    children: [
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(strings.relaxationDoneLabel),
                        value: _relaxationDone,
                        onChanged: (v) =>
                            setState(() => _relaxationDone = v ?? false),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(strings.routineDoneLabel),
                        value: _routineDone,
                        onChanged: (v) =>
                            setState(() => _routineDone = v ?? false),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(strings.courseDoneLabel),
                        value: _courseDone,
                        onChanged: (v) =>
                            setState(() => _courseDone = v ?? false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: strings.notesOptionalLabel,
                    hintText: 'How did you feel before bed or upon waking?',
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                NidraquellButton(
                  label: strings.saveDiaryEntryBtn,
                  icon: Icons.save_outlined,
                  onPressed: () async {
                    if (!snapshot.isAuthenticated) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.signInForDiaryMessage)),
                      );
                      return;
                    }
                    final entry = SleepDiaryEntry(
                      entryDate: _selectedDate,
                      bedtime: _bedtime,
                      wakeTime: _wakeTime,
                      sleepDurationMinutes: _manualDurationMinutes,
                      durationIsCalculated: _durationIsCalculated,
                      sleepQuality: _sleepQuality,
                      morningEnergy: _morningEnergy,
                      nightAwakenings: _nightAwakenings,
                      relaxationCompleted: _relaxationDone,
                      routineCompleted: _routineDone,
                      courseCompleted: _courseDone,
                      entryTimezone: DateTime.now().timeZoneName,
                      notes: _notesCtrl.text.trim(),
                    );
                    await ref
                        .read(sleepDiaryControllerProvider.notifier)
                        .saveEntry(entry);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.diarySavedMessage)),
                      );
                    }
                  },
                ),

                if (hasExisting) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(strings.deleteEntryBtn),
                    onPressed: () async {
                      await ref
                          .read(sleepDiaryControllerProvider.notifier)
                          .deleteEntry(_selectedDate);
                      setState(() => _loadedKey = null);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.diaryDeletedMessage)),
                        );
                      }
                    },
                  ),
                ],

                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  icon: const Icon(Icons.insights_rounded),
                  label: Text(strings.viewReportsChartsBtn),
                  onPressed: () => context.push(AppRoutes.progress),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
