import 'package:flutter/material.dart';

import '../../helper/date.formatter.dart';
import '../../models/admission_model.dart';
import '../../widgets/helty_surface.dart';

/// One-row ward stay summary that opens a menu of every stay.
class WardStayMenu extends StatelessWidget {
  const WardStayMenu({
    super.key,
    required this.segments,
  });

  final List<WardStaySegment> segments;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final latest = segments.last;
    final stayCount = segments.length;
    final summary = _summaryLabel(latest);

    return HeltySurfaceCard(
      padding: EdgeInsets.zero,
      child: PopupMenuButton<int>(
        tooltip: 'Ward stays',
        offset: const Offset(0, 8),
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
        onSelected: (_) {},
        itemBuilder: (context) => [
          for (var i = 0; i < segments.length; i++)
            PopupMenuItem<int>(
              value: i,
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: _WardStayMenuRow(segment: segments[i]),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.hotel_outlined,
                size: 18,
                color: cs.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stayCount > 1 ? '$summary · $stayCount stays' : summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.expand_more,
                size: 20,
                color: cs.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _summaryLabel(WardStaySegment segment) {
    final bed = segment.bedDisplay;
    final place = bed != '—'
        ? '${segment.wardDisplay} · Bed $bed'
        : segment.wardDisplay;
    final tail = segment.ongoing
        ? 'Ongoing'
        : ((segment.durationLabel?.trim().isNotEmpty == true)
            ? segment.durationLabel!.trim()
            : '—');
    return 'Ward stay · $place · $tail';
  }
}

class _WardStayMenuRow extends StatelessWidget {
  const _WardStayMenuRow({required this.segment});

  final WardStaySegment segment;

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
    final place = bed != '—'
        ? '${segment.wardDisplay} · Bed $bed'
        : segment.wardDisplay;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                place,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              duration,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$fromLabel  →  $toLabel',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurface.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}
