import 'package:material_ui/material_ui.dart';

import '../../models/inquiry_model.dart';
import '../../models/provider_model.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/motion_widgets.dart';
import '../../widgets/profile_avatar.dart';

class JobDetailsScreen extends StatelessWidget {
  final InquiryModel inquiry;

  const JobDetailsScreen({super.key, required this.inquiry});

  String _initialsFor(String name) {
    final parts = name.trim().split(' ').where((w) => w.isNotEmpty).take(2);
    final res = parts.map((w) => w[0].toUpperCase()).join();
    return res.isEmpty ? 'U' : res;
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'Completed';
      case 'declined':
        return 'Declined';
      case 'in review':
        return 'In Progress';
      case 'submitted':
      default:
        return 'Pending';
    }
  }

  Color _statusColor(String label) {
    switch (label) {
      case 'Completed':
        return AppColors.success;
      case 'In Progress':
        return AppColors.success;
      case 'Declined':
        return AppColors.error;
      case 'Pending':
      default:
        return AppColors.primary;
    }
  }

  InquiryModel _resolveLatestInquiry(AppState appState) {
    final list = appState.isProviderLoggedIn
        ? appState.getProviderInquiries(inquiry.providerId)
        : appState.getResidentInquiries();
    for (final item in list) {
      if (item.id == inquiry.id) return item;
    }
    return inquiry;
  }

  String _resolvePriceText(ProviderModel? provider, String serviceTitle) {
    if (provider == null || provider.services.isEmpty) {
      return 'Negotiable';
    }
    ServiceModel? matched;
    final target = serviceTitle.trim().toLowerCase();
    for (final s in provider.services) {
      if (s.title.trim().toLowerCase() == target) {
        matched = s;
        break;
      }
    }
    final service = matched ?? provider.services.first;
    if (service.isNegotiable) return 'Negotiable';
    final unit = service.priceUnit.trim().isNotEmpty
        ? service.priceUnit.trim()
        : 'flat rate';
    return '${service.formattedPrice} $unit';
  }

  String _resolveLocationText(ProviderModel? provider, AppState appState) {
    if (provider != null && provider.location.trim().isNotEmpty) {
      return provider.location.trim();
    }
    final addr = appState.currentUser?.address?.trim() ?? '';
    return addr.isNotEmpty ? addr : 'Location not specified';
  }

  void _confirmClearChat(
    BuildContext context,
    AppState appState,
    String inquiryId,
  ) {
    showAppDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Clear chat history?'),
        content: Text(
          'This will delete all messages in this conversation while keeping the chat in your list.',
          style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await appState.clearChatHistory(inquiryId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chat history cleared.')),
                );
              }
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteConversation(
    BuildContext context,
    AppState appState,
    String inquiryId,
  ) {
    showAppDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete conversation?'),
        content: Text(
          'This will permanently remove this chat from your list.',
          style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              appState.deleteInquiry(inquiryId);
              Navigator.pop(ctx); // close dialog
              Navigator.pop(context); // close JobDetailsScreen
              Navigator.pop(context); // close ChatScreen back to Messages
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Conversation deleted.')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showLeaveReviewDialog(BuildContext context, String partyName) {
    int selectedStars = 5;
    final commentController = TextEditingController();
    showAppDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text('Review $partyName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int star = 1; star <= 5; star++)
                    IconButton(
                      onPressed: () =>
                          setDialogState(() => selectedStars = star),
                      icon: Icon(
                        star <= selectedStars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFF59E0B),
                        size: 30,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Share your experience (optional)...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Thanks! Your $selectedStars-star review was submitted.',
                    ),
                  ),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final reportController = TextEditingController();
    showAppDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Report a problem'),
        content: TextField(
          controller: reportController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Describe the issue you encountered...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report submitted. Our team will review it.'),
                ),
              );
            },
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final current = _resolveLatestInquiry(appState);
    final isProvider = appState.isProviderLoggedIn;
    final otherName = isProvider ? current.residentName : current.providerName;
    final otherInitials = _initialsFor(otherName);
    final statusLabel = _statusLabel(current.status);
    final statusColor = _statusColor(statusLabel);

    final provider = appState.getProviderById(current.providerId);
    final scheduleText = current.preferredSchedule.trim().isNotEmpty
        ? current.preferredSchedule.trim()
        : current.formattedDate;
    final priceText = _resolvePriceText(provider, current.serviceTitle);
    final locationText = _resolveLocationText(provider, appState);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Top Bar ──────────────────────────────────────────────────
              Row(
                children: [
                  PressScale(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.cardBorder.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 24,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Job details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Centered Avatar + Name + Status ──────────────────────────
              StaggeredListItem(
                index: 0,
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ProfileAvatar(
                          userId: !isProvider ? current.providerId : null,
                          radius: 38,
                          isProvider: !isProvider,
                          initials: otherInitials,
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primary,
                        ),
                        const Positioned(
                          right: 2,
                          bottom: 2,
                          child: PulsingOnlineDot(
                            size: 13,
                            borderColor: Colors.white,
                            borderWidth: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      otherName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      current.serviceTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedStatusBadge(
                      statusKey: statusLabel,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (statusLabel == 'Completed') ...[
                              Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: statusColor,
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Card 1: Schedule, Price, Location ────────────────────────
              StaggeredListItem(
                index: 1,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.cardBorder.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    children: [
                      _infoRow(
                        iconWidget: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        iconBg: AppColors.primaryLight,
                        label: 'Schedule',
                        value: scheduleText,
                      ),
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: AppColors.cardBorder.withValues(alpha: 0.6),
                      ),
                      _infoRow(
                        iconWidget: Text(
                          '₱',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        iconBg: AppColors.primaryLight,
                        label: 'Price',
                        value: priceText,
                      ),
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: AppColors.cardBorder.withValues(alpha: 0.6),
                      ),
                      _infoRow(
                        iconWidget: Icon(
                          Icons.location_on_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                        iconBg: AppColors.primaryLight,
                        label: 'Location',
                        value: locationText,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ── Card 2: Clear Chat History & Delete Conversation ─────────
              StaggeredListItem(
                index: 2,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.cardBorder.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    children: [
                      PressScale(
                        child: InkWell(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(18),
                          ),
                          onTap: () => _confirmClearChat(
                            context,
                            appState,
                            current.id,
                          ),
                          child: _actionRow(
                            icon: Icons.cleaning_services_outlined,
                            iconColor: AppColors.primary,
                            iconBg: AppColors.primaryLight,
                            title: 'Clear chat history',
                            titleColor: AppColors.textPrimary,
                            subtitle: 'Delete all messages, keep chat',
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: AppColors.cardBorder.withValues(alpha: 0.6),
                      ),
                      PressScale(
                        child: InkWell(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(18),
                          ),
                          onTap: () => _confirmDeleteConversation(
                            context,
                            appState,
                            current.id,
                          ),
                          child: _actionRow(
                            icon: Icons.delete_outline_rounded,
                            iconColor: AppColors.error,
                            iconBg: AppColors.errorLight,
                            title: 'Delete conversation',
                            titleColor: AppColors.error,
                            subtitle: 'Remove this chat from your list',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ── Leave a review button ────────────────────────────────────
              StaggeredListItem(
                index: 3,
                child: PressScale(
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.star_border_rounded, size: 20),
                      label: const Text(
                        'Leave a review',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () =>
                          _showLeaveReviewDialog(context, otherName),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ── Report a problem link ────────────────────────────────────
              StaggeredListItem(
                index: 4,
                child: PressScale(
                  child: TextButton.icon(
                    onPressed: () => _showReportDialog(context),
                    icon: Icon(
                      Icons.flag_outlined,
                      size: 16,
                      color: AppColors.error,
                    ),
                    label: Text(
                      'Report a problem',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow({
    required Widget iconWidget,
    required Color iconBg,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: iconWidget),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required Color titleColor,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
