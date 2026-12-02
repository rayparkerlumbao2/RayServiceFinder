import 'package:material_ui/material_ui.dart';

import '../../models/category_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/motion_widgets.dart';
import '../../widgets/provider_card.dart';
import '../common/city_picker_screen.dart';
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

  static const List<Map<String, dynamic>> _filterOptions = [
    {'label': 'All', 'category': '', 'icon': Icons.grid_view_rounded},
    {
      'label': 'Home repair',
      'category': ServiceCategory.homeRepair,
      'icon': Icons.build_outlined,
    },
    {
      'label': 'Household',
      'category': ServiceCategory.personalHousehold,
      'icon': Icons.cleaning_services_outlined,
    },
    {
      'label': 'Tutoring',
      'category': ServiceCategory.professionalTutoring,
      'icon': Icons.school_outlined,
    },
  ];

  String _shortCityName(String? address) {
    if (address == null || address.trim().isEmpty) return 'Virac';
    return address.split(',').first.trim();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final user = appState.currentUser;
    final providers = appState.getFilteredProviders(
      category: _selectedCategory,
    );
    final cityLabel = _shortCityName(user?.address);
    final initials = (user?.avatarInitials?.isNotEmpty == true)
        ? user!.avatarInitials!
        : 'A';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Soft decorative top-right wave/circle accents
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            top: -30,
            right: -90,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primarySoft.withValues(alpha: 0.10),
              ),
            ),
          ),

          CustomScrollView(
            slivers: [
              // ── Airy Top Header ──
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top row: Location pill & User Avatar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CityPickerScreen(
                                      currentCity: user?.address,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0D0F172A),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      color: AppColors.textPrimary,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      cityLabel,
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: AppColors.textSecondary,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => widget.onNavigateTab?.call(4),
                              child: Container(
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x0D0F172A),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.surface,
                                  child: Text(
                                    initials,
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // Hero Headline
                        Text(
                          'Who do you need\ntoday?',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Search Bar Pill
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const SearchResultsScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(28),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0D0F172A),
                                  blurRadius: 14,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 21,
                                  color: AppColors.textSecondary,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Search services or providers',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Category Filter Chips (sliding blue pill) ──
              SliverToBoxAdapter(
                child: SlidingChipBar<String>(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  selectedValue: _selectedCategory ?? '',
                  items: [
                    for (final option in _filterOptions)
                      SlidingChipItem<String>(
                        value: option['category'] as String,
                        label: option['label'] as String,
                        icon: option['icon'] as IconData,
                      ),
                  ],
                  onSelected: (categoryValue) {
                    setState(() {
                      if (categoryValue.isEmpty) {
                        _selectedCategory = null;
                      } else {
                        _selectedCategory = _selectedCategory == categoryValue
                            ? null
                            : categoryValue;
                      }
                    });
                  },
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── Section Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    '${providers.length} provider${providers.length == 1 ? '' : 's'} near you',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),

              // ── Providers List (cross-fades on filter + staggered cards) ──
              SliverToBoxAdapter(
                child: AnimatedFilterContent(
                  filterKey: _selectedCategory ?? 'all',
                  child: providers.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(top: 32),
                          child: EmptyStateView(
                            icon: Icons.search_off_rounded,
                            title: 'No providers found',
                            message:
                                'Try selecting a different category filter.',
                            buttonLabel: 'Show All',
                            onButtonPressed: () =>
                                setState(() => _selectedCategory = null),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 100),
                          child: Column(
                            children: [
                              for (int index = 0;
                                  index < providers.length;
                                  index++)
                                StaggeredListItem(
                                  key: ValueKey(
                                    '${_selectedCategory ?? "all"}_${providers[index].id}',
                                  ),
                                  index: index,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: ProviderCard(
                                      provider: providers[index],
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ProviderDetailsScreen(
                                              provider: providers[index],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
