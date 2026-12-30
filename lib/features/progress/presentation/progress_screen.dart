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
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [
                  // Modern Hero Summary Banner
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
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
                        color: scheme.secondary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: scheme.secondary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.insights_rounded,
                                color: scheme.secondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    switch (_window) {
                                      _ReportWindow.weekly =>
                                        strings.weeklyReportTab,
                                      _ReportWindow.monthly =>
                                        strings.monthlyReportTab,
                                      _ReportWindow.programme =>
                                        strings.programmeReportTab,
                                    },
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${report.loggedDays} of ${report.periodDays} days logged',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${(report.loggingConsistency * 100).round()}%',
                              style: textTheme.headlineSmall?.copyWith(
                                color: scheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: report.loggingConsistency.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: scheme.outlineVariant.withValues(
                              alpha: 0.4,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              scheme.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: scheme.onSurfaceVariant,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                strings.sleepEstimateDisclaimer,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Modern Report Window Segmented Bar
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final entry in [
                          (_ReportWindow.weekly, strings.weeklyReportTab),
                          (_ReportWindow.monthly, strings.monthlyReportTab),
                          (_ReportWindow.programme, strings.programmeReportTab),
                        ])
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _window = entry.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _window == entry.$1
                                      ? scheme.secondary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  entry.$2,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: _window == entry.$1
                                        ? scheme.onSecondary
                                        : scheme.onSurfaceVariant,
                                    fontWeight: _window == entry.$1
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Key Metrics Grid
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.event_available_rounded,
                          label: strings.loggedDaysLabel,
                          value: '${report.loggedDays}/${report.periodDays}',
                          sub:
                              '${strings.missingDaysLabel}: ${report.missingDays}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.bedtime_rounded,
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
                          icon: Icons.star_rounded,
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
                          icon: Icons.wb_sunny_rounded,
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
                                color: scheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: snapshot.courseCompletionFraction,
                            minHeight: 8,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              scheme.secondary,
                            ),
                          ),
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
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: report.routineConsistency,
                            minHeight: 8,
                          ),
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${snapshot.savedFavouritesCount}',
                                style: textTheme.labelMedium?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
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
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 190,
                          child: _DurationLineChart(
                            entries: chartEntries,
                            emptyMessage: strings.noChartDataMessage,
                            color: scheme.secondary,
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.qualityTrendHeading,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _LegendDot(color: scheme.primary, label: 'Quality'),
                            const SizedBox(width: 8),
                            _LegendDot(
                              color: scheme.secondary,
                              label: 'Energy',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 190,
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
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: scheme.secondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(color: scheme.secondary),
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
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.14),
            ),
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
              BarChartRodData(
                toY: q,
                color: qualityColor,
                width: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              BarChartRodData(
                toY: e,
                color: energyColor,
                width: 8,
                borderRadius: BorderRadius.circular(4),
              ),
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
