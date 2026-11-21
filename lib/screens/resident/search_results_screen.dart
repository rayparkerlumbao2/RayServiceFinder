import 'package:flutter/material.dart';
import '../../models/category_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state_view.dart';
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
  String _currentQuery = '';
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.initialQuery ?? '';
    _selectedCategory = widget.initialCategory;
    _searchController = TextEditingController(text: _currentQuery);
  }

  @override
  void dispose() {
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
        title: Container(
          height: 40,
          margin: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _searchController,
            autofocus: _currentQuery.isEmpty,
            onChanged: (val) {
              setState(() => _currentQuery = val);
            },
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search services...',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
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
            decoration: const BoxDecoration(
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
                          _selectedCategory =
                              _selectedCategory == cat.title ? null : cat.title;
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
                  style: const TextStyle(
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
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final provider = results[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ProviderCard(
                          provider: provider,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProviderDetailsScreen(provider: provider),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
