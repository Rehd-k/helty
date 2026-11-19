import 'package:flutter/widgets.dart';

import 'helty_motion.dart';

/// Scales to 0.98 while a pointer is down, then eases back.
class HeltyPressable extends StatefulWidget {
  const HeltyPressable({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<HeltyPressable> createState() => _HeltyPressableState();
}

class _HeltyPressableState extends State<HeltyPressable> {
  var _down = false;

  void _setDown(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = HeltyMotion.reduce(context);
    final pressed = widget.enabled && _down && !reduce;
    return Listener(
      onPointerDown: widget.enabled ? (_) => _setDown(true) : null,
      onPointerUp: widget.enabled ? (_) => _setDown(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setDown(false) : null,
      child: AnimatedScale(
        scale: pressed ? 0.98 : 1,
        duration: reduce ? Duration.zero : HeltyMotion.press,
        curve: HeltyMotion.enter,
        child: widget.child,
      ),
    );
  }
}
