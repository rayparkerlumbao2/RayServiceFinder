import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'motion_widgets.dart';

enum ButtonVariant { primary, secondary, outline, danger }

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final double height;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = true,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color fgColor;
    BorderSide? border;

    switch (variant) {
      case ButtonVariant.primary:
        bgColor = AppColors.primary;
        fgColor = Colors.white;
        border = null;
        break;
      case ButtonVariant.secondary:
        bgColor = AppColors.accentTeal;
        fgColor = Colors.white;
        border = null;
        break;
      case ButtonVariant.outline:
        bgColor = Colors.transparent;
        fgColor = AppColors.textPrimary;
        border = BorderSide(color: AppColors.cardBorder, width: 1);
        break;
      case ButtonVariant.danger:
        bgColor = AppColors.errorLight;
        fgColor = AppColors.error;
        border = null;
        break;
    }

    final childWidget = isLoading
        ? SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          )
        : Row(
            mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fgColor),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );

    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      elevation: 0,
      shadowColor: Colors.transparent,
      side: border,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 16),
    );

    if (isFullWidth) {
      return PressScale(
        enabled: !isLoading && onPressed != null,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: ElevatedButton(
            style: buttonStyle,
            onPressed: isLoading ? null : onPressed,
            child: childWidget,
          ),
        ),
      );
    }

    return PressScale(
      enabled: !isLoading && onPressed != null,
      child: SizedBox(
        height: height,
        child: ElevatedButton(
          style: buttonStyle,
          onPressed: isLoading ? null : onPressed,
          child: childWidget,
        ),
      ),
    );
  }
}
