import 'package:material_ui/material_ui.dart';

import '../../models/category_model.dart';
import '../../models/provider_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/motion_widgets.dart';
import '../../widgets/provider_card.dart';
import 'provider_details_screen.dart';
import 'search_results_screen.dart';

class BrowseServicesScreen extends StatefulWidget {
  final bool showAppBar;
  final String? initialCategory;

  const BrowseServicesScreen({
    super.key,
    this.showAppBar = true,
    this.initialCategory,
  });

  @override
  State<BrowseServicesScreen> createState() => _BrowseServicesScreenState();
}

class _BrowseServicesScreenState extends State<BrowseServicesScreen> {
  String? _selectedCategory;
  String _sortMode = 'all'; // 'all', 'available', 'rating'

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  void _showFilterSheet() {
    showAppModalSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter & Sort Providers',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            _buildSortOption(ctx, 'all', 'All Providers', Icons.people_outline),
            _buildSortOption(
              ctx,
              'available',
              'Available Now',
              Icons.check_circle_outline_rounded,
            ),
            _buildSortOption(
              ctx,
              'rating',
              'Highest Rated',
              Icons.star_outline_rounded,
            ),
            if (_selectedCategory != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedCategory = null;
                      _sortMode = 'all';
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Clear Category Filter'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(
    BuildContext ctx,
    String mode,
    String label,
    IconData icon,
  ) {
    final isSelected = _sortMode == mode;
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isSelected ? AppColors.primaryLight : Colors.transparent,
      leading: Icon(
        icon,
        size: 20,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_rounded, size: 18, color: AppColors.primary)
          : null,
      onTap: () {
        setState(() => _sortMode = mode);
        Navigator.pop(ctx);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    List<ProviderModel> filteredProviders = List<ProviderModel>.from(
      appState.getFilteredProviders(category: _selectedCategory),
    );

    if (_sortMode == 'available') {
      filteredProviders =
          filteredProviders.where((p) => p.isAvailable).toList();
    } else if (_sortMode == 'rating') {
      filteredProviders.sort((a, b) => b.rating.compareTo(a.rating));
    }

    final body = Stack(
      children: [
        // Soft decorative top-right circles
        Positioned(
          top: -60,
          right: -50,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.07),
            ),
          ),
        ),
        Positioned(
          top: -20,
          right: -80,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primarySoft.withValues(alpha: 0.08),
            ),
          ),
        ),

        SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              // ── Header ("Find a trusted pro" / "Browse" + Filter Button) ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Find a trusted pro',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Browse',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _showFilterSheet,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _sortMode != 'all'
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A0F172A),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.filter_list_rounded,
                            size: 20,
                            color: _sortMode != 'all'
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Search Bar Pill ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SearchResultsScreen(
                            initialCategory: _selectedCategory,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Search services...',
                              style: TextStyle(
                                fontSize: 14.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Categories Header + Horizontal Cards ──
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Categories',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _selectedCategory = null),
                            child: Text(
                              'See all',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 158,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        itemCount: ServiceCategory.categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final cat = ServiceCategory.categories[index];
                          final isSelected = _selectedCategory == cat.title;
                          final count = appState.providers
                              .where(
                                (p) =>
                                    p.category.toLowerCase() ==
                                    cat.title.toLowerCase(),
                              )
                              .length;

                          return StaggeredListItem(
                            key: ValueKey('cat_${cat.title}'),
                            index: index,
                            child: PressScale(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCategory =
                                        isSelected ? null : cat.title;
                                  });
                                },
                                child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 152,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? LinearGradient(
                                        colors: [
                                          AppColors.primarySoft,
                                          AppColors.primary,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: isSelected ? null : AppColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: isSelected
                                        ? AppColors.primary.withValues(
                                            alpha: 0.28,
                                          )
                                        : const Color(0x0A0F172A),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      cat.icon,
                                      size: 20,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    cat.title,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      height: 1.25,
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '$count ${count == 1 ? 'pro' : 'pros'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.9)
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ── All Providers Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _selectedCategory ?? 'All providers',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${filteredProviders.length} available',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Providers List (cross-fades on filter + staggered cards) ──
              SliverToBoxAdapter(
                child: AnimatedFilterContent(
                  filterKey: '${_selectedCategory ?? "all"}_$_sortMode',
                  child: filteredProviders.isEmpty
                      ? EmptyStateView(
                          icon: Icons.person_off_rounded,
                          title: 'No providers found',
                          message: 'Try selecting another category.',
                          buttonLabel: 'Show all',
                          onButtonPressed: () => setState(() {
                            _selectedCategory = null;
                            _sortMode = 'all';
                          }),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 110),
                          child: Column(
                            children: [
                              for (int index = 0;
                                  index < filteredProviders.length;
                                  index++)
                                StaggeredListItem(
                                  key: ValueKey(
                                    '${_selectedCategory ?? "all"}_${_sortMode}_${filteredProviders[index].id}',
                                  ),
                                  index: index,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: ProviderCard(
                                      provider: filteredProviders[index],
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ProviderDetailsScreen(
                                              provider:
                                                  filteredProviders[index],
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
        ),
      ],
    );

    if (!widget.showAppBar) {
      return Scaffold(backgroundColor: AppColors.background, body: body);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Browse'), elevation: 0),
      body: body,
    );
  }
}
