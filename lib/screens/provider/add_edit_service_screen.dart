import 'package:material_ui/material_ui.dart';

import '../../models/category_model.dart';
import '../../models/provider_model.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/motion_widgets.dart';

class AddEditServiceScreen extends StatefulWidget {
  final ProviderModel provider;
  final ServiceModel? serviceToEdit;

  const AddEditServiceScreen({
    super.key,
    required this.provider,
    this.serviceToEdit,
  });

  bool get isEditing => serviceToEdit != null;

  @override
  State<AddEditServiceScreen> createState() => _AddEditServiceScreenState();
}

class _AddEditServiceScreenState extends State<AddEditServiceScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _selectedCategory;
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late String _selectedPriceUnit;
  late bool _isNegotiable;
  late TextEditingController _locationController;

  final List<String> _priceUnits = [
    'per hour',
    'flat rate',
    'per project',
    'per visit',
    'per room',
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.serviceToEdit;

    _selectedCategory = s?.category ?? widget.provider.category;
    if (!ServiceCategory.allCategoryNames.contains(_selectedCategory)) {
      _selectedCategory = ServiceCategory.allCategoryNames.first;
    }

    _titleController = TextEditingController(text: s?.title ?? '');
    _descriptionController = TextEditingController(text: s?.description ?? '');
    _priceController = TextEditingController(
      text: s?.price != null ? '${s!.price.toInt()}' : '',
    );
    _selectedPriceUnit = s?.priceUnit ?? 'flat rate';
    _isNegotiable = s?.isNegotiable ?? false;
    _locationController = TextEditingController(
      text: s?.location ?? widget.provider.location,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _saveService() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final double parsedPrice =
        double.tryParse(_priceController.text.trim()) ?? 0.0;

    final updatedService = ServiceModel(
      id:
          widget.serviceToEdit?.id ??
          'srv_${DateTime.now().millisecondsSinceEpoch}',
      providerId: widget.provider.id,
      category: _selectedCategory,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      price: parsedPrice,
      priceUnit: _selectedPriceUnit,
      isNegotiable: _isNegotiable,
      location: _locationController.text.trim(),
      contactPhone: widget.provider.contactPhone,
      contactEmail: widget.provider.contactEmail,
    );

    final appState = AppStateScope.of(context);

    if (widget.isEditing) {
      appState.updateService(updatedService);
    } else {
      appState.addService(updatedService);
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Service' : 'Add Service'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCategory,
                          isExpanded: true,
                          items: ServiceCategory.allCategoryNames.map((
                            category,
                          ) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(
                                category,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedCategory = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Title',
                  controller: _titleController,
                  hintText: 'e.g. Diagnostic & Repair',
                  prefixIcon: Icons.title_rounded,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Description',
                  controller: _descriptionController,
                  hintText: 'Service details...',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: CustomTextField(
                        label: 'Price (₱)',
                        controller: _priceController,
                        hintText: '1500',
                        prefixIcon: Icons.attach_money_rounded,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (!_isNegotiable &&
                              (value == null || value.trim().isEmpty)) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unit',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedPriceUnit,
                                isExpanded: true,
                                items: _priceUnits.map((unit) {
                                  return DropdownMenuItem(
                                    value: unit,
                                    child: Text(
                                      unit,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedPriceUnit = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Negotiable',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Flexible pricing',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SmoothSwitch(
                        value: _isNegotiable,
                        activeColor: AppColors.primary,
                        onChanged: (val) => setState(() => _isNegotiable = val),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                CustomTextField(
                  label: 'Service Area',
                  controller: _locationController,
                  hintText: 'e.g. Springfield',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                CustomButton(label: 'Save', onPressed: _saveService),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
