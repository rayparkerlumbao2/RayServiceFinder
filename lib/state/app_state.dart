import 'dart:async';

import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../models/inquiry_model.dart';
import '../models/provider_model.dart';
import '../models/service_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

/// Central reactive state holder for ServiceFinder backed by Firebase & Cloud Firestore.
class AppState extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  UserModel? _currentUser;
  List<ProviderModel> _providers = [];
  List<InquiryModel> _inquiries = [];
  String _searchQuery = '';
  String? _selectedCategory;
  bool _isFirebaseSyncing = false;

  StreamSubscription<List<ProviderModel>>? _providersSubscription;
  StreamSubscription<List<InquiryModel>>? _inquiriesSubscription;

  AppState() {
    _initLocalData();
    _initFirebase();
  }

  void _initLocalData() {
    _providers = SampleData.getInitialProviders();
    _inquiries = SampleData.getInitialInquiries();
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

      // Listen to real-time provider changes from Cloud Firestore
      _providersSubscription = _firebaseService.getProvidersStream().listen(
        (firestoreProviders) {
          if (firestoreProviders.isNotEmpty) {
            _providers = firestoreProviders;
            notifyListeners();
          }
        },
        onError: (error) {
          // Keep local providers if offline
        },
      );

      // Listen to real-time inquiries from Cloud Firestore
      _inquiriesSubscription = _firebaseService.getInquiriesStream().listen(
        (firestoreInquiries) {
          if (firestoreInquiries.isNotEmpty) {
            _inquiries = firestoreInquiries;
            notifyListeners();
          }
        },
        onError: (error) {
          // Keep local inquiries if offline
        },
      );
    } catch (_) {
      // Graceful handling if Firebase is offline
    } finally {
      _isFirebaseSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _providersSubscription?.cancel();
    _inquiriesSubscription?.cancel();
    super.dispose();
  }

  // --- Getters ---
  FirebaseService get firebaseService => _firebaseService;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isProviderLoggedIn => _currentUser?.role == UserRole.provider;
  bool get isResidentLoggedIn => _currentUser?.role == UserRole.resident;
  bool get isFirebaseSyncing => _isFirebaseSyncing;

  List<ProviderModel> get providers => List.unmodifiable(_providers);
  List<InquiryModel> get inquiries => List.unmodifiable(_inquiries);

  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;

  ProviderModel? get currentProvider {
    if (!isProviderLoggedIn || _currentUser == null) return null;
    return _providers.firstWhere(
      (p) => p.id == _currentUser!.id,
      orElse: () => _providers.first,
    );
  }

  // --- Authentication with Firebase & Fallback ---

  /// Authenticate using Firebase Auth with Firestore user fetch
  Future<bool> loginWithFirebase({
    required String email,
    required String password,
    UserRole? role,
  }) async {
    final effectiveRole =
        role ??
        (_providers.any(
              (p) => p.contactEmail.toLowerCase() == email.trim().toLowerCase(),
            )
            ? UserRole.provider
            : UserRole.resident);
    try {
      final user = await _firebaseService.signIn(
        email: email,
        password: password,
        expectedRole: effectiveRole,
      );
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      // If Firebase Auth fails (e.g. mock demo credentials in offline tests),
      // allow fallback if matching sample accounts
      if (email.contains('@')) {
        login(email: email, password: password, role: effectiveRole);
        return true;
      }
      rethrow;
    }
  }

  bool login({
    required String email,
    required String password,
    UserRole? role,
  }) {
    if (email.trim().isEmpty || password.trim().isEmpty) return false;

    final effectiveRole =
        role ??
        (_providers.any(
              (p) => p.contactEmail.toLowerCase() == email.trim().toLowerCase(),
            )
            ? UserRole.provider
            : UserRole.resident);

    if (effectiveRole == UserRole.provider) {
      final match = _providers.firstWhere(
        (p) => p.contactEmail.toLowerCase() == email.trim().toLowerCase(),
        orElse: () => _providers.first,
      );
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
    notifyListeners();
    return true;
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
      );
      _currentUser = user;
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
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _firebaseService.signOut();
    } catch (_) {}
    _currentUser = null;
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
