import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/nidraquell_card.dart';
import '../../../shared/widgets/nidraquell_error_view.dart';
import '../../../shared/widgets/nidraquell_loading_indicator.dart';
import '../../sleep_diary/data/sleep_diary_models.dart';
import '../../sleep_diary/presentation/sleep_diary_controller.dart';

enum _ReportWindow { weekly, monthly, programme }

/// Phase 11: Progress Dashboard featuring `fl_chart` trend charts,
/// Weekly / Monthly / 90-Day End-of-Programme reports, 90-day course
/// completion, routine consistency, and personal favourites summary.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  _ReportWindow _window = _ReportWindow.weekly;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLocaleProvider));
    final snapshotAsync = ref.watch(sleepDiaryControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(strings.progressDashboardTitle)),
      body: SafeArea(
        child: snapshotAsync.when(
          loading: () => Center(
            child: NidraquellLoadingIndicator(label: strings.dashboardLoading),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NidraquellErrorView(
                title: strings.progressDashboardTitle,
                message: strings.dashboardErrorMessage,
                onRetry: () =>
                    ref.read(sleepDiaryControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (snapshot) {
            final report = switch (_window) {
              _ReportWindow.weekly => snapshot.weeklyReport(),
              _ReportWindow.monthly => snapshot.monthlyReport(),
              _ReportWindow.programme => snapshot.endOfProgrammeReport(),
            };

            final chronological = snapshot.entries.reversed.toList();
            final chartEntries = chronological.length > 14
                ? chronological.sublist(chronological.length - 14)
                : chronological;

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(sleepDiaryControllerProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // Non-diagnostic disclaimer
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
                          Icons.info_outline_rounded,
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

                  // Report Window Selector
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: Text(strings.weeklyReportTab),
                        selected: _window == _ReportWindow.weekly,
                        onSelected: (_) =>
                            setState(() => _window = _ReportWindow.weekly),
                      ),
                      ChoiceChip(
                        label: Text(strings.monthlyReportTab),
                        selected: _window == _ReportWindow.monthly,
                        onSelected: (_) =>
                            setState(() => _window = _ReportWindow.monthly),
                      ),
                      ChoiceChip(
                        label: Text(strings.programmeReportTab),
                        selected: _window == _ReportWindow.programme,
                        onSelected: (_) =>
                            setState(() => _window = _ReportWindow.programme),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Key Metrics Grid
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: strings.loggedDaysLabel,
                          value: '${report.loggedDays}/${report.periodDays}',
                          sub:
                              '${strings.missingDaysLabel}: ${report.missingDays}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MetricCard(
                          label: strings.avgDurationLabel,
                          value: report.formattedAvgDuration,
                          sub: strings.selfReportedTag,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: strings.avgSleepQualityLabel,
                          value: report.avgSleepQuality == null
                              ? '—'
                              : '${report.avgSleepQuality!.toStringAsFixed(1)}/5',
                          sub: strings.selfReportedTag,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MetricCard(
                          label: strings.avgEnergyLabel,
                          value: report.avgMorningEnergy == null
                              ? '—'
                              : '${report.avgMorningEnergy!.toStringAsFixed(1)}/5',
                          sub: strings.selfReportedTag,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 90-Day Course Completion & Routine Consistency & Favourites
                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.courseCompletion90Label,
                                style: textTheme.titleSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${snapshot.completedCourseDays}/${snapshot.totalCourseDays}',
                              style: textTheme.titleSmall?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: snapshot.courseCompletionFraction,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.routineConsistencyLabel,
                                style: textTheme.titleSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${(report.routineConsistency * 100).round()}%',
                              style: textTheme.titleSmall?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: report.routineConsistency,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.personalFavouritesLabel,
                                style: textTheme.titleSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${snapshot.savedFavouritesCount}',
                              style: textTheme.titleSmall?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Charts using fl_chart
                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.durationTrendHeading,
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 180,
                          child: _DurationLineChart(
                            entries: chartEntries,
                            emptyMessage: strings.noChartDataMessage,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  NidraquellCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.qualityTrendHeading,
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 180,
                          child: _QualityBarChart(
                            entries: chartEntries,
                            emptyMessage: strings.noChartDataMessage,
                            qualityColor: scheme.primary,
                            energyColor: scheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_window == _ReportWindow.programme) ...[
                    const SizedBox(height: AppSpacing.md),
                    NidraquellCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.endOfProgrammeHeading,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${strings.loggedDaysLabel}: ${report.loggedDays} / 90 '
                            '(${(report.loggingConsistency * 100).round()}%)',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            '${strings.relaxationDoneLabel}: ${report.relaxationDays}',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            '${strings.routineDoneLabel}: ${report.routineDays}',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            '${strings.courseDoneLabel}: ${report.courseDaysLogged}',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return NidraquellCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

class _DurationLineChart extends StatelessWidget {
  const _DurationLineChart({
    required this.entries,
    required this.emptyMessage,
    required this.color,
  });

  final List<SleepDiaryEntry> entries;
  final String emptyMessage;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < entries.length; i++) {
      final hrs = entries[i].durationHours;
      if (hrs != null) {
        spots.add(FlSpot(i.toDouble(), hrs));
      }
    }
    if (spots.isEmpty) {
      return Center(child: Text(emptyMessage, textAlign: TextAlign.center));
    }

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 12,
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: true),
          ),
        ],
      ),
    );
  }
}

class _QualityBarChart extends StatelessWidget {
  const _QualityBarChart({
    required this.entries,
    required this.emptyMessage,
    required this.qualityColor,
    required this.energyColor,
  });

  final List<SleepDiaryEntry> entries;
  final String emptyMessage;
  final Color qualityColor;
  final Color energyColor;

  @override
  Widget build(BuildContext context) {
    final groups = <BarChartGroupData>[];
    for (var i = 0; i < entries.length; i++) {
      final q = entries[i].sleepQuality?.toDouble() ?? 0;
      final e = entries[i].morningEnergy?.toDouble() ?? 0;
      if (q > 0 || e > 0) {
        groups.add(
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(toY: q, color: qualityColor, width: 6),
              BarChartRodData(toY: e, color: energyColor, width: 6),
            ],
          ),
        );
      }
    }
    if (groups.isEmpty) {
      return Center(child: Text(emptyMessage, textAlign: TextAlign.center));
    }

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: 5,
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: groups,
      ),
    );
  }
}
