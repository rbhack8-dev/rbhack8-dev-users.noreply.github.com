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
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // Non-diagnostic disclaimer banner
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: AppRadius.button,
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.privacy_tip_outlined,
                        color: scheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          strings.sleepEstimateDisclaimer,
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Calendar strip (last 7 days + date picker)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${strings.diaryCalendarHeading} — ${SleepDiaryEntry.formatDateKey(_selectedDate)}',
                        style: textTheme.titleSmall,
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
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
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
                      return ChoiceChip(
                        label: Text('${day.day}${hasEntry ? ' •' : ''}'),
                        selected: isSelected,
                        onSelected: (_) => setState(() {
                          _selectedDate = day;
                          _loadedKey = null;
                        }),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Bedtime & Wake-up pickers
                NidraquellCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.bedtime_outlined),
                              title: Text(strings.bedtimeLabel),
                              subtitle: Text(_formatTime(_bedtime)),
                              onTap: () => _pickTime(isBedtime: true),
                            ),
                          ),
                          Expanded(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.wb_sunny_outlined),
                              title: Text(strings.wakeTimeLabel),
                              subtitle: Text(_formatTime(_wakeTime)),
                              onTap: () => _pickTime(isBedtime: false),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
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
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            durationLabel,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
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
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 6,
                        children: List.generate(5, (i) {
                          final val = i + 1;
                          return ChoiceChip(
                            label: Text('$val'),
                            selected: _sleepQuality == val,
                            onSelected: (sel) => setState(
                              () => _sleepQuality = sel ? val : null,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        strings.morningEnergyLabel,
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 6,
                        children: List.generate(5, (i) {
                          final val = i + 1;
                          return ChoiceChip(
                            label: Text('$val'),
                            selected: _morningEnergy == val,
                            onSelected: (sel) => setState(
                              () => _morningEnergy = sel ? val : null,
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
                            style: textTheme.titleSmall,
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => setState(() {
                                  final curr = _nightAwakenings ?? 0;
                                  _nightAwakenings = curr > 0 ? curr - 1 : 0;
                                }),
                              ),
                              Text('${_nightAwakenings ?? 0}'),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => setState(() {
                                  _nightAwakenings =
                                      (_nightAwakenings ?? 0) + 1;
                                }),
                              ),
                            ],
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
                    border: const OutlineInputBorder(),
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
