import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';

/// Screen that lets the user pick their city / area.
class CityPickerScreen extends StatefulWidget {
  final String? currentCity;

  const CityPickerScreen({super.key, this.currentCity});

  @override
  State<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends State<CityPickerScreen> {
  late String? _selected;
  final _searchController = TextEditingController();
  String _query = '';

  static const List<String> _cities = [
    'Springfield Metro Area',
    'Springfield North',
    'Springfield South & West Suburbs',
    'Springfield Central & East Hill',
    'Downtown & Metro Springfield',
    'Greater Springfield Metro Area',
    'Springfield Academic District',
    'Suqod Fernan, Virac, Catanduanes',
    'Virac, Catanduanes',
    'San Andres, Catanduanes',
    'Bato, Catanduanes',
    'Pandan, Catanduanes',
    'Naga City, Camarines Sur',
    'Legazpi City, Albay',
    'Daet, Camarines Norte',
    'Tabaco City, Albay',
    'Iriga City, Camarines Sur',
    'Sorsogon City, Sorsogon',
    'Masbate City, Masbate',
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.currentCity;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _filteredCities {
    if (_query.isEmpty) {
      return _cities;
    }
    final q = _query.toLowerCase();
    return _cities.where((c) => c.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCities;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Select city'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _query = val),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search city...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),

          // City list
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_off_rounded,
                          size: 36,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No cities match "$_query"',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      indent: 56,
                    ),
                    itemBuilder: (context, index) {
                      final city = filtered[index];
                      final isSelected = city == _selected;

                      return ListTile(
                        leading: Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        title: Text(
                          city,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 20,
                                color: AppColors.primary,
                              )
                            : null,
                        onTap: () {
                          final appState = AppStateScope.of(context);
                          appState.updateUserAddress(city);
                          Navigator.pop(context, city);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
