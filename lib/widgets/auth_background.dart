import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shared airy light-blue background with soft decorative corner blobs
/// used across authentication screens (Welcome, Sign In, Register).
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top-left decorative blobs
        Positioned(
          top: -60,
          left: -60,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.10),
            ),
          ),
        ),
        Positioned(
          top: -20,
          left: -20,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primarySoft.withValues(alpha: 0.08),
            ),
          ),
        ),

        // Bottom-right decorative blobs
        Positioned(
          bottom: -50,
          right: -60,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          right: -30,
          child: Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryLight.withValues(alpha: 0.6),
            ),
          ),
        ),

        SafeArea(child: child),
      ],
    );
  }
}
