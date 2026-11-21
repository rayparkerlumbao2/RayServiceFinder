import 'package:flutter/material.dart';

import '../../models/inquiry_model.dart';
import '../../models/provider_model.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'inquiry_history_screen.dart';

class SendInquiryScreen extends StatefulWidget {
  final ProviderModel provider;
  final ServiceModel? preselectedService;

  const SendInquiryScreen({
    super.key,
    required this.provider,
    this.preselectedService,
  });

  @override
  State<SendInquiryScreen> createState() => _SendInquiryScreenState();
}

class _SendInquiryScreenState extends State<SendInquiryScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _scheduleController;
  late TextEditingController _messageController;
  String _selectedServiceTitle = 'General Consultation';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _scheduleController = TextEditingController(text: 'Soon as possible');
    _messageController = TextEditingController();

    if (widget.preselectedService != null) {
      _selectedServiceTitle = widget.preselectedService!.title;
    } else if (widget.provider.services.isNotEmpty) {
      _selectedServiceTitle = widget.provider.services.first.title;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    final user = appState.currentUser;
    if (user != null) {
      if (_nameController.text.isEmpty) _nameController.text = user.name;
      if (_emailController.text.isEmpty) _emailController.text = user.email;
      if (_phoneController.text.isEmpty) _phoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _scheduleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submitInquiry() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final appState = AppStateScope.of(context);

      final newInquiry = InquiryModel(
        id: 'inq_${DateTime.now().millisecondsSinceEpoch}',
        residentName: _nameController.text.trim(),
        residentEmail: _emailController.text.trim(),
        residentPhone: _phoneController.text.trim(),
        providerId: widget.provider.id,
        providerName: widget.provider.name,
        serviceTitle: _selectedServiceTitle,
        preferredSchedule: _scheduleController.text.trim(),
        message: _messageController.text.trim(),
        status: 'Submitted',
        createdAt: DateTime.now(),
      );

      appState.submitInquiry(newInquiry);

      setState(() => _isSubmitting = false);

      _showConfirmationDialog();
    });
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Inquiry Sent'),
        content: Text(
          'Sent to ${widget.provider.name}.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const InquiryHistoryScreen(),
                ),
              );
            },
            child: const Text('View Inquiries'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serviceOptions = <String>[
      'General Consultation',
      ...widget.provider.services.map((s) => s.title),
    ];

    if (!serviceOptions.contains(_selectedServiceTitle)) {
      serviceOptions.add(_selectedServiceTitle);
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Contact'), elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Provider Info Row
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(widget.provider.avatarColorHex),
                      child: Text(
                        widget.provider.avatarInitials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.provider.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            widget.provider.businessName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),

                // Service dropdown
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Service',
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
                          value: _selectedServiceTitle,
                          isExpanded: true,
                          items: serviceOptions.map((title) {
                            return DropdownMenuItem(
                              value: title,
                              child: Text(
                                title,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedServiceTitle = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Schedule',
                  controller: _scheduleController,
                  hintText: 'e.g. Tomorrow 2 PM',
                  prefixIcon: Icons.calendar_today_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Message',
                  controller: _messageController,
                  hintText: 'Describe your request...',
                  prefixIcon: Icons.notes_rounded,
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
                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Your Name',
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

                const SizedBox(height: 24),

                CustomButton(
                  label: 'Send Inquiry',
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _submitInquiry,
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
