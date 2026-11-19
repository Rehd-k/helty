import 'package:flutter/material.dart';

import 'helty_motion.dart';

enum HeltySkeletonKind { queue, dashboard, list, rows }

/// Layout-shaped placeholder for a queue, dashboard, or list.
///
/// Reduced motion shows still blocks. Otherwise the whole placeholder
/// pulses once, inside a single [RepaintBoundary].
class HeltySkeleton extends StatelessWidget {
  const HeltySkeleton({super.key, this.kind = HeltySkeletonKind.queue});

  const HeltySkeleton.queue({super.key}) : kind = HeltySkeletonKind.queue;

  const HeltySkeleton.dashboard({super.key}) : kind = HeltySkeletonKind.dashboard;

  const HeltySkeleton.list({super.key}) : kind = HeltySkeletonKind.list;

  const HeltySkeleton.rows({super.key}) : kind = HeltySkeletonKind.rows;

  final HeltySkeletonKind kind;

  @override
  Widget build(BuildContext context) {
    final blocks = _SkeletonBlocks(kind: kind);
    if (HeltyMotion.reduce(context)) return blocks;
    return _Pulsing(child: blocks);
  }
}

class _Pulsing extends StatefulWidget {
  const _Pulsing({required this.child});

  final Widget child;

  @override
  State<_Pulsing> createState() => _PulsingState();
}

class _PulsingState extends State<_Pulsing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 0.9,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(opacity: _opacity, child: widget.child),
    );
  }
}

class _SkeletonBlocks extends StatelessWidget {
  const _SkeletonBlocks({required this.kind});

  final HeltySkeletonKind kind;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08);
    return LayoutBuilder(
      builder: (context, constraints) {
        final rowsOnly = kind == HeltySkeletonKind.rows;
        final bounded = constraints.maxHeight.isFinite;
        final chrome = rowsOnly
            ? 16.0
            : kind == HeltySkeletonKind.queue
            ? 170.0
            : 120.0;
        final room = bounded ? constraints.maxHeight - chrome : 320.0;
        final rows = (room / 60).floor().clamp(1, 6);
        return Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!rowsOnly) ...[
                _bar(color, width: 180, height: 18),
                const SizedBox(height: 14),
                _kpis(color),
                const SizedBox(height: 14),
              ],
              if (kind == HeltySkeletonKind.queue) ...[
                _bar(color, height: 40),
                const SizedBox(height: 12),
              ],
              if (kind == HeltySkeletonKind.dashboard)
                SizedBox(
                  height: room.clamp(80, 220),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _block(color)),
                      const SizedBox(width: 10),
                      Expanded(child: _block(color)),
                    ],
                  ),
                )
              else
                ...[
                  for (var i = 0; i < rows; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _bar(color, height: 52),
                  ],
                ],
            ],
          ),
        );
      },
    );
  }

  Widget _kpis(Color color) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final count = wide ? 4 : 2;
        return Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _bar(color, height: 72)),
            ],
          ],
        );
      },
    );
  }

  Widget _bar(Color color, {double? width, required double height}) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _block(Color color) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
