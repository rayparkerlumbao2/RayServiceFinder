import 'package:material_ui/material_ui.dart';

import '../../models/category_model.dart';
import '../../models/provider_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/motion_widgets.dart';
import '../resident/provider_details_screen.dart';

class ProviderProfileEditorScreen extends StatefulWidget {
  final ProviderModel provider;

  const ProviderProfileEditorScreen({super.key, required this.provider});

  @override
  State<ProviderProfileEditorScreen> createState() =>
      _ProviderProfileEditorScreenState();
}

class _ProviderProfileEditorScreenState
    extends State<ProviderProfileEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _businessNameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _locationController;
  late TextEditingController _bioController;
  late TextEditingController _experienceController;

  late String _selectedCategory;
  late bool _isAvailable;

  @override
  void initState() {
    super.initState();
    final p = widget.provider;

    _nameController = TextEditingController(text: p.name);
    _businessNameController = TextEditingController(text: p.businessName);
    _phoneController = TextEditingController(text: p.contactPhone);
    _emailController = TextEditingController(text: p.contactEmail);
    _locationController = TextEditingController(text: p.location);
    _bioController = TextEditingController(text: p.bio);
    _experienceController = TextEditingController(text: '${p.experienceYears}');

    _selectedCategory = p.category;
    if (!ServiceCategory.allCategoryNames.contains(_selectedCategory)) {
      _selectedCategory = ServiceCategory.allCategoryNames.first;
    }

    _isAvailable = p.isAvailable;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _businessNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _bioController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final expYears =
        int.tryParse(_experienceController.text.trim()) ??
        widget.provider.experienceYears;

    final updatedProvider = widget.provider.copyWith(
      name: _nameController.text.trim(),
      businessName: _businessNameController.text.trim(),
      category: _selectedCategory,
      bio: _bioController.text.trim(),
      location: _locationController.text.trim(),
      contactPhone: _phoneController.text.trim(),
      contactEmail: _emailController.text.trim(),
      experienceYears: expYears,
      isAvailable: _isAvailable,
    );

    final appState = AppStateScope.of(context);
    appState.saveProviderModel(updatedProvider);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile saved.'),
        duration: Duration(seconds: 1),
      ),
    );

    Navigator.pop(context);
  }

  void _previewProfile() {
    final expYears =
        int.tryParse(_experienceController.text.trim()) ??
        widget.provider.experienceYears;
    final tempProvider = widget.provider.copyWith(
      name: _nameController.text.trim(),
      businessName: _businessNameController.text.trim(),
      category: _selectedCategory,
      bio: _bioController.text.trim(),
      location: _locationController.text.trim(),
      contactPhone: _phoneController.text.trim(),
      contactEmail: _emailController.text.trim(),
      experienceYears: expYears,
      isAvailable: _isAvailable,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ProviderDetailsScreen(provider: tempProvider, isPreviewMode: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Edit Profile'),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _saveProfile,
            child: const Text(
              'Save',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Color(widget.provider.avatarColorHex),
                        child: Text(
                          widget.provider.avatarInitials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: _previewProfile,
                        icon: const Icon(
                          Icons.remove_red_eye_outlined,
                          size: 15,
                        ),
                        label: const Text(
                          'Preview',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Availability Toggle
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _isAvailable
                        ? AppColors.successLight
                        : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isAvailable
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAvailable ? 'Available' : 'Busy',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _isAvailable
                                  ? AppColors.success
                                  : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _isAvailable
                                ? 'Accepting new requests'
                                : 'Currently not taking requests',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      SmoothSwitch(
                        value: _isAvailable,
                        activeColor: AppColors.success,
                        onChanged: (val) => setState(() => _isAvailable = val),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Name',
                  controller: _nameController,
                  hintText: 'Full name',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                CustomTextField(
                  label: 'Business Name',
                  controller: _businessNameController,
                  hintText: 'Business name',
                  prefixIcon: Icons.storefront_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // Category Dropdown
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

                const SizedBox(height: 12),

                CustomTextField(
                  label: 'Experience (Years)',
                  controller: _experienceController,
                  hintText: 'e.g. 5',
                  prefixIcon: Icons.timeline_rounded,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                CustomTextField(
                  label: 'Phone',
                  controller: _phoneController,
                  hintText: '+1 (555) 000-0000',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                CustomTextField(
                  label: 'Email',
                  controller: _emailController,
                  hintText: 'name@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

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

                const SizedBox(height: 12),

                CustomTextField(
                  label: 'Bio',
                  controller: _bioController,
                  hintText: 'Brief description...',
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                CustomButton(label: 'Save', onPressed: _saveProfile),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
