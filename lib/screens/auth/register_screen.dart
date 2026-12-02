import 'package:material_ui/material_ui.dart';

import '../../data/ph_locations.dart';
import '../../models/category_model.dart';
import '../../models/user_model.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../provider/provider_main_screen.dart';
import '../resident/resident_main_screen.dart';
import 'login_screen.dart';

// ─── Brand colour used throughout this screen ───────────────────────────────
const _kBlue = Color(0xFF3B55E6);
const _kBlueSoft = Color(0xFFEEF0FD);
const _kFieldBg = Color(0xFFF1F3F9);
const _kCardBorder = Color(0xFFE4E7F0);
const _kBg = Color(0xFFF5F6FA);
const _kIconColor = Color(0xFF6B7BB0); // darker / bolder icon tint

class RegisterScreen extends StatefulWidget {
  final UserRole initialRole;

  const RegisterScreen({super.key, this.initialRole = UserRole.resident});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late UserRole _selectedRole;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Location
  final _barangayController = TextEditingController();
  final _cityController = TextEditingController();
  final _municipalityController = TextEditingController();
  final _municipalityFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _barangayFocus = FocusNode();
  // Tracks the confirmed/selected municipality & city so dependent fields
  // know exactly which parent is active and can generate a stable Key.
  String _selectedMunicipality = '';
  String _selectedCity = '';

  // Provider-only
  final _businessNameController = TextEditingController();
  String _selectedCategory = ServiceCategory.homeRepair;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _barangayController.dispose();
    _cityController.dispose();
    _municipalityController.dispose();
    _municipalityFocus.dispose();
    _cityFocus.dispose();
    _barangayFocus.dispose();
    _businessNameController.dispose();
    super.dispose();
  }

  // ── Registration handler (unchanged logic) ─────────────────────────────────
  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final appState = AppStateScope.of(context);

      final fullLocation = [
        _barangayController.text.trim(),
        _cityController.text.trim(),
        _municipalityController.text.trim(),
      ].where((s) => s.isNotEmpty).join(', ');

      await appState.registerWithFirebase(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text.trim(),
        role: _selectedRole,
        category:
            _selectedRole == UserRole.provider ? _selectedCategory : null,
        businessName: _selectedRole == UserRole.provider
            ? _businessNameController.text.trim()
            : null,
        location: fullLocation,
        barangay: _barangayController.text.trim(),
        city: _cityController.text.trim(),
        municipality: _municipalityController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Account Created'),
          content: Text(
            _selectedRole == UserRole.resident
                ? 'Welcome! You can now explore local providers and send inquiries.'
                : 'Welcome! Your provider listing is now live.',
            style: TextStyle(
                fontSize: 13, color: AppColors.textSecondary),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                if (_selectedRole == UserRole.resident) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ResidentMainScreen()),
                    (r) => false,
                  );
                } else {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ProviderMainScreen()),
                    (r) => false,
                  );
                }
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final str = e.toString().toLowerCase();
      String errorMsg = 'Registration failed. Please try again.';
      bool isEmailTaken = false;
      if (str.contains('email-already-in-use')) {
        errorMsg = 'This email is already registered. Please sign in.';
        isEmailTaken = true;
      } else if (str.contains('permission-denied')) {
        errorMsg = 'Permission denied. Check Firestore Security Rules.';
      } else if (str.contains('operation-not-allowed')) {
        errorMsg =
            'Email/Password sign-in is not enabled in Firebase Console.';
      } else if (str.contains('network') || str.contains('unavailable')) {
        errorMsg = 'Network error. Check your internet connection.';
      } else if (str.contains('weak-password')) {
        errorMsg = 'Password is too weak. Use at least 6 characters.';
      } else {
        errorMsg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      }

      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
          action: isEmailTaken
              ? SnackBarAction(
                  label: 'Sign In',
                  textColor: Colors.white,
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LoginScreen()),
                    );
                  },
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: Column(
        children: [
          // ── BLUE HEADER ───────────────────────────────────────────────────
          _buildHeader(),

          // ── SCROLLABLE CARDS ──────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Card 1 – Role selector
                    _buildCard(
                      icon: Icons.people_outline,
                      title: 'I want to join as',
                      child: Row(
                        children: [
                          Expanded(
                            child: _roleTab(
                              label: 'Resident',
                              icon: Icons.person_outline_rounded,
                              role: UserRole.resident,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _roleTab(
                              label: 'Provider',
                              icon: Icons.handyman_outlined,
                              role: UserRole.provider,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Card 2 – Personal info
                    _buildCard(
                      icon: Icons.person_outline,
                      title: 'Personal info',
                      child: Column(
                        children: [
                          _inputField(
                            controller: _nameController,
                            hint: 'Full name',
                            icon: Icons.badge_outlined,
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Required'
                                    : null,
                          ),
                          const SizedBox(height: 10),
                          _inputField(
                            controller: _emailController,
                            hint: 'Email',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              if (!v.contains('@')) return 'Invalid email';
                              return null;
                            },
                          ),
                          const SizedBox(height: 10),
                          _inputField(
                            controller: _phoneController,
                            hint: 'Phone',
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Required'
                                    : null,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Card 3 – Location (Municipality -> City -> Barangay)
                    _buildCard(
                      icon: Icons.location_on_outlined,
                      title: 'Location',
                      child: Column(
                        children: [
                          // ── Municipality ──────────────────────────────────
                          _locationAutocompleteField(
                            key: const ValueKey('municipality'),
                            controller: _municipalityController,
                            focusNode: _municipalityFocus,
                            hint: 'Municipality (e.g. Catanduanes)',
                            icon: Icons.map_outlined,
                            options: PhLocations.getMunicipalities(),
                            onChangedOrSelected: (val) {
                              // Always clear downstream fields when municipality changes
                              _cityController.clear();
                              _barangayController.clear();
                              setState(() {
                                _selectedMunicipality = val;
                                _selectedCity = '';
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          // ── City (keyed by selected municipality) ─────────
                          _locationAutocompleteField(
                            key: ValueKey('city_$_selectedMunicipality'),
                            controller: _cityController,
                            focusNode: _cityFocus,
                            hint: _selectedMunicipality.isEmpty
                                ? 'City (select Municipality first)'
                                : 'City in $_selectedMunicipality',
                            icon: Icons.location_city_outlined,
                            options: PhLocations.getCitiesForMunicipality(
                                _selectedMunicipality),
                            onChangedOrSelected: (val) {
                              // Always clear barangay when city changes
                              _barangayController.clear();
                              setState(() {
                                _selectedCity = val;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          // ── Barangay (keyed by selected city) ─────────────
                          _locationAutocompleteField(
                            key: ValueKey('barangay_${_selectedMunicipality}_$_selectedCity'),
                            controller: _barangayController,
                            focusNode: _barangayFocus,
                            hint: _selectedCity.isEmpty
                                ? 'Barangay (select City first)'
                                : 'Barangay in $_selectedCity',
                            icon: Icons.home_outlined,
                            options: PhLocations.getBarangaysForCity(
                                _selectedMunicipality, _selectedCity),
                            onChangedOrSelected: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),

                    // Card 4 – Business info (Provider only)
                    if (_selectedRole == UserRole.provider) ...[
                      const SizedBox(height: 14),
                      _buildCard(
                        icon: Icons.storefront_outlined,
                        title: 'Business info',
                        child: Column(
                          children: [
                            _inputField(
                              controller: _businessNameController,
                              hint: 'Business name',
                              icon: Icons.storefront_outlined,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Required'
                                      : null,
                            ),
                            const SizedBox(height: 10),
                            _categoryDropdown(),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Card 5 – Security
                    _buildCard(
                      icon: Icons.lock_outline,
                      title: 'Security',
                      child: Column(
                        children: [
                          _passwordField(
                            controller: _passwordController,
                            hint: 'Password (min 6 characters)',
                            obscure: _obscurePassword,
                            onToggle: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              if (v.length < 6) return 'Min 6 characters';
                              return null;
                            },
                          ),
                          const SizedBox(height: 10),
                          _passwordField(
                            controller: _confirmPasswordController,
                            hint: 'Confirm password',
                            obscure: _obscureConfirm,
                            onToggle: () => setState(
                                () => _obscureConfirm = !_obscureConfirm),
                            validator: (v) {
                              if (v != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Create account button ──────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isLoading ? null : _handleRegister,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Create account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Sign in link ───────────────────────────────────────
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const LoginScreen()),
                      ),
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Already have an account? ',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            TextSpan(
                              text: 'Sign in',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _kBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  HEADER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildHeader() {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _kBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(22, topPadding + 18, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button row
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Icon(
            Icons.handyman_rounded,
            color: Colors.white70,
            size: 28,
          ),
          const SizedBox(height: 10),
          const Text(
            'Create your account',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Find trusted services near you, or offer your own.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  CARD WRAPPER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card title row
          Row(
            children: [
              Icon(icon, size: 16, color: _kBlue),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _kBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ROLE TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _roleTab({
    required String label,
    required IconData icon,
    required UserRole role,
  }) {
    final selected = _selectedRole == role;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? _kBlue : _kBlueSoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : const Color(0xFF8899BB),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF8899BB),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  INPUT FIELD (plain text)
  // ══════════════════════════════════════════════════════════════════════════
  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1F36)),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 14,
          color: _kIconColor,
        ),
        prefixIcon: Icon(icon, size: 18, color: _kIconColor),
        filled: true,
        fillColor: _kFieldBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _kBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.4),
        ),
        errorStyle:
            const TextStyle(fontSize: 11.5, color: AppColors.error),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  PASSWORD FIELD (with toggle)
  // ══════════════════════════════════════════════════════════════════════════
  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1F36)),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 14,
          color: _kIconColor,
        ),
        prefixIcon: const Icon(Icons.lock_outline,
            size: 18, color: _kIconColor),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 18,
            color: _kIconColor,
          ),
          onPressed: onToggle,
          splashRadius: 18,
        ),
        filled: true,
        fillColor: _kFieldBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _kBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.4),
        ),
        errorStyle:
            const TextStyle(fontSize: 11.5, color: AppColors.error),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  CATEGORY DROPDOWN
  // ══════════════════════════════════════════════════════════════════════════
  Widget _categoryDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: _kFieldBg,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: _kIconColor, size: 20),
          style: const TextStyle(fontSize: 14, color: Color(0xFF1A1F36)),
          items: ServiceCategory.allCategoryNames.map((cat) {
            return DropdownMenuItem(
              value: cat,
              child: Text(cat, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedCategory = val);
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  CASCADING LOCATION AUTOCOMPLETE FIELD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _locationAutocompleteField({
    Key? key,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required IconData icon,
    required List<String> options,
    required ValueChanged<String> onChangedOrSelected,
  }) {
    return LayoutBuilder(
      key: key,
      builder: (context, constraints) {
        return RawAutocomplete<String>(
          textEditingController: controller,
          focusNode: focusNode,
          optionsBuilder: (textEditingValue) {
            if (options.isEmpty) return const Iterable<String>.empty();
            final query = textEditingValue.text.trim().toLowerCase();
            if (query.isEmpty) return options;
            return options.where(
              (option) => option.toLowerCase().contains(query),
            );
          },
          onSelected: onChangedOrSelected,
          fieldViewBuilder: (context, textController, node, onFieldSubmitted) {
            return TextFormField(
              controller: textController,
              focusNode: node,
              style: const TextStyle(fontSize: 14, color: Color(0xFF1A1F36)),
              onChanged: onChangedOrSelected,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 14, color: _kIconColor),
                prefixIcon: Icon(icon, size: 18, color: _kIconColor),
                suffixIcon: options.isNotEmpty
                    ? const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: _kIconColor,
                      )
                    : null,
                filled: true,
                fillColor: _kFieldBg,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _kBlue, width: 1.4),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.error, width: 1.2),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.error, width: 1.4),
                ),
                errorStyle:
                    const TextStyle(fontSize: 11.5, color: AppColors.error),
              ),
            );
          },
          optionsViewBuilder: (context, onSelected, iterableOptions) {
            final opts = iterableOptions.toList();
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: constraints.maxWidth,
                  constraints: const BoxConstraints(maxHeight: 210),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kCardBorder),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: opts.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: Color(0xFFF1F3F9),
                    ),
                    itemBuilder: (context, index) {
                      final option = opts[index];
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(icon, size: 16, color: _kBlue),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  option,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF1A1F36),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
