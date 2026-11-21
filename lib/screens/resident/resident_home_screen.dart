import 'package:flutter/material.dart';

import '../../models/category_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/provider_card.dart';
import 'provider_details_screen.dart';
import 'search_results_screen.dart';

class ResidentHomeScreen extends StatefulWidget {
  final void Function(int index)? onNavigateTab;

  const ResidentHomeScreen({super.key, this.onNavigateTab});

  @override
  State<ResidentHomeScreen> createState() => _ResidentHomeScreenState();
}

class _ResidentHomeScreenState extends State<ResidentHomeScreen> {
  String? _selectedCategory;

  static const List<Map<String, String>> _filterOptions = [
    {'label': 'All', 'category': ''},
    {'label': 'Home repair', 'category': ServiceCategory.homeRepair},
    {'label': 'Household', 'category': ServiceCategory.personalHousehold},
    {'label': 'Tutoring', 'category': ServiceCategory.professionalTutoring},
  ];

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = appState.currentUser;
    final providers = appState.getFilteredProviders(
      category: _selectedCategory,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Top Brand Header Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    // Brand Icon
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F46E5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.handyman_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Brand Name
                    const Expanded(
                      child: Text(
                        'ServiceFinder',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    // User Avatar
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFEFF4FF),
                      child: Text(
                        user?.avatarInitials ?? 'JD',
                        style: const TextStyle(
                          color: Color(0xFF4338CA),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Search Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SearchResultsScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: Color(0xFF9CA3AF),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Search services or providers',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Category Filter Chips ──
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (int index = 0; index < _filterOptions.length; index++) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Builder(
                        builder: (context) {
                          final option = _filterOptions[index];
                          final label = option['label']!;
                          final categoryValue = option['category']!;
                          final isAll = categoryValue.isEmpty;
                          final isSelected = isAll
                              ? _selectedCategory == null
                              : _selectedCategory == categoryValue;

                          return CategoryFilterChip(
                            label: label,
                            isSelected: isSelected,
                            onTap: () {
                              setState(() {
                                if (isAll) {
                                  _selectedCategory = null;
                                } else {
                                  _selectedCategory =
                                      isSelected ? null : categoryValue;
                                }
                              });
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            // ── Providers List ──
            if (providers.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No providers found',
                    message: 'Try selecting a different category filter.',
                    buttonLabel: 'Show All',
                    onButtonPressed: () =>
                        setState(() => _selectedCategory = null),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final provider = providers[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ProviderCard(
                        provider: provider,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ProviderDetailsScreen(provider: provider),
                            ),
                          );
                        },
                      ),
                    );
                  }, childCount: providers.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
