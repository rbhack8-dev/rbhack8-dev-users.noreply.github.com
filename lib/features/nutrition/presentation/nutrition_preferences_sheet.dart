import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_button.dart';
import '../data/nutrition_models.dart';

/// Opens the diet & meal preferences modal sheet (Phase 10).
Future<NutritionPreferences?> showNutritionPreferencesSheet({
  required BuildContext context,
  required NutritionPreferences initial,
  required AppStrings strings,
}) {
  return showModalBottomSheet<NutritionPreferences>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) =>
        _NutritionPreferencesSheet(initial: initial, strings: strings),
  );
}

class _NutritionPreferencesSheet extends StatefulWidget {
  const _NutritionPreferencesSheet({
    required this.initial,
    required this.strings,
  });

  final NutritionPreferences initial;
  final AppStrings strings;

  @override
  State<_NutritionPreferencesSheet> createState() =>
      _NutritionPreferencesSheetState();
}

class _NutritionPreferencesSheetState
    extends State<_NutritionPreferencesSheet> {
  late DietType _dietType;
  late Set<CuisineType> _cuisines;
  late BudgetTier _budget;
  late int _maxMinutes;
  late bool _remindersEnabled;
  late Map<String, int> _reminderTimes;
  late TextEditingController _allergiesCtrl;
  late TextEditingController _intolerancesCtrl;
  late TextEditingController _avoidCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _dietType = p.dietType;
    _cuisines = Set<CuisineType>.from(p.cuisinePreferences);
    _budget = p.budgetPreference;
    _maxMinutes = p.maxCookingMinutes;
    _remindersEnabled = p.mealRemindersEnabled;
    _reminderTimes = Map<String, int>.from(p.mealReminderTimes);
    _allergiesCtrl = TextEditingController(text: p.allergies.join(', '));
    _intolerancesCtrl = TextEditingController(text: p.intolerances.join(', '));
    _avoidCtrl = TextEditingController(text: p.avoidFoods.join(', '));
  }

  @override
  void dispose() {
    _allergiesCtrl.dispose();
    _intolerancesCtrl.dispose();
    _avoidCtrl.dispose();
    super.dispose();
  }

  Set<String> _parseCsv(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  String _formatMinutes(int totalMinutes) {
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h % 12 == 0 ? 12 : h % 12;
    return '$displayH:${m.toString().padLeft(2, '0')} $period';
  }

  Future<void> _pickReminderTime(MealSlot slot) async {
    final current = _reminderTimes[slot.dbValue] ?? slot.defaultMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null) {
      setState(() {
        _reminderTimes[slot.dbValue] = picked.hour * 60 + picked.minute;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final isHindi = strings.isHindi;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(strings.dietPreferencesTitle, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),

            // Diet Type
            Text(strings.dietPreferencesBtn, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: DietType.values
                  .map(
                    (type) => ChoiceChip(
                      label: Text(type.label(isHindi: isHindi)),
                      selected: _dietType == type,
                      onSelected: (_) => setState(() => _dietType = type),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            // Cuisine Style
            Text(strings.cuisineHeading, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: CuisineType.values
                  .map(
                    (c) => FilterChip(
                      label: Text(c.label(isHindi: isHindi)),
                      selected: _cuisines.contains(c),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _cuisines.add(c);
                        } else {
                          _cuisines.remove(c);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            // Budget Preference
            Text(strings.budgetHeading, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: BudgetTier.values
                  .map(
                    (b) => ChoiceChip(
                      label: Text(b.label(isHindi: isHindi)),
                      selected: _budget == b,
                      onSelected: (_) => setState(() => _budget = b),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            // Max Cooking Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  strings.maxCookingTimeHeading,
                  style: textTheme.titleSmall,
                ),
                Text(
                  '$_maxMinutes ${strings.minutesUnit}',
                  style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
              ],
            ),
            Slider(
              min: 10,
              max: 90,
              divisions: 8,
              value: _maxMinutes.clamp(10, 90).toDouble(),
              onChanged: (v) => setState(() => _maxMinutes = v.round()),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Allergies, Intolerances, Avoid foods
            TextField(
              controller: _allergiesCtrl,
              decoration: InputDecoration(
                labelText: strings.allergiesHeading,
                hintText: strings.commaSeparatedHint,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _intolerancesCtrl,
              decoration: InputDecoration(
                labelText: strings.intolerancesHeading,
                hintText: strings.commaSeparatedHint,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _avoidCtrl,
              decoration: InputDecoration(
                labelText: strings.avoidFoodsHeading,
                hintText: strings.commaSeparatedHint,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Meal Reminders
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.mealRemindersHeading),
              subtitle: Text(strings.mealRemindersNote),
              value: _remindersEnabled,
              onChanged: (v) => setState(() => _remindersEnabled = v),
            ),
            if (_remindersEnabled)
              ...MealSlot.values.map((slot) {
                final mins =
                    _reminderTimes[slot.dbValue] ?? slot.defaultMinutes;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(slot.label(isHindi: isHindi)),
                  trailing: TextButton.icon(
                    icon: const Icon(Icons.alarm_rounded, size: 18),
                    label: Text(_formatMinutes(mins)),
                    onPressed: () => _pickReminderTime(slot),
                  ),
                );
              }),

            const SizedBox(height: AppSpacing.lg),
            NidraquellButton(
              label: strings.savePreferencesBtn,
              icon: Icons.check_rounded,
              onPressed: () {
                Navigator.of(context).pop(
                  NutritionPreferences(
                    dietType: _dietType,
                    cuisinePreferences: _cuisines,
                    allergies: _parseCsv(_allergiesCtrl.text),
                    intolerances: _parseCsv(_intolerancesCtrl.text),
                    avoidFoods: _parseCsv(_avoidCtrl.text),
                    budgetPreference: _budget,
                    maxCookingMinutes: _maxMinutes,
                    mealRemindersEnabled: _remindersEnabled,
                    mealReminderTimes: _reminderTimes,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
