import 'package:material_ui/material_ui.dart';

/// Centralized motion tokens shared across both Resident and Provider flows.
///
/// Every transition duration stays within 200-350ms (falling back to a simple
/// 150ms fade when the device's "Reduce motion" accessibility setting is on).
class AppMotion {
  AppMotion._();

  // ── Durations ─────────────────────────────────────────────────────────────
  static const Duration reducedDuration = Duration(milliseconds: 150);
  static const Duration tabDuration = Duration(milliseconds: 220);
  static const Duration navPillDuration = Duration(milliseconds: 250);
  static const Duration listItemDuration = Duration(milliseconds: 250);
  static const Duration listStaggerDelay = Duration(milliseconds: 50);
  static const Duration chipSlideDuration = Duration(milliseconds: 240);
  static const Duration drillDownDuration = Duration(milliseconds: 300);
  static const Duration sheetDuration = Duration(milliseconds: 280);
  static const Duration dialogDuration = Duration(milliseconds: 220);
  static const Duration microDuration = Duration(milliseconds: 200);
  static const Duration pulseDuration = Duration(milliseconds: 1500);
  static const Duration shimmerDuration = Duration(milliseconds: 1200);

  // ── Curves ────────────────────────────────────────────────────────────────
  static const Curve enterCurve = Curves.easeOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;

  /// Very slight overshoot for the active bottom-nav pill.
  static const Curve navOvershootCurve = Cubic(0.34, 1.20, 0.64, 1.0);
  static const Curve microCurve = Curves.easeOutCubic;

  // ── Distances & Scales ────────────────────────────────────────────────────
  static const double tabSlideOffsetY = 14.0;
  static const double tabDirectionNudgeX = 12.0;
  static const double listItemSlideY = 16.0;
  static const int listStaggerCap = 6;
  static const double drillDownParallaxFraction = -0.30;
  static const double drillDownScrimOpacity = 0.18;
  static const double navIconActiveScale = 1.15;
  static const double pressScale = 0.97;
  static const double dialogStartScale = 0.95;

  /// Whether the user has enabled "Reduce motion" on their device.
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Returns [normal] when motion is enabled, or [reducedDuration] (150ms)
  /// when "Reduce motion" is active.
  static Duration duration(BuildContext context, Duration normal) {
    return reduceMotion(context) ? reducedDuration : normal;
  }
}
