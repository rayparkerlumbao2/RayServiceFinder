import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Adds a subtle press-down scale ([AppMotion.pressScale]) to any tappable card
/// or button without intercepting child tap gestures.
class PressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? AppMotion.pressScale : 1.0,
        duration: AppMotion.duration(context, AppMotion.microDuration),
        curve: AppMotion.microCurve,
        child: widget.child,
      ),
    );
  }
}

/// Fades in and rises 16px with a 50ms stagger (capped at 6 items) when first
/// built or when its [Key] changes (e.g. on filter change).
class StaggeredListItem extends StatefulWidget {
  final int index;
  final Widget child;

  const StaggeredListItem({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<StaggeredListItem> createState() => _StaggeredListItemState();
}

class _StaggeredListItemState extends State<StaggeredListItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  Timer? _delayTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.listItemDuration,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.enterCurve,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduce = AppMotion.reduceMotion(context);
    _controller.duration = AppMotion.duration(
      context,
      AppMotion.listItemDuration,
    );

    if (reduce) {
      _controller.forward();
      return;
    }

    final cappedIndex = widget.index.clamp(0, AppMotion.listStaggerCap);
    final delay = AppMotion.listStaggerDelay * cappedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        final t = _curved.value;
        final dy = reduce ? 0.0 : (1.0 - t) * AppMotion.listItemSlideY;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Cross-fades list content smoothly whenever a filter key changes.
class AnimatedFilterContent extends StatelessWidget {
  final Object filterKey;
  final Widget child;

  const AnimatedFilterContent({
    super.key,
    required this.filterKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.listItemDuration),
      switchInCurve: AppMotion.enterCurve,
      switchOutCurve: AppMotion.exitCurve,
      child: KeyedSubtree(
        key: ValueKey(filterKey),
        child: child,
      ),
    );
  }
}

/// Descriptor for a single chip inside [SlidingChipBar].
class SlidingChipItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const SlidingChipItem({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Filter chip row with a smoothly sliding blue highlight pill behind the
/// selected chip.
class SlidingChipBar<T> extends StatefulWidget {
  final List<SlidingChipItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  const SlidingChipBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<SlidingChipBar<T>> createState() => _SlidingChipBarState<T>();
}

class _SlidingChipBarState<T> extends State<SlidingChipBar<T>> {
  final GlobalKey _rowKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  double _pillLeft = 0;
  double _pillWidth = 0;
  bool _hasMeasured = false;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSelected());
  }

  @override
  void didUpdateWidget(covariant SlidingChipBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSelected());
  }

  void _measureSelected() {
    if (!mounted) return;
    final idx = widget.items.indexWhere((i) => i.value == widget.selectedValue);
    if (idx < 0 || idx >= _itemKeys.length) return;

    final rowBox = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (rowBox == null || itemBox == null || !itemBox.hasSize) return;

    final itemOrigin = itemBox.localToGlobal(Offset.zero, ancestor: rowBox);
    final newLeft = itemOrigin.dx;
    final newWidth = itemBox.size.width;

    if (!_hasMeasured ||
        (_pillLeft - newLeft).abs() > 0.5 ||
        (_pillWidth - newWidth).abs() > 0.5) {
      setState(() {
        _pillLeft = newLeft;
        _pillWidth = newWidth;
        _hasMeasured = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, AppMotion.chipSlideDuration);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      child: Stack(
        children: [
          if (_hasMeasured)
            AnimatedPositioned(
              duration: duration,
              curve: AppMotion.enterCurve,
              left: _pillLeft,
              top: 0,
              bottom: 0,
              width: _pillWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primarySoft, AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            key: _rowKey,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < widget.items.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _buildChip(i, widget.items[i], duration),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(int index, SlidingChipItem<T> item, Duration duration) {
    final isSelected = item.value == widget.selectedValue;
    return PressScale(
      child: GestureDetector(
        key: _itemKeys[index],
        onTap: () => widget.onSelected(item.value),
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.enterCurve,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: (isSelected && _hasMeasured)
                ? Colors.transparent
                : (isSelected ? AppColors.primary : AppColors.surface),
            borderRadius: BorderRadius.circular(24),
            border: isSelected
                ? null
                : Border.all(color: AppColors.cardBorder.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.icon != null) ...[
                Icon(
                  item.icon,
                  size: 15,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cross-fades and slightly scales status badges when a request status changes.
class AnimatedStatusBadge extends StatelessWidget {
  final Object statusKey;
  final Widget child;

  const AnimatedStatusBadge({
    super.key,
    required this.statusKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.microDuration),
      switchInCurve: AppMotion.enterCurve,
      switchOutCurve: AppMotion.exitCurve,
      transitionBuilder: (widget, animation) {
        if (reduce) {
          return FadeTransition(opacity: animation, child: widget);
        }
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(animation),
            child: widget,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(statusKey),
        child: child,
      ),
    );
  }
}

/// Soft pulsing green online dot. Falls back to a static dot when Reduce Motion
/// is enabled.
class PulsingOnlineDot extends StatefulWidget {
  final double size;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final bool isOnline;

  const PulsingOnlineDot({
    super.key,
    this.size = 10,
    this.color = const Color(0xFF10B981),
    this.borderColor = Colors.white,
    this.borderWidth = 2,
    this.isOnline = true,
  });

  @override
  State<PulsingOnlineDot> createState() => _PulsingOnlineDotState();
}

class _PulsingOnlineDotState extends State<PulsingOnlineDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.pulseDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant PulsingOnlineDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final reduce = AppMotion.reduceMotion(context);
    if (widget.isOnline && !reduce) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      _controller.stop();
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOnline || AppMotion.reduceMotion(context)) {
      return _dot(1.0);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final scale = 1.0 + (_controller.value * 0.18);
        return _dot(scale);
      },
    );
  }

  Widget _dot(double scale) {
    return Transform.scale(
      scale: scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.borderColor,
            width: widget.borderWidth,
          ),
        ),
      ),
    );
  }
}

/// Smooth toggle switch where the thumb slides smoothly while the track color
/// cross-fades.
class SmoothSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;

  const SmoothSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, AppMotion.microDuration);
    final onTrack = activeColor ?? AppColors.primary;
    final offTrack = AppColors.textMuted.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        toggled: value,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.enterCurve,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? onTrack : offTrack,
            borderRadius: BorderRadius.circular(16),
          ),
          child: AnimatedAlign(
            duration: duration,
            curve: AppMotion.enterCurve,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shimmer placeholder block using transform/opacity animation.
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.shimmerDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = AppColors.surfaceSubtle;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = 0.45 + (_controller.value * 0.45);
        return Opacity(
          opacity: alpha,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: baseColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
          ),
        );
      },
    );
  }
}

/// Shimmer skeleton matching the Provider Dashboard cards.
class ProviderDashboardSkeleton extends StatelessWidget {
  const ProviderDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ShimmerBox(width: 56, height: 56, borderRadius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBox(width: 160, height: 18, borderRadius: 8),
                      SizedBox(height: 8),
                      ShimmerBox(width: 110, height: 13, borderRadius: 6),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: const [
                Expanded(child: ShimmerBox(height: 92, borderRadius: 18)),
                SizedBox(width: 12),
                Expanded(child: ShimmerBox(height: 92, borderRadius: 18)),
              ],
            ),
            const SizedBox(height: 18),
            const ShimmerBox(height: 110, borderRadius: 18),
            const SizedBox(height: 14),
            const ShimmerBox(height: 88, borderRadius: 18),
            const SizedBox(height: 12),
            const ShimmerBox(height: 88, borderRadius: 18),
          ],
        ),
      ),
    );
  }
}

/// Shimmer skeleton matching the Provider Services List cards.
class ProviderServicesSkeleton extends StatelessWidget {
  const ProviderServicesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            ShimmerBox(width: 150, height: 26, borderRadius: 8),
            SizedBox(height: 18),
            ShimmerBox(height: 104, borderRadius: 18),
            SizedBox(height: 12),
            ShimmerBox(height: 104, borderRadius: 18),
            SizedBox(height: 12),
            ShimmerBox(height: 104, borderRadius: 18),
          ],
        ),
      ),
    );
  }
}

/// Shows a confirmation or info dialog with a fade + scale-in from 0.95
/// (or a simple 150ms fade when Reduce Motion is active).
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduce = AppMotion.reduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: AppMotion.duration(context, AppMotion.dialogDuration),
    pageBuilder: (ctx, animation, secondaryAnimation) => builder(ctx),
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enterCurve,
        reverseCurve: AppMotion.exitCurve,
      );
      if (reduce) {
        return FadeTransition(opacity: curved, child: child);
      }
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: AppMotion.dialogStartScale,
            end: 1.0,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Shows a bottom sheet that slides up over a fading dim backdrop and can be
/// dismissed by swiping down or tapping the backdrop.
Future<T?> showAppModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  final duration = AppMotion.duration(context, AppMotion.sheetDuration);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: backgroundColor ?? AppColors.surface,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: shape ??
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
    sheetAnimationStyle: AnimationStyle(
      duration: duration,
      reverseDuration: duration,
      curve: AppMotion.enterCurve,
      reverseCurve: AppMotion.exitCurve,
    ),
    builder: builder,
  );
}
