import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/inquiry_model.dart';
import '../models/provider_model.dart';
import '../models/user_model.dart';

class FirebaseService {
  /// Checks whether a Firebase app instance has been initialized
  bool get isInitialized {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseAuth? get auth => isInitialized ? FirebaseAuth.instance : null;
  FirebaseFirestore? get firestore => isInitialized ? FirebaseFirestore.instance : null;

  User? get currentFirebaseUser => auth?.currentUser;

  // Collection References (safely accessed)
  CollectionReference<Map<String, dynamic>>? get usersCollection =>
      firestore?.collection('users');

  CollectionReference<Map<String, dynamic>>? get providersCollection =>
      firestore?.collection('providers');

  CollectionReference<Map<String, dynamic>>? get inquiriesCollection =>
      firestore?.collection('inquiries');

  /// Seeds default providers to Cloud Firestore if collection is empty
  Future<void> seedInitialDataIfEmpty(
    List<ProviderModel> defaultProviders,
    List<InquiryModel> defaultInquiries,
  ) async {
    if (!isInitialized || firestore == null) return;
    try {
      final col = providersCollection;
      if (col == null) return;

      final snapshot = await col
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 3));

      if (snapshot.docs.isEmpty) {
        final batch = firestore!.batch();

        for (final provider in defaultProviders) {
          final docRef = col.doc(provider.id);
          batch.set(docRef, provider.toMap());
        }

        final inqCol = inquiriesCollection;
        if (inqCol != null) {
          for (final inquiry in defaultInquiries) {
            final docRef = inqCol.doc(inquiry.id);
            batch.set(docRef, inquiry.toMap());
          }
        }

        await batch.commit().timeout(const Duration(seconds: 4));
      }
    } catch (_) {
      // Fallback silently if offline or Firestore database not yet created
    }
  }

  // --- Authentication ---

  /// Register user with Firebase Auth and save user metadata in Firestore
  Future<UserModel> registerUser({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? category,
    String? businessName,
    String? location,
  }) async {
    if (!isInitialized || auth == null) {
      throw Exception('Firebase is not initialized on this platform.');
    }

    final credential = await auth!
        .createUserWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        )
        .timeout(const Duration(seconds: 10));

    final uid = credential.user!.uid;
    final initials = name.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase();

    final user = UserModel(
      id: uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: role,
      address: location ?? 'Springfield Metro Area',
      avatarInitials: initials.isEmpty ? (role == UserRole.provider ? 'P' : 'R') : initials,
    );

    // Save user profile to Firestore
    try {
      await usersCollection
          ?.doc(uid)
          .set(user.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore users collection write error: $e');
      rethrow;
    }

    // If registering as a provider, create their public provider profile in Firestore
    if (role == UserRole.provider) {
      final provider = ProviderModel(
        id: uid,
        name: name.trim(),
        businessName: (businessName != null && businessName.trim().isNotEmpty)
            ? businessName.trim()
            : '${name.trim()} Services',
        category: category ?? 'Home Repair and Maintenance',
        shortDescription: 'Professional local service provider in Springfield.',
        bio: 'Welcome! I am a verified local service provider on ServiceFinder, dedicated to providing reliable, top-quality services.',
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
        services: [],
      );

      try {
        await providersCollection
            ?.doc(uid)
            .set(provider.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Firestore providers collection write error: $e');
        rethrow;
      }
    }

    return user;
  }

  /// Sign in with Firebase Auth and retrieve user document from Firestore
  Future<UserModel> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    if (!isInitialized || auth == null) {
      throw Exception('Firebase is not initialized on this platform.');
    }

    final credential = await auth!
        .signInWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        )
        .timeout(const Duration(seconds: 10));

    final uid = credential.user!.uid;

    DocumentSnapshot<Map<String, dynamic>>? userDoc;
    try {
      userDoc = await usersCollection
          ?.doc(uid)
          .get()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}

    if (userDoc != null && userDoc.exists && userDoc.data() != null) {
      return UserModel.fromMap(userDoc.data()!, uid);
    } else {
      final initials = email.substring(0, 1).toUpperCase();
      final user = UserModel(
        id: uid,
        name: email.split('@').first,
        email: email.trim(),
        phone: '+1 (555) 000-0000',
        role: expectedRole,
        address: 'Springfield Area',
        avatarInitials: initials,
      );
      try {
        await usersCollection
            ?.doc(uid)
            .set(user.toMap(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
      return user;
    }
  }

  Future<void> signOut() async {
    if (isInitialized && auth != null) {
      await auth!.signOut();
    }
  }

  // --- Real-time Streams from Firestore ---

  /// Stream of providers in Firestore
  Stream<List<ProviderModel>> getProvidersStream() {
    final col = providersCollection;
    if (!isInitialized || col == null) {
      return const Stream.empty();
    }
    return col.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ProviderModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Stream of all inquiries in Firestore
  Stream<List<InquiryModel>> getInquiriesStream() {
    final col = inquiriesCollection;
    if (!isInitialized || col == null) {
      return const Stream.empty();
    }
    return col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return InquiryModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  // --- Provider Operations ---

  Future<void> saveProvider(ProviderModel provider) async {
    if (!isInitialized) return;
    try {
      await providersCollection
          ?.doc(provider.id)
          .set(provider.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  // --- Inquiry Operations ---

  Future<void> submitInquiry(InquiryModel inquiry) async {
    if (!isInitialized) return;
    try {
      await inquiriesCollection
          ?.doc(inquiry.id)
          .set(inquiry.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> deleteInquiry(String inquiryId) async {
    if (!isInitialized) return;
    try {
      await inquiriesCollection
          ?.doc(inquiryId)
          .delete()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }
}
