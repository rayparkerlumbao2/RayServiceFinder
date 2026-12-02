import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/sample_data.dart';
import '../models/chat_message_model.dart';
import '../models/inquiry_model.dart';
import '../models/provider_model.dart';
import '../models/service_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../theme/app_colors.dart';

/// Central reactive state holder for ServiceFinder backed by Firebase & Cloud Firestore.
class AppState extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  UserModel? _currentUser;
  List<ProviderModel> _providers = [];
  List<InquiryModel> _inquiries = [];
  List<UserModel> _residents = [];
  final Map<String, List<ChatMessageModel>> _messagesByInquiry = {};
  static const String _sessionPrefsKey = 'saved_current_user';
  static const String _themePrefsKey = 'saved_theme_mode';

  ThemeMode _themeMode = ThemeMode.light;
  String _searchQuery = '';
  String? _selectedCategory;
  bool _isFirebaseSyncing = false;
  bool _isSessionLoading = true;
  bool _isBottomNavHidden = false;

  bool get isBottomNavHidden => _isBottomNavHidden;

  void setBottomNavHidden(bool hidden) {
    if (_isBottomNavHidden == hidden) return;
    _isBottomNavHidden = hidden;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  StreamSubscription<List<ProviderModel>>? _providersSubscription;
  StreamSubscription<List<InquiryModel>>? _inquiriesSubscription;
  StreamSubscription<List<UserModel>>? _residentsSubscription;

  AppState() {
    _initLocalData();
    _restoreSession();
    _initFirebase();
  }

  Future<void> _saveSession(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionPrefsKey, jsonEncode(user.toMap()));
    } catch (_) {}
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionPrefsKey);
    } catch (_) {}
  }

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themePrefsKey);
      if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      }
      AppColors.isDark = _themeMode == ThemeMode.dark;
      final raw = prefs.getString(_sessionPrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _currentUser = UserModel.fromMap(
          decoded,
          (decoded['id'] ?? '').toString(),
        );
        notifyListeners();
      }

      // If Firebase Auth has a persisted signed-in user, refresh profile from Firestore
      final restored = await _firebaseService.restoreCurrentUser();
      if (restored != null) {
        _currentUser = restored;
        await _saveSession(restored);
        _startFirestoreStreams();
      }
    } catch (_) {
      // Keep cached session if offline
    } finally {
      _isSessionLoading = false;
      notifyListeners();
    }
  }

  void _initLocalData() {
    _providers = [];
    _inquiries = [];
    _currentUser = null;
  }

  Future<void> _initFirebase() async {
    try {
      _isFirebaseSyncing = true;
      notifyListeners();

      // Seed sample data to Firestore if database is fresh
      await _firebaseService.seedInitialDataIfEmpty(
        SampleData.getInitialProviders(),
        SampleData.getInitialInquiries(),
      );

      _startFirestoreStreams();
      await refreshProvidersAndInquiries();
    } catch (_) {
      // Graceful handling if Firebase is offline
    } finally {
      _isFirebaseSyncing = false;
      notifyListeners();
    }
  }

  /// (Re)subscribes to Firestore real-time streams for providers and inquiries.
  /// Must be called after auth state changes (login/register/session restore)
  /// in case initial unauthenticated listeners terminated due to security rules.
  void _startFirestoreStreams() {
    _providersSubscription?.cancel();
    _providersSubscription = _firebaseService.getProvidersStream().listen(
      (firestoreProviders) {
        _providers = firestoreProviders;
        notifyListeners();
      },
      onError: (error) {
        // Keep local providers if offline or unauthenticated
      },
    );

    _inquiriesSubscription?.cancel();
    _inquiriesSubscription = _firebaseService.getInquiriesStream().listen(
      (firestoreInquiries) {
        _inquiries = firestoreInquiries;
        notifyListeners();
      },
      onError: (error) {
        // Keep local inquiries if offline or unauthenticated
      },
    );

    _residentsSubscription?.cancel();
    _residentsSubscription = _firebaseService.getResidentsStream().listen(
      (firestoreResidents) {
        _residents = firestoreResidents;
        notifyListeners();
      },
      onError: (error) {
        // Keep cached residents if offline or unauthenticated
      },
    );
  }

  /// Explicitly fetches latest providers and inquiries from Firestore.
  Future<void> refreshProvidersAndInquiries() async {
    if (!_firebaseService.isInitialized) return;
    try {
      final provSnap = await _firebaseService.providersCollection
          ?.get()
          .timeout(const Duration(seconds: 5));
      if (provSnap != null) {
        _providers = provSnap.docs
            .map((doc) => ProviderModel.fromMap(doc.data(), doc.id))
            .toList();
      }
    } catch (_) {}

    try {
      final inqSnap = await _firebaseService.inquiriesCollection
          ?.orderBy('createdAt', descending: true)
          .get()
          .timeout(const Duration(seconds: 5));
      if (inqSnap != null) {
        _inquiries = inqSnap.docs
            .map((doc) => InquiryModel.fromMap(doc.data(), doc.id))
            .toList();
      }
    } catch (_) {}

    try {
      final resSnap = await _firebaseService
          .usersCollectionForRole(UserRole.resident)
          ?.get()
          .timeout(const Duration(seconds: 5));
      if (resSnap != null) {
        _residents = resSnap.docs
            .map((doc) => UserModel.fromMap(doc.data(), doc.id))
            .toList();
      }
    } catch (_) {}

    notifyListeners();
  }

  @override
  void dispose() {
    _providersSubscription?.cancel();
    _inquiriesSubscription?.cancel();
    _residentsSubscription?.cancel();
    super.dispose();
  }

  // --- Getters ---
  FirebaseService get firebaseService => _firebaseService;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isProviderLoggedIn => _currentUser?.role == UserRole.provider;
  bool get isResidentLoggedIn => _currentUser?.role == UserRole.resident;
  bool get isAdminLoggedIn => _currentUser?.role == UserRole.admin;
  bool get isFirebaseSyncing => _isFirebaseSyncing;
  bool get isSessionLoading => _isSessionLoading;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    AppColors.isDark = mode == ThemeMode.dark;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themePrefsKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  Future<void> toggleDarkMode(bool enabled) =>
      setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);

  List<ProviderModel> get providers => List.unmodifiable(_providers);
  List<InquiryModel> get inquiries => List.unmodifiable(_inquiries);
  List<UserModel> get residents => List.unmodifiable(_residents);
  int get residentCount => _residents.length;

  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;

  ProviderModel? get currentProvider {
    if (!isProviderLoggedIn || _currentUser == null) return null;
    try {
      return _providers.firstWhere((p) => p.id == _currentUser!.id);
    } catch (_) {
      // No matching provider found — return null instead of falling back to
      // the first provider in the list (which could be a different account).
      return null;
    }
  }

  // --- Authentication with Firebase & Fallback ---

  /// Authenticate using Firebase Auth with Firestore user fetch
  Future<bool> loginWithFirebase({
    required String email,
    required String password,
    UserRole? role,
  }) async {
    final normEmail = email.trim().toLowerCase();
    final effectiveRole =
        role ??
        (normEmail == 'admin@servicefinder.com' ||
                normEmail == 'admin@example.com' ||
                normEmail == 'admin'
            ? UserRole.admin
            : (_providers.any((p) => p.contactEmail.toLowerCase() == normEmail)
                  ? UserRole.provider
                  : UserRole.resident));
    try {
      final user = await _firebaseService.signIn(
        email: email,
        password: password,
        expectedRole: effectiveRole,
      );
      _currentUser = user;
      final normEmail = email.trim().toLowerCase();
      _inquiries.removeWhere(
        (i) =>
            i.providerId == user.id ||
            i.residentEmail.trim().toLowerCase() == normEmail,
      );
      _providers.removeWhere(
        (p) =>
            p.id == user.id ||
            p.contactEmail.trim().toLowerCase() == normEmail,
      );
      _messagesByInquiry.clear();
      _readInquiryIds.clear();

      // For providers: immediately fetch and cache their Firestore provider
      // document so currentProvider resolves without waiting for the stream.
      if (effectiveRole == UserRole.provider) {
        final alreadyInList = _providers.any((p) => p.id == user.id);
        if (!alreadyInList) {
          try {
            final doc = await _firebaseService.providersCollection
                ?.doc(user.id)
                .get()
                .timeout(const Duration(seconds: 3));
            if (doc != null && doc.exists && doc.data() != null) {
              final fetchedProvider =
                  ProviderModel.fromMap(doc.data()!, doc.id);
              _providers.insert(0, fetchedProvider);
            }
          } catch (_) {}
        }
      }

      await _saveSession(_currentUser!);
      _startFirestoreStreams();
      await refreshProvidersAndInquiries();
      notifyListeners();
      return true;
    } catch (e) {
      final isDefaultAdmin = effectiveRole == UserRole.admin &&
          (normEmail == 'admin@servicefinder.com' ||
              normEmail == 'admin@example.com' ||
              normEmail == 'admin');
      if (isDefaultAdmin && password.trim() == 'admin123') {
        try {
          _currentUser = await _firebaseService.registerUser(
            name: SampleData.defaultAdminUser.name,
            email: 'admin@servicefinder.com',
            phone: SampleData.defaultAdminUser.phone,
            password: password.trim(),
            role: UserRole.admin,
          );
        } catch (_) {
          _currentUser = SampleData.defaultAdminUser.copyWith(
            email: email.trim().isNotEmpty
                ? email.trim()
                : 'admin@servicefinder.com',
          );
        }
        await _saveSession(_currentUser!);
        _startFirestoreStreams();
        await refreshProvidersAndInquiries();
        notifyListeners();
        return true;
      }

      // Always surface the Firebase Auth error for non-admin accounts —
      // this ensures only genuinely registered accounts can log in.
      rethrow;
    }
  }

  bool login({
    required String email,
    required String password,
    UserRole? role,
  }) {
    if (email.trim().isEmpty || password.trim().isEmpty) return false;

    final normEmail = email.trim().toLowerCase();
    final effectiveRole =
        role ??
        (normEmail == 'admin@servicefinder.com' ||
                normEmail == 'admin@example.com' ||
                normEmail == 'admin'
            ? UserRole.admin
            : (_providers.any((p) => p.contactEmail.toLowerCase() == normEmail)
                  ? UserRole.provider
                  : UserRole.resident));

    if (effectiveRole == UserRole.admin) {
      _currentUser = SampleData.defaultAdminUser.copyWith(email: email.trim());
    } else if (effectiveRole == UserRole.provider) {
      // Find provider by email — do NOT fall back to the first provider.
      final matches = _providers
          .where((p) =>
              p.contactEmail.toLowerCase() == email.trim().toLowerCase())
          .toList();
      if (matches.isEmpty) return false;
      final match = matches.first;
      _currentUser = UserModel(
        id: match.id,
        name: match.name,
        email: email.trim(),
        phone: match.contactPhone,
        role: UserRole.provider,
        address: match.location,
        avatarInitials: match.avatarInitials,
      );
    } else {
      _currentUser = UserModel(
        id: 'user_resident_${DateTime.now().millisecondsSinceEpoch}',
        name: email.split('@').first.replaceAll('.', ' ').toUpperCase(),
        email: email.trim(),
        phone: '+1 (555) 019-2834',
        role: UserRole.resident,
        address: 'Springfield Area',
        avatarInitials: email.substring(0, 1).toUpperCase(),
      );
    }
    if (_currentUser != null) {
      _saveSession(_currentUser!);
    }
    notifyListeners();
    return true;
  }

  /// Admin action: Delete a provider listing and all its inquiries from state and Firestore
  Future<void> adminDeleteProvider(String providerId) async {
    _providers.removeWhere((p) => p.id == providerId);
    _inquiries.removeWhere((i) => i.providerId == providerId);
    notifyListeners();
    try {
      await _firebaseService.cleanupUserRelatedData(uid: providerId);
    } catch (_) {}
  }

  /// Admin action: Delete an inquiry from state and Firestore
  Future<void> adminDeleteInquiry(String inquiryId) async {
    _inquiries.removeWhere((i) => i.id == inquiryId);
    _messagesByInquiry.remove(inquiryId);
    _readInquiryIds.remove(inquiryId);
    notifyListeners();
    await _firebaseService.deleteInquiry(inquiryId);
  }

  Future<void> registerWithFirebase({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? category,
    String? businessName,
    String? location,
    String? barangay,
    String? city,
    String? municipality,
  }) async {
    try {
      final user = await _firebaseService.registerUser(
        name: name,
        email: email,
        phone: phone,
        password: password,
        role: role,
        category: category,
        businessName: businessName,
        location: location,
        barangay: barangay,
        city: city,
        municipality: municipality,
      );
      _currentUser = user;
      final normEmail = email.trim().toLowerCase();
      _inquiries.removeWhere(
        (i) =>
            i.providerId == user.id ||
            i.residentEmail.trim().toLowerCase() == normEmail,
      );
      _providers.removeWhere(
        (p) =>
            p.id == user.id ||
            p.contactEmail.trim().toLowerCase() == normEmail,
      );
      _messagesByInquiry.clear();
      _readInquiryIds.clear();

      // If registering a provider, immediately add a local ProviderModel so
      // that currentProvider resolves to the right account without waiting
      // for the Firestore stream to push the new document back.
      if (role == UserRole.provider) {
        final alreadyExists = _providers.any((p) => p.id == user.id);
        if (!alreadyExists) {
          final initials = name
              .trim()
              .split(' ')
              .map((e) => e.isNotEmpty ? e[0] : '')
              .take(2)
              .join()
              .toUpperCase();
          final newProvider = ProviderModel(
            id: user.id,
            name: name.trim(),
            businessName: (businessName != null && businessName.trim().isNotEmpty)
                ? businessName.trim()
                : '${name.trim()} Services',
            category: category ?? 'Home Repair and Maintenance',
            shortDescription: 'Professional local services.',
            bio: 'Newly registered service provider on ServiceFinder.',
            location: user.address ?? 'Springfield Metro Area',
            barangay: barangay?.trim(),
            city: city?.trim(),
            municipality: municipality?.trim(),
            contactPhone: phone.trim(),
            contactEmail: email.trim(),
            rating: 5.0,
            reviewCount: 1,
            experienceYears: 1,
            isAvailable: true,
            badges: ['New Provider', 'Verified Phone'],
            avatarInitials: initials.isEmpty ? 'P' : initials,
            avatarColorHex: 0xFF0D2C54,
            services: [],
          );
          _providers.insert(0, newProvider);
          _firebaseService.saveProvider(newProvider).catchError((_) {});
        }
      }

      await _saveSession(_currentUser!);
      _startFirestoreStreams();
      await refreshProvidersAndInquiries();
      notifyListeners();
    } catch (e) {
      debugPrint('Firebase registration error: $e');
      rethrow;
    }
  }

  void registerUser({
    required String name,
    required String email,
    required String phone,
    required UserRole role,
    String? category,
    String? businessName,
    String? location,
  }) {
    final userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
    final initials = name
        .trim()
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    _currentUser = UserModel(
      id: userId,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: role,
      address: location ?? 'Springfield Metro Area',
      avatarInitials: initials.isEmpty ? 'U' : initials,
    );

    if (role == UserRole.provider) {
      final newProvider = ProviderModel(
        id: userId,
        name: name.trim(),
        businessName: (businessName != null && businessName.trim().isNotEmpty)
            ? businessName.trim()
            : '${name.trim()} Services',
        category: category ?? 'Home Repair and Maintenance',
        shortDescription: 'Professional local services in Springfield.',
        bio: 'Welcome! I am a newly registered service provider on ServiceFinder ready to handle local resident requests with quality and care.',
        location: (location != null && location.trim().isNotEmpty)
            ? location.trim()
            : 'Springfield Metro Area',
        contactPhone: phone.trim(),
        contactEmail: email.trim(),
        rating: 5.0,
        reviewCount: 1,
        experienceYears: 2,
        isAvailable: true,
        badges: ['New Provider', 'Verified Phone'],
        avatarInitials: initials.isEmpty ? 'P' : initials,
        avatarColorHex: 0xFF0D2C54,
        services: [
          ServiceModel(
            id: 'srv_new_${DateTime.now().millisecondsSinceEpoch}',
            providerId: userId,
            title: 'Initial Consultation & Diagnostic',
            category: category ?? 'Home Repair and Maintenance',
            description: 'On-site evaluation of client requirements and detailed estimate.',
            price: 50.0,
            priceUnit: '/visit',
            isNegotiable: true,
            location: location ?? 'Springfield Metro Area',
            contactPhone: phone.trim(),
            contactEmail: email.trim(),
          ),
        ],
      );
      _providers.insert(0, newProvider);

      // Save to Firestore in background
      _firebaseService.saveProvider(newProvider).catchError((_) {});
    }

    notifyListeners();
  }

  void updateUserAddress(String address) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(address: address);
      _saveSession(_currentUser!);
      notifyListeners();
    }
  }

  void updateResidentProfile({
    required String name,
    required String phone,
    required String barangay,
    required String city,
    required String municipality,
  }) {
    if (_currentUser == null) return;
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanBarangay = barangay.trim();
    final cleanCity = city.trim();
    final cleanMun = municipality.trim();

    final initials = cleanName
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    final addressParts = [
      if (cleanBarangay.isNotEmpty) cleanBarangay,
      if (cleanCity.isNotEmpty) cleanCity,
      if (cleanMun.isNotEmpty) cleanMun,
    ];
    final formattedAddress = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : (_currentUser!.address ?? '');

    _currentUser = _currentUser!.copyWith(
      name: cleanName,
      phone: cleanPhone,
      barangay: cleanBarangay,
      city: cleanCity,
      municipality: cleanMun,
      address: formattedAddress,
      avatarInitials: initials.isEmpty ? 'R' : initials,
    );
    _saveSession(_currentUser!);
    notifyListeners();

    _firebaseService.saveResidentProfile(_currentUser!).catchError((_) {});
  }

  Future<void> logout() async {
    try {
      await _firebaseService.signOut();
    } catch (_) {}
    await _clearSession();
    _currentUser = null;
    _messagesByInquiry.clear();
    _readInquiryIds.clear();
    notifyListeners();
  }

  // --- Search & Filtering ---

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  List<ProviderModel> getFilteredProviders({String? query, String? category}) {
    final effectiveQuery = (query ?? _searchQuery).trim().toLowerCase();
    final effectiveCategory = category ?? _selectedCategory;

    return _providers.where((provider) {
      final matchesCategory =
          effectiveCategory == null ||
          effectiveCategory.isEmpty ||
          provider.category.toLowerCase() == effectiveCategory.toLowerCase();

      if (!matchesCategory) return false;

      if (effectiveQuery.isEmpty) return true;

      final matchesName = provider.name.toLowerCase().contains(effectiveQuery);
      final matchesBusiness = provider.businessName.toLowerCase().contains(
        effectiveQuery,
      );
      final matchesDescription = provider.shortDescription
          .toLowerCase()
          .contains(effectiveQuery);
      final matchesLocation = provider.location.toLowerCase().contains(
        effectiveQuery,
      );
      final matchesService = provider.services.any(
        (s) =>
            s.title.toLowerCase().contains(effectiveQuery) ||
            s.description.toLowerCase().contains(effectiveQuery),
      );

      return matchesName ||
          matchesBusiness ||
          matchesDescription ||
          matchesLocation ||
          matchesService;
    }).toList();
  }

  ProviderModel? getProviderById(String id) {
    try {
      return _providers.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // --- Provider Profile & Service Management with Firestore Sync ---

  void saveProviderModel(ProviderModel updatedProvider) {
    final index = _providers.indexWhere((p) => p.id == updatedProvider.id);
    if (index != -1) {
      _providers[index] = updatedProvider;
      if (_currentUser != null && _currentUser!.id == updatedProvider.id) {
        _currentUser = _currentUser!.copyWith(
          name: updatedProvider.name,
          email: updatedProvider.contactEmail,
          phone: updatedProvider.contactPhone,
          address: updatedProvider.location,
        );
      }
      notifyListeners();
      _firebaseService.saveProvider(updatedProvider).catchError((_) {});
    }
  }

  void updateProviderProfile({
    required String providerId,
    required String name,
    required String businessName,
    required String category,
    required String shortDescription,
    required String bio,
    required String location,
    required String contactPhone,
    required String contactEmail,
    required bool isAvailable,
    required int experienceYears,
  }) {
    final index = _providers.indexWhere((p) => p.id == providerId);
    if (index != -1) {
      final current = _providers[index];
      final updatedProvider = current.copyWith(
        name: name,
        businessName: businessName,
        category: category,
        shortDescription: shortDescription,
        bio: bio,
        location: location,
        contactPhone: contactPhone,
        contactEmail: contactEmail,
        isAvailable: isAvailable,
        experienceYears: experienceYears,
      );

      _providers[index] = updatedProvider;

      if (_currentUser != null && _currentUser!.id == providerId) {
        _currentUser = _currentUser!.copyWith(
          name: name,
          email: contactEmail,
          phone: contactPhone,
          address: location,
        );
      }
      notifyListeners();

      // Sync to Firestore
      _firebaseService.saveProvider(updatedProvider).catchError((_) {});
    }
  }

  void addService(ServiceModel service) {
    final providerIndex = _providers.indexWhere(
      (p) => p.id == service.providerId,
    );
    if (providerIndex != -1) {
      final provider = _providers[providerIndex];
      final updatedServices = List<ServiceModel>.from(provider.services)
        ..add(service);
      final updatedProvider = provider.copyWith(services: updatedServices);
      _providers[providerIndex] = updatedProvider;
      notifyListeners();

      // Sync to Firestore
      _firebaseService.saveProvider(updatedProvider).catchError((_) {});
    }
  }

  void updateService(ServiceModel updatedService) {
    final providerIndex = _providers.indexWhere(
      (p) => p.id == updatedService.providerId,
    );
    if (providerIndex != -1) {
      final provider = _providers[providerIndex];
      final updatedServices = provider.services.map((s) {
        return s.id == updatedService.id ? updatedService : s;
      }).toList();
      final updatedProvider = provider.copyWith(services: updatedServices);
      _providers[providerIndex] = updatedProvider;
      notifyListeners();

      // Sync to Firestore
      _firebaseService.saveProvider(updatedProvider).catchError((_) {});
    }
  }

  void deleteService(String providerId, String serviceId) {
    final providerIndex = _providers.indexWhere((p) => p.id == providerId);
    if (providerIndex != -1) {
      final provider = _providers[providerIndex];
      final updatedServices = provider.services
          .where((s) => s.id != serviceId)
          .toList();
      final updatedProvider = provider.copyWith(services: updatedServices);
      _providers[providerIndex] = updatedProvider;
      notifyListeners();

      // Sync to Firestore
      _firebaseService.saveProvider(updatedProvider).catchError((_) {});
    }
  }

  // --- Inquiries with Firestore Sync ---

  void submitInquiry(InquiryModel inquiry) {
    _inquiries.insert(0, inquiry);
    notifyListeners();

    // Persist to Cloud Firestore
    _firebaseService.submitInquiry(inquiry).catchError((_) {});
  }

  void updateInquiryStatus(String inquiryId, String status) {
    final index = _inquiries.indexWhere((inq) => inq.id == inquiryId);
    if (index != -1) {
      final updated = _inquiries[index].copyWith(status: status);
      _inquiries[index] = updated;
      notifyListeners();
      _firebaseService.submitInquiry(updated).catchError((_) {});
    }
  }

  void deleteInquiry(String inquiryId) {
    _inquiries.removeWhere((inq) => inq.id == inquiryId);
    notifyListeners();

    // Delete from Cloud Firestore
    _firebaseService.deleteInquiry(inquiryId).catchError((_) {});
  }

  List<InquiryModel> getResidentInquiries() {
    if (_currentUser == null) return [];
    final userEmail = _currentUser!.email.trim().toLowerCase();
    final userPhone = _currentUser!.phone.trim().toLowerCase();

    return _inquiries.where((inq) {
      final inqEmail = inq.residentEmail.trim().toLowerCase();
      final inqPhone = inq.residentPhone.trim().toLowerCase();

      final emailMatch = userEmail.isNotEmpty && inqEmail == userEmail;
      final phoneMatch = userPhone.isNotEmpty && inqPhone == userPhone;

      return emailMatch || phoneMatch;
    }).toList();
  }

  List<InquiryModel> getProviderInquiries(String providerId) {
    if (providerId.trim().isEmpty) return [];
    return _inquiries.where((inq) => inq.providerId == providerId).toList();
  }

  // --- Messaging ---

  final Set<String> _readInquiryIds = {};

  bool isInquiryRead(String inquiryId) => _readInquiryIds.contains(inquiryId);

  void markInquiryRead(String inquiryId) {
    if (_readInquiryIds.add(inquiryId)) {
      notifyListeners();
    }
  }

  bool isConversationUnread(InquiryModel inquiry) {
    if (_readInquiryIds.contains(inquiry.id)) return false;
    final messages = getMessagesForInquiry(inquiry);
    if (messages.isEmpty) return false;
    final myRole = isProviderLoggedIn ? 'provider' : 'resident';
    return messages.last.senderRole != myRole;
  }

  int get unreadMessageCount {
    if (_currentUser == null) return 0;
    final List<InquiryModel> conversations;
    if (isProviderLoggedIn) {
      final provider = currentProvider;
      conversations = provider != null
          ? getProviderInquiries(provider.id)
          : <InquiryModel>[];
    } else {
      conversations = getResidentInquiries();
    }
    return conversations.where(isConversationUnread).length;
  }

  void updateCachedMessages(
    String inquiryId,
    List<ChatMessageModel> messages,
  ) {
    if (messages.isEmpty) return;
    final existing = _messagesByInquiry[inquiryId];
    if (existing != null &&
        existing.length == messages.length &&
        existing.last.id == messages.last.id) {
      return;
    }
    if (existing != null && messages.length > existing.length) {
      final myRole = isProviderLoggedIn ? 'provider' : 'resident';
      if (messages.last.senderRole != myRole) {
        _readInquiryIds.remove(inquiryId);
      }
    }
    _messagesByInquiry[inquiryId] = List<ChatMessageModel>.from(messages);
    notifyListeners();
  }

  List<ChatMessageModel> getMessagesForInquiry(InquiryModel inquiry) {
    final existing = _messagesByInquiry[inquiry.id];
    if (existing != null && existing.isNotEmpty) {
      return List.unmodifiable(existing);
    }
    if (inquiry.message.trim().isNotEmpty) {
      final initial = ChatMessageModel(
        id: 'msg_init_${inquiry.id}',
        inquiryId: inquiry.id,
        senderId: inquiry.residentEmail,
        senderName: inquiry.residentName,
        senderRole: 'resident',
        text: inquiry.message.trim(),
        createdAt: inquiry.createdAt,
      );
      _messagesByInquiry[inquiry.id] = [initial];
      return List.unmodifiable(_messagesByInquiry[inquiry.id]!);
    }
    return const [];
  }

  /// Returns the timestamp of the most recent message in [inquiry],
  /// falling back to [inquiry.createdAt] if no messages are cached yet.
  DateTime getLastMessageTime(InquiryModel inquiry) {
    final msgs = _messagesByInquiry[inquiry.id];
    if (msgs == null || msgs.isEmpty) return inquiry.createdAt;
    var latest = inquiry.createdAt;
    for (final m in msgs) {
      if (m.createdAt.isAfter(latest)) {
        latest = m.createdAt;
      }
    }
    return latest;
  }

  Stream<List<ChatMessageModel>> streamMessagesForInquiry(String inquiryId) {
    return _firebaseService.getMessagesStream(inquiryId);
  }

  void sendChatMessage({required InquiryModel inquiry, required String text}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _currentUser == null) return;

    // Ensure initial inquiry message is seeded first if list was empty
    getMessagesForInquiry(inquiry);

    final role = _currentUser!.isProvider ? 'provider' : 'resident';
    final msg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      inquiryId: inquiry.id,
      senderId: _currentUser!.id,
      senderName: _currentUser!.name,
      senderRole: role,
      text: trimmed,
      createdAt: DateTime.now(),
    );

    final list = _messagesByInquiry.putIfAbsent(inquiry.id, () => []);
    list.add(msg);
    notifyListeners();

    _firebaseService.sendMessage(msg).catchError((_) {});
  }

  Future<void> clearChatHistory(String inquiryId) async {
    _messagesByInquiry[inquiryId] = [];
    notifyListeners();
    await _firebaseService.clearMessagesForInquiry(inquiryId);
  }

  /// Updates the current user's profile photo URL in memory, SharedPreferences,
  /// and (if the user is a provider) in their local provider listing.
  Future<void> updateCurrentUserPhotoUrl(String photoUrl) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(photoUrl: photoUrl);
    await _saveSession(_currentUser!);

    if (_currentUser!.isProvider) {
      final idx = _providers.indexWhere((p) => p.id == _currentUser!.id);
      if (idx != -1) {
        _providers[idx] = _providers[idx].copyWith(photoUrl: photoUrl);
      }
    }
    notifyListeners();
  }

  void resetData() {
    _providers = [];
    _inquiries = [];
    notifyListeners();
  }
}

/// InheritedNotifier that allows descendant widgets to observe [AppState]
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'No AppStateScope found in context');
    return scope!.notifier!;
  }
}
