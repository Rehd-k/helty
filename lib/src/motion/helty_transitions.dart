import 'package:animations/animations.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../helper/theme.dart';
import 'helty_motion.dart';

enum HeltyTransitionKind { fadeThrough, sharedAxisX, fadeScale }

/// Route types for [AppRouter]. Child routes inherit [fadeThrough] unless a
/// screen is a step deeper into the same task.
abstract final class HeltyRouteTypes {
  static final fadeThrough = RouteType.custom(
    duration: HeltyMotion.page,
    reverseDuration: HeltyMotion.reverse,
    customRouteBuilder: _fadeThrough,
  );

  static final sharedAxisX = RouteType.custom(
    duration: HeltyMotion.shared,
    reverseDuration: HeltyMotion.reverse,
    customRouteBuilder: _sharedAxisX,
  );

  static final fadeScale = RouteType.custom(
    duration: HeltyMotion.page,
    reverseDuration: HeltyMotion.reverse,
    customRouteBuilder: _fadeScale,
  );
}

Route<T> _fadeThrough<T>(
  BuildContext _,
  Widget _,
  AutoRoutePage<T> page,
) {
  return HeltyMotionRoute<T>(
    page: page,
    kind: HeltyTransitionKind.fadeThrough,
  );
}

Route<T> _sharedAxisX<T>(
  BuildContext _,
  Widget _,
  AutoRoutePage<T> page,
) {
  return HeltyMotionRoute<T>(
    page: page,
    kind: HeltyTransitionKind.sharedAxisX,
  );
}

Route<T> _fadeScale<T>(
  BuildContext _,
  Widget _,
  AutoRoutePage<T> page,
) {
  return HeltyMotionRoute<T>(page: page, kind: HeltyTransitionKind.fadeScale);
}

/// Page route whose duration drops to zero when reduced motion is on.
///
/// The page widget is read from [AutoRoutePage] on each build so the screen
/// keeps updating after the route is created.
class HeltyMotionRoute<T> extends PageRoute<T> {
  HeltyMotionRoute({required AutoRoutePage<T> page, required this.kind})
    : super(
        settings: page,
        fullscreenDialog: page.fullscreenDialog,
        allowSnapshotting: page.allowSnapshotting,
      );

  final HeltyTransitionKind kind;

  bool _reducedMotion = false;
  Color? _fill;

  AutoRoutePage<T> get _page => settings as AutoRoutePage<T>;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get opaque => _page.opaque;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => _duration;

  @override
  Duration get reverseTransitionDuration => _reverseDuration;

  Duration get _duration {
    if (_reduced) return Duration.zero;
    return kind == HeltyTransitionKind.sharedAxisX
        ? HeltyMotion.shared
        : HeltyMotion.page;
  }

  Duration get _reverseDuration => _reduced ? Duration.zero : HeltyMotion.reverse;

  bool get _reduced => _reducedMotion;

  @override
  void install() {
    final nav = navigator;
    if (nav != null && nav.mounted) {
      _reducedMotion = MediaQuery.disableAnimationsOf(nav.context);
      _fill = AppShellTheme.of(nav.context).contentBackground;
    }
    super.install();
    _page.routeData.setAnimation(animation);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: _page.buildPage(context),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_reducedMotion) return child;
    final fill = _fill ?? const Color(0xFFFFFFFF);
    switch (kind) {
      case HeltyTransitionKind.fadeThrough:
        return FadeThroughTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          fillColor: fill,
          child: child,
        );
      case HeltyTransitionKind.sharedAxisX:
        return SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: SharedAxisTransitionType.horizontal,
          fillColor: fill,
          child: child,
        );
      case HeltyTransitionKind.fadeScale:
        return _FadeScaleTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: child,
        );
    }
  }
}

/// Tab body fade used by [AutoTabsRouter]. The router already curves [animation].
Widget heltyTabFade(
  BuildContext context,
  Widget child,
  Animation<double> animation,
) {
  if (HeltyMotion.reduce(context)) return child;
  return FadeTransition(opacity: animation, child: child);
}

/// 0.98 scale and fade. Reads the animation value directly so the route
/// builder can run every frame without allocating curved animations.
class _FadeScaleTransition extends StatelessWidget {
  const _FadeScaleTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        final t = HeltyMotion.enter.transform(animation.value);
        final covered = secondaryAnimation.value;
        final opacity = (t * (1 - covered)).clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: 0.98 + (0.02 * t),
            child: child,
          ),
        );
      },
    );
  }
}

/// Right-edge panel slide that owns its curved animation.
class HeltyEdgeSlide extends StatefulWidget {
  const HeltyEdgeSlide({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  State<HeltyEdgeSlide> createState() => _HeltyEdgeSlideState();
}

class _HeltyEdgeSlideState extends State<HeltyEdgeSlide> {
  late CurvedAnimation _curved;
  late Animation<Offset> _position;

  @override
  void initState() {
    super.initState();
    _bind(widget.animation);
  }

  @override
  void didUpdateWidget(HeltyEdgeSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curved.dispose();
      _bind(widget.animation);
    }
  }

  void _bind(Animation<double> animation) {
    _curved = CurvedAnimation(
      parent: animation,
      curve: HeltyMotion.enter,
      reverseCurve: HeltyMotion.exit,
    );
    _position = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(_curved);
  }

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (HeltyMotion.reduce(context)) return widget.child;
    return SlideTransition(position: _position, child: widget.child);
  }
}

/// Dialog scale used by the pay-bill overlay.
class HeltyDialogScale extends StatefulWidget {
  const HeltyDialogScale({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  State<HeltyDialogScale> createState() => _HeltyDialogScaleState();
}

class _HeltyDialogScaleState extends State<HeltyDialogScale> {
  late CurvedAnimation _curved;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _bind(widget.animation);
  }

  @override
  void didUpdateWidget(HeltyDialogScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curved.dispose();
      _bind(widget.animation);
    }
  }

  void _bind(Animation<double> animation) {
    _curved = CurvedAnimation(
      parent: animation,
      curve: HeltyMotion.enter,
      reverseCurve: HeltyMotion.exit,
    );
    _scale = Tween<double>(begin: 0.98, end: 1).animate(_curved);
  }

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (HeltyMotion.reduce(context)) return widget.child;
    return FadeTransition(
      opacity: _curved,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
