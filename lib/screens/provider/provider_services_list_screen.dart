import 'package:flutter/material.dart';

import '../../models/provider_model.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state_view.dart';
import 'add_edit_service_screen.dart';

class ProviderServicesListScreen extends StatelessWidget {
  final bool showAppBar;

  const ProviderServicesListScreen({super.key, this.showAppBar = true});

  void _confirmDeleteService(
    BuildContext context,
    String providerId,
    ServiceModel service,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Service?'),
        content: Text(
          'Delete "${service.title}"?',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
              final appState = AppStateScope.of(context);
              appState.deleteService(providerId, service.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final provider = appState.currentProvider ?? appState.providers.first;
    final services = provider.services;

    final body = services.isEmpty
        ? EmptyStateView(
            icon: Icons.playlist_add_rounded,
            title: 'No services',
            message: 'Add a service to get inquiries.',
            buttonLabel: '+ Add Service',
            onButtonPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AddEditServiceScreen(provider: provider),
                ),
              );
            },
          )
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: services.length,
            itemBuilder: (context, index) {
              final service = services[index];
              return _buildServiceCard(context, provider, service);
            },
          );

    final fab = FloatingActionButton(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddEditServiceScreen(provider: provider),
          ),
        );
      },
      child: const Icon(Icons.add_rounded),
    );

    if (!showAppBar) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: body),
        floatingActionButton: fab,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Services'), elevation: 0),
      body: body,
      floatingActionButton: fab,
    );
  }

  Widget _buildServiceCard(
    BuildContext context,
    ProviderModel provider,
    ServiceModel service,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        service.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.accentTeal,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  service.formattedPrice,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              service.description,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (service.isNegotiable)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Negotiable',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      color: AppColors.textSecondary,
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddEditServiceScreen(
                              provider: provider,
                              serviceToEdit: service,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      color: AppColors.error,
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          _confirmDeleteService(context, provider.id, service),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
