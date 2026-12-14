import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../lab/ui/widgets/lab_clinical_ui.dart';
import '../../widgets/helty_surface.dart';
import '../models/investigation_models.dart';

class InvestigationChartsPanel extends StatelessWidget {
  const InvestigationChartsPanel({
    super.key,
    required this.summary,
    this.loading = false,
  });

  final InvestigationSummary? summary;
  final bool loading;

  static const _topN = 10;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (loading && summary == null) {
      return const HeltySurfaceCard(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (summary == null ||
        (summary!.patientsByDay.isEmpty &&
            summary!.byTestName.isEmpty &&
            summary!.byDepartment.isEmpty)) {
      return HeltySurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
        child: Center(
          child: Text(
            'No chart data for this range.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 900;
        final line = _ChartCard(
          title: 'Patients over time',
          subtitle: 'Distinct patients with ≥1 investigation per day',
          icon: Icons.show_chart,
          iconColor: LabClinicalUi.iconBlue,
          child: SizedBox(
            height: 220,
            child: _PatientsLineChart(points: summary!.patientsByDay),
          ),
        );
        final testBars = _ChartCard(
          title: 'Tests compared',
          subtitle: 'Investigation count by test name',
          icon: Icons.bar_chart,
          iconColor: LabClinicalUi.iconPurple,
          child: SizedBox(
            height: 240,
            child: _BreakdownBarChart(
              items: _topBreakdown(
                summary!.byTestName
                    .map((r) => (r.testName, r.count))
                    .toList(),
              ),
              color: LabClinicalUi.iconPurple,
            ),
          ),
        );
        final wardBars = _ChartCard(
          title: 'Wards compared',
          subtitle: 'Investigation count by patient ward at request',
          icon: Icons.local_hospital_outlined,
          iconColor: LabClinicalUi.iconTeal,
          child: SizedBox(
            height: 240,
            child: _BreakdownBarChart(
              items: _topBreakdown(
                summary!.byDepartment
                    .map((r) => (r.departmentName, r.count))
                    .toList(),
              ),
              color: LabClinicalUi.iconTeal,
            ),
          ),
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              line,
              const SizedBox(height: 10),
              testBars,
              const SizedBox(height: 10),
              wardBars,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line,
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: testBars),
                const SizedBox(width: 10),
                Expanded(child: wardBars),
              ],
            ),
          ],
        );
      },
    );
  }

  List<(String, int)> _topBreakdown(List<(String, int)> items) {
    final sorted = [...items]..sort((a, b) => b.$2.compareTo(a.$2));
    if (sorted.length <= _topN) return sorted;
    final top = sorted.take(_topN).toList();
    final otherCount = sorted.skip(_topN).fold<int>(0, (s, e) => s + e.$2);
    if (otherCount > 0) top.add(('Other', otherCount));
    return top;
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HeltySurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HeltySolidIcon(
                icon: icon,
                color: iconColor,
                size: 26,
                iconSize: 14,
                radius: 7,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PatientsLineChart extends StatelessWidget {
  const _PatientsLineChart({required this.points});

  final List<InvestigationPatientsByDay> points;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (points.isEmpty) {
      return Center(
        child: Text(
          'No time-series data',
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
      );
    }

    final spots = <FlSpot>[
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].patientCount.toDouble()),
    ];
    final maxY = math.max(
      1.0,
      points.map((p) => p.patientCount).reduce(math.max).toDouble(),
    );
    final chartMaxX = math.max(0.0, (points.length - 1).toDouble());
    final labelStep = math.max(1, (points.length / 6).ceil());

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: math.max(1, maxY / 4),
          getDrawingHorizontalLine: (value) => FlLine(
            color: cs.outline.withValues(alpha: 0.12),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= points.length) {
                  return const SizedBox.shrink();
                }
                if (i % labelStep != 0 && i != points.length - 1) {
                  return const SizedBox.shrink();
                }
                final raw = points[i].date;
                final label = raw.length >= 10 ? raw.substring(5, 10) : raw;
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: math.max(1, maxY / 4),
              getTitlesWidget: (value, meta) {
                if (value < 0) return const SizedBox.shrink();
                return Text(
                  value.round().toString(),
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: chartMaxX,
        minY: 0,
        maxY: maxY * 1.15,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: points.length > 2,
            color: LabClinicalUi.iconBlue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: points.length <= 14),
            belowBarData: BarAreaData(
              show: true,
              color: LabClinicalUi.iconBlue.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownBarChart extends StatelessWidget {
  const _BreakdownBarChart({required this.items, required this.color});

  final List<(String, int)> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Text(
          'No data',
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
      );
    }

    final maxY = math.max(
      1.0,
      items.map((e) => e.$2).reduce(math.max).toDouble(),
    );

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY * 1.2,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              if (groupIndex < 0 || groupIndex >= items.length) return null;
              return BarTooltipItem(
                '${items[groupIndex].$1}\n${items[groupIndex].$2}',
                TextStyle(
                  color: cs.onInverseSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: math.max(1, maxY / 4),
              getTitlesWidget: (value, meta) {
                if (value < 0) return const SizedBox.shrink();
                return Text(
                  value.round().toString(),
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= items.length) {
                  return const SizedBox.shrink();
                }
                final label = items[i].$1;
                final short = label.length > 8
                    ? '${label.substring(0, 7)}…'
                    : label;
                return SideTitleWidget(
                  meta: meta,
                  child: Transform.rotate(
                    angle: -0.4,
                    child: Text(
                      short,
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 9,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: math.max(1, maxY / 4),
          getDrawingHorizontalLine: (value) => FlLine(
            color: cs.outline.withValues(alpha: 0.12),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < items.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: items[i].$2.toDouble(),
                  color: color,
                  width: items.length > 8 ? 10 : 16,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
