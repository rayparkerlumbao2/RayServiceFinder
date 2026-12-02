import 'package:material_ui/material_ui.dart';

import '../../models/category_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_motion.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/motion_widgets.dart';
import '../../widgets/provider_card.dart';
import 'provider_details_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String? initialQuery;
  final String? initialCategory;

  const SearchResultsScreen({
    super.key,
    this.initialQuery,
    this.initialCategory,
  });

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  String _currentQuery = '';
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.initialQuery ?? '';
    _selectedCategory = widget.initialCategory;
    _searchController = TextEditingController(text: _currentQuery);
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final results = appState.getFilteredProviders(
      query: _currentQuery,
      category: _selectedCategory,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.microDuration),
          curve: AppMotion.microCurve,
          height: 40,
          margin: const EdgeInsets.only(right: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  _isSearchFocused ? AppColors.primary : AppColors.cardBorder,
              width: _isSearchFocused ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            autofocus: _currentQuery.isEmpty,
            onChanged: (val) {
              setState(() => _currentQuery = val);
            },
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: 'Search services...',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18,
                color: _isSearchFocused
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              suffixIcon: _currentQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _currentQuery = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category Filter Bar
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                CategoryFilterChip(
                  label: 'All',
                  isSelected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 6),
                ...ServiceCategory.categories.map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CategoryFilterChip(
                      label: cat.title,
                      isSelected: _selectedCategory == cat.title,
                      onTap: () {
                        setState(() {
                          _selectedCategory = _selectedCategory == cat.title
                              ? null
                              : cat.title;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${results.length} results',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_currentQuery.isNotEmpty || _selectedCategory != null)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() {
                        _currentQuery = '';
                        _selectedCategory = null;
                      });
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentTeal,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Expanded(
            child: results.isEmpty
                ? EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No results',
                    message: 'Try a different search term.',
                    buttonLabel: 'Reset',
                    onButtonPressed: () {
                      _searchController.clear();
                      setState(() {
                        _currentQuery = '';
                        _selectedCategory = null;
                      });
                    },
                  )
                : AnimatedFilterContent(
                    filterKey: '${_selectedCategory ?? "all"}_$_currentQuery',
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final provider = results[index];
                        return StaggeredListItem(
                          key: ValueKey(
                            '${_selectedCategory ?? "all"}_${provider.id}',
                          ),
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ProviderCard(
                              provider: provider,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ProviderDetailsScreen(
                                      provider: provider,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
