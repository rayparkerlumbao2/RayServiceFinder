import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// Displays one active tab from [children] at [currentIndex] while keeping all
/// tab subtrees alive (preserving scroll positions).
///
/// When [currentIndex] changes, the outgoing tab fades out while the incoming
/// tab simultaneously fades in, rises 14px, and nudges slightly horizontally
/// in the direction of tab movement over 220ms.
///
/// Respects "Reduce motion" by falling back to a simple 150ms fade.
class AnimatedTabStack extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const AnimatedTabStack({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  @override
  State<AnimatedTabStack> createState() => _AnimatedTabStackState();
}

class _AnimatedTabStackState extends State<AnimatedTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  late int _currentIndex;
  int? _previousIndex;
  int _direction = 1; // +1 = moving right, -1 = moving left

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.tabDuration,
      value: 1.0,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.enterCurve,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _previousIndex != null) {
        setState(() => _previousIndex = null);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.duration(context, AppMotion.tabDuration);
  }

  @override
  void didUpdateWidget(covariant AnimatedTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != _currentIndex) {
      _previousIndex = _currentIndex;
      _direction = widget.currentIndex > _currentIndex ? 1 : -1;
      _currentIndex = widget.currentIndex;
      _controller.duration = AppMotion.duration(context, AppMotion.tabDuration);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final t = _curved.value;
        final isAnimating = _previousIndex != null && _controller.isAnimating;

        return Stack(
          fit: StackFit.expand,
          children: [
            for (int i = 0; i < widget.children.length; i++)
              _buildChild(i, t, isAnimating, reduce),
          ],
        );
      },
    );
  }

  Widget _buildChild(int index, double t, bool isAnimating, bool reduce) {
    final isIncoming = index == _currentIndex;
    final isOutgoing = isAnimating && index == _previousIndex;

    if (!isIncoming && !isOutgoing) {
      return Offstage(
        offstage: true,
        child: TickerMode(
          enabled: false,
          child: widget.children[index],
        ),
      );
    }

    if (isOutgoing) {
      final outDx = reduce
          ? 0.0
          : -_direction * AppMotion.tabDirectionNudgeX * t;
      return IgnorePointer(
        ignoring: true,
        child: Opacity(
          opacity: (1.0 - t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(outDx, 0),
            child: widget.children[index],
          ),
        ),
      );
    }

    // Incoming tab: cross-fade in + 14px upward slide + slight directional nudge
    final dy = reduce ? 0.0 : (1.0 - t) * AppMotion.tabSlideOffsetY;
    final inDx = reduce
        ? 0.0
        : _direction * AppMotion.tabDirectionNudgeX * (1.0 - t);
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(inDx, dy),
        child: widget.children[index],
      ),
    );
  }
}
