import 'package:material_ui/material_ui.dart';

import 'app_motion.dart';

/// Horizontal drill-down page transition used for hierarchical navigation
/// across both Resident and Provider flows.
///
/// - Incoming route slides in from the right (`Offset(1, 0) -> Offset.zero`).
/// - Underlying route shifts left 30% (`Offset.zero -> Offset(-0.30, 0)`) while
///   dimming slightly (`0.0 -> 0.18` black scrim).
/// - Reverses smoothly when popping back, and supports swipe-from-left-edge
///   to go back following the finger.
/// - Respects "Reduce motion" by falling back to a simple 150ms fade.
class DrillDownPageTransitionsBuilder extends PageTransitionsBuilder {
  const DrillDownPageTransitionsBuilder();

  static final Animatable<Offset> _primarySlideTween = Tween<Offset>(
    begin: const Offset(1.0, 0.0),
    end: Offset.zero,
  );

  static final Animatable<Offset> _secondarySlideTween = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(AppMotion.drillDownParallaxFraction, 0.0),
  );

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final reduce = AppMotion.reduceMotion(context);

    final primaryCurved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.enterCurve,
      reverseCurve: AppMotion.exitCurve,
    );

    if (reduce) {
      return FadeTransition(opacity: primaryCurved, child: child);
    }

    final secondaryCurved = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.enterCurve,
      reverseCurve: AppMotion.exitCurve,
    );

    final textDirection = Directionality.of(context);

    // Outgoing (underlying) route: shift left 30% and dim slightly when a new
    // route is pushed on top.
    final underlyingWithDim = AnimatedBuilder(
      animation: secondaryCurved,
      builder: (context, innerChild) {
        final dimOpacity =
            (secondaryCurved.value * AppMotion.drillDownScrimOpacity)
                .clamp(0.0, AppMotion.drillDownScrimOpacity);
        return Stack(
          fit: StackFit.expand,
          children: [
            innerChild!,
            if (dimOpacity > 0.0)
              IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: dimOpacity),
                ),
              ),
          ],
        );
      },
      child: child,
    );

    final swipeableChild = route.canPop
        ? _SwipeBackWrapper(route: route, child: underlyingWithDim)
        : underlyingWithDim;

    return SlideTransition(
      position: _secondarySlideTween.animate(secondaryCurved),
      textDirection: textDirection,
      child: SlideTransition(
        position: _primarySlideTween.animate(primaryCurved),
        textDirection: textDirection,
        child: swipeableChild,
      ),
    );
  }
}

/// Interactive left-edge horizontal swipe-to-pop wrapper that follows the finger.
class _SwipeBackWrapper extends StatefulWidget {
  final PageRoute<dynamic> route;
  final Widget child;

  const _SwipeBackWrapper({required this.route, required this.child});

  @override
  State<_SwipeBackWrapper> createState() => _SwipeBackWrapperState();
}

class _SwipeBackWrapperState extends State<_SwipeBackWrapper>
    with SingleTickerProviderStateMixin {
  static const double _edgeWidth = 28.0;
  double _dragDx = 0.0;
  bool _isDragging = false;
  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: AppMotion.microDuration,
    )..addListener(() {
        if (_snapAnimation != null) {
          setState(() => _dragDx = _snapAnimation!.value);
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.route.canPop) return;
    _snapController.stop();
    setState(() => _isDragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;
    final next = (_dragDx + details.delta.dx).clamp(0.0, double.infinity);
    setState(() => _dragDx = next);
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    final width = MediaQuery.sizeOf(context).width;
    final velocity = details.primaryVelocity ?? 0.0;
    final shouldPop = _dragDx > width * 0.32 || velocity > 350;

    setState(() => _isDragging = false);
    if (shouldPop && widget.route.canPop) {
      _dragDx = 0.0;
      Navigator.of(context).maybePop();
    } else {
      _snapAnimation = Tween<double>(begin: _dragDx, end: 0.0).animate(
        CurvedAnimation(parent: _snapController, curve: AppMotion.enterCurve),
      );
      _snapController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Transform.translate(
          offset: Offset(_dragDx, 0),
          child: widget.child,
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: _edgeWidth,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: _onDragStart,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
          ),
        ),
      ],
    );
  }
}
