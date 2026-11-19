import 'package:flutter/widgets.dart';

/// Shared timing for Helty. Motion should feel immediate, not theatrical.
abstract final class HeltyMotion {
  static const press = Duration(milliseconds: 120);
  static const small = Duration(milliseconds: 200);
  static const page = Duration(milliseconds: 280);
  static const reverse = Duration(milliseconds: 240);
  static const shared = Duration(milliseconds: 360);
  static const stagger = Duration(milliseconds: 50);
  static const staggerCap = 6;

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const sharedAxis = Curves.easeInOutCubic;

  /// True when the platform asks for reduced motion.
  static bool reduce(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Hero tag shared by a patient row and the screen it opens.
  ///
  /// Returns null when [id] is empty so callers can skip the flight.
  static String? patientTag(String? id) {
    final trimmed = id?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return 'patient-avatar-$trimmed';
  }
}
