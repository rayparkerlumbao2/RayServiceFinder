import 'package:material_ui/material_ui.dart';

import '../models/provider_model.dart';
import '../theme/app_colors.dart';
import 'motion_widgets.dart';
import 'profile_avatar.dart';

class ProviderCard extends StatelessWidget {
  final ProviderModel provider;
  final VoidCallback onTap;
  final VoidCallback? onContactTap;

  const ProviderCard({
    super.key,
    required this.provider,
    required this.onTap,
    this.onContactTap,
  });

  @override
  Widget build(BuildContext context) {
    String pricePreview = 'Negotiable';
    bool isNegotiable = false;
    if (provider.services.isNotEmpty) {
      final firstService = provider.services.first;
      if (firstService.isNegotiable) {
        pricePreview = 'Negotiable';
        isNegotiable = true;
      } else {
        pricePreview = firstService.formattedPrice;
      }
    }

    final hasNewBadge = provider.badges.any(
      (b) => b.toLowerCase().trim() == 'new',
    );

    return PressScale(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A0F172A),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar with pulsing online indicator
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Hero(
                        tag: 'provider_avatar_${provider.id}',
                        child: ProfileAvatar(
                          userId: provider.id,
                          photoUrl: provider.photoUrl,
                          radius: 23,
                          isProvider: true,
                          initials: provider.avatarInitials,
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                      if (provider.isAvailable)
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: PulsingOnlineDot(
                            size: 10,
                            borderColor: Colors.white,
                            borderWidth: 2,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(width: 14),

                  // Name, Business & Location
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Name row + optional 'New' badge
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Hero(
                                tag: 'provider_name_${provider.id}',
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: Text(
                                    provider.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          if (hasNewBadge) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.badgeBlue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'New',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.badgeBlueText,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 3),

                      // Business / Specialty subtitle (allows wrap to 2 lines)
                      Text(
                        provider.businessName,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const SizedBox(height: 4),

                      // Location with subtle pin icon
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              provider.location,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Price + Chevron
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isNegotiable)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Negotiable',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'from',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            pricePreview,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ],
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
