import 'package:flutter/material.dart';

import '../../helper/date.formatter.dart';
import '../../models/admission_model.dart';

/// Compact list of ward stay segments (ward, dates, duration).
class WardStayTimeline extends StatelessWidget {
  const WardStayTimeline({
    super.key,
    required this.segments,
    this.title = 'Ward stays',
    this.compact = false,
  });

  final List<WardStaySegment> segments;
  final String title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface.withValues(alpha: 0.85),
          ),
        ),
        SizedBox(height: compact ? 8 : 10),
        ...List.generate(segments.length, (index) {
          final segment = segments[index];
          final isLast = index == segments.length - 1;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : (compact ? 8 : 10)),
            child: _WardStayRow(
              segment: segment,
              compact: compact,
            ),
          );
        }),
      ],
    );
  }
}

class _WardStayRow extends StatelessWidget {
  const _WardStayRow({
    required this.segment,
    required this.compact,
  });

  final WardStaySegment segment;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final fromLabel = segment.fromAt != null
        ? DateFormatter.dateTime(segment.fromAt!)
        : '—';
    final toLabel = segment.ongoing
        ? 'Ongoing'
        : (segment.toAt != null
            ? DateFormatter.dateTime(segment.toAt!)
            : '—');
    final duration = (segment.durationLabel?.trim().isNotEmpty == true)
        ? segment.durationLabel!.trim()
        : '—';
    final bed = segment.bedDisplay;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: segment.ongoing
            ? cs.primaryContainer.withValues(alpha: 0.28)
            : cs.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: segment.ongoing
              ? cs.primary.withValues(alpha: 0.25)
              : cs.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bed != '—'
                      ? '${segment.wardDisplay} · Bed $bed'
                      : segment.wardDisplay,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                duration,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$fromLabel  →  $toLabel',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurface.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}
