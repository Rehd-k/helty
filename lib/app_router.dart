import 'package:auto_route/auto_route.dart';
import 'package:helty/app_router.gr.dart';
import 'package:helty/src/billings/billing_leave_guard.dart';
import 'package:helty/src/core/guards/auth_guard.dart';
import 'package:helty/src/motion/motion.dart';
import 'package:helty/src/routing/product_routes.dart';
import 'package:helty/src/routing/route_groups/shared_routes.dart';

@AutoRouterConfig(replaceInRouteName: 'Screen|Page,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => HeltyRouteTypes.fadeThrough;

  @override
  List<AutoRouteGuard> get guards => const [BillingLeaveGuard()];

  @override
  List<AutoRoute> get routes => [
    // ── Auth routes (no guard) ───────────────────────────────────────
    ...sharedAuthRoutes(),

    // ── Protected shell (product-composed children) ──────────────────
    AutoRoute(
      page: HomeRoute.page,
      guards: [const AuthGuard()],
      type: HeltyRouteTypes.fadeScale,
      children: ProductRoutes.homeChildren(),
    ),
    AutoRoute(
      page: DisplayBoardRoute.page,
      guards: [const AuthGuard()],
      type: HeltyRouteTypes.fadeScale,
    ),

    // patient form is shown separately (modal/push)
  ];
}
