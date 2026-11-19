import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'helty_motion.dart';

/// Turns staggered entrance off after the first frame.
///
/// Wrap a list that rebuilds on pagination. Items built on later frames
/// appear in place. Items from the first frame keep the animation they
/// already started.
class HeltyEntranceScope extends StatefulWidget {
  const HeltyEntranceScope({super.key, required this.child});

  final Widget child;

  @override
  State<HeltyEntranceScope> createState() => _HeltyEntranceScopeState();
}

class _HeltyEntranceScopeState extends State<HeltyEntranceScope> {
  var _live = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _live = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _HeltyEntranceData(live: _live, child: widget.child);
  }
}

class _HeltyEntranceData extends InheritedWidget {
  const _HeltyEntranceData({required this.live, required super.child});

  final bool live;

  static bool liveOf(BuildContext context) {
    final data = context.dependOnInheritedWidgetOfExactType<_HeltyEntranceData>();
    return data?.live ?? true;
  }

  @override
  bool updateShouldNotify(_HeltyEntranceData oldWidget) => live != oldWidget.live;
}

/// One-shot fade and 8px rise. [index] staggers the start, capped at
/// [HeltyMotion.staggerCap].
///
/// The decision to play is latched the first time this element is mounted,
/// so a later rebuild does not restart or cancel it. Hits are not blocked.
class HeltyEntrance extends StatefulWidget {
  const HeltyEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<HeltyEntrance> createState() => _HeltyEntranceState();
}

class _HeltyEntranceState extends State<HeltyEntrance> {
  bool? _play;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play ??=
        !HeltyMotion.reduce(context) && _HeltyEntranceData.liveOf(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_play != true) return widget.child;
    final step = widget.index.clamp(0, HeltyMotion.staggerCap - 1);
    return widget.child
        .animate(delay: HeltyMotion.stagger * step)
        .fadeIn(duration: HeltyMotion.small, curve: HeltyMotion.enter)
        .moveY(
          begin: 8,
          end: 0,
          duration: HeltyMotion.small,
          curve: HeltyMotion.enter,
          transformHitTests: true,
        );
  }
}
