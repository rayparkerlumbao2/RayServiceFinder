import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// Data model for a single tab in [AppBottomNav].
class AppBottomNavItem {
  final IconData icon;
  final String label;
  final int badgeCount;

  const AppBottomNavItem({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// Floating pill-style bottom navigation bar.
///
/// All tabs render as icon-only buttons; a single primary-colored pill slides
/// smoothly with a slight overshoot to the newly selected tab while its icon
/// gently scales up. Adapts automatically to any number of tabs.
class AppBottomNav extends StatelessWidget {
  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isHidden;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.isHidden = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final reduce = AppMotion.reduceMotion(context);
    final pillDuration = AppMotion.duration(context, AppMotion.navPillDuration);
    final hideDuration = AppMotion.duration(context, AppMotion.drillDownDuration);

    return AnimatedSlide(
      offset: isHidden ? const Offset(0, 1.4) : Offset.zero,
      duration: hideDuration,
      curve: isHidden ? AppMotion.exitCurve : AppMotion.enterCurve,
      child: AnimatedOpacity(
        opacity: isHidden ? 0.0 : 1.0,
        duration: hideDuration,
        child: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.28
                        : 0.10,
                  ),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slotWidth =
                    items.isEmpty ? 0.0 : constraints.maxWidth / items.length;
                final clampedIndex =
                    items.isEmpty ? 0 : currentIndex.clamp(0, items.length - 1);

                return Stack(
                  children: [
                    if (items.isNotEmpty)
                      AnimatedPositioned(
                        duration: pillDuration,
                        curve: reduce
                            ? AppMotion.enterCurve
                            : AppMotion.navOvershootCurve,
                        left: clampedIndex * slotWidth,
                        top: 0,
                        bottom: 0,
                        width: slotWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        for (int i = 0; i < items.length; i++)
                          Expanded(
                            child: _buildTabItem(
                              context: context,
                              item: items[i],
                              isSelected: i == currentIndex,
                              onPressed: () => onTap(i),
                              duration: pillDuration,
                              reduce: reduce,
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required BuildContext context,
    required AppBottomNavItem item,
    required bool isSelected,
    required VoidCallback onPressed,
    required Duration duration,
    required bool reduce,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final iconColor =
        isSelected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;

    Widget iconWidget = Icon(
      item.icon,
      size: 22,
      color: iconColor,
    );

    if (item.badgeCount > 0) {
      iconWidget = Badge(
        label: AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.microDuration),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: reduce
                ? const AlwaysStoppedAnimation(1.0)
                : Tween<double>(begin: 1.35, end: 1.0).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: AppMotion.enterCurve,
                    ),
                  ),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: Text(
            '${item.badgeCount}',
            key: ValueKey(item.badgeCount),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: colorScheme.onError,
            ),
          ),
        ),
        backgroundColor: colorScheme.error,
        child: iconWidget,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.badgeCount > 0
          ? '${item.label}, ${item.badgeCount} unread'
          : item.label,
      child: Tooltip(
        message: item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(
              height: 48,
              child: Center(
                child: AnimatedScale(
                  scale: (isSelected && !reduce)
                      ? AppMotion.navIconActiveScale
                      : 1.0,
                  duration: duration,
                  curve: reduce
                      ? AppMotion.enterCurve
                      : AppMotion.navOvershootCurve,
                  child: iconWidget,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
