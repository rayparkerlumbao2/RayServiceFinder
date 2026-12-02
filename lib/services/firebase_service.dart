import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/chat_message_model.dart';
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

  String _roleGroupName(UserRole role) {
    switch (role) {
      case UserRole.provider:
        return 'providers';
      case UserRole.admin:
        return 'admin';
      case UserRole.resident:
        return 'residents';
    }
  }

  /// Subcollection for a specific role under `users/{residents|providers|admin}/accounts`.
  CollectionReference<Map<String, dynamic>>? usersCollectionForRole(
    UserRole role,
  ) => firestore
      ?.collection('users')
      .doc(_roleGroupName(role))
      .collection('accounts');

  /// Providers now live under `users/providers/accounts` (no top-level `providers` collection).
  CollectionReference<Map<String, dynamic>>? get providersCollection =>
      usersCollectionForRole(UserRole.provider);

  CollectionReference<Map<String, dynamic>>? get inquiriesCollection =>
      firestore?.collection('inquiries');

  CollectionReference<Map<String, dynamic>>? get locationsCollection =>
      firestore?.collection('locations');

  Future<void> _ensureRoleGroupDoc(UserRole role) async {
    final group = _roleGroupName(role);
    try {
      await usersCollection
          ?.doc(group)
          .set({'role': group}, SetOptions(merge: true))
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  String _normalizeLocationName(String raw, {String fallback = 'Unspecified'}) {
    final cleaned = raw.trim().replaceAll('/', '-');
    if (cleaned.isEmpty) return fallback;
    return cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Migrate any flat `locations/{uid}` or `locations/{mun}/accounts/{uid}`
  /// documents into `locations/{municipality}/{city}/{uid}`.
  Future<void> _migrateLocationsIfNeeded() async {
    try {
      final locCol = locationsCollection;
      if (locCol == null) return;

      final locSnap = await locCol
          .limit(50)
          .get()
          .timeout(const Duration(seconds: 3));
      final migBatch = firestore!.batch();
      bool hasChanges = false;

      for (final doc in locSnap.docs) {
        final data = doc.data();
        if (data.containsKey('userId')) {
          final mun = (data['municipality'] ?? '').toString().trim();
          final city = (data['city'] ?? '').toString().trim();
          final munKey = _normalizeLocationName(
            mun.isNotEmpty ? mun : city,
            fallback: 'Unspecified',
          );
          final cityColName = _normalizeLocationName(
            city.isNotEmpty ? city : mun,
            fallback: 'Unspecified',
          );
          final munDocRef = locCol.doc(munKey);
          migBatch.set(munDocRef, {
            'municipality': munKey,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          migBatch.set(
            munDocRef.collection(cityColName).doc(doc.id),
            data,
            SetOptions(merge: true),
          );
          migBatch.delete(doc.reference);
          hasChanges = true;
        } else {
          final oldAccounts = await doc.reference
              .collection('accounts')
              .limit(50)
              .get()
              .timeout(const Duration(seconds: 3));
          for (final accDoc in oldAccounts.docs) {
            final accData = accDoc.data();
            final city = (accData['city'] ?? '').toString().trim();
            final mun = (accData['municipality'] ?? '').toString().trim();
            final cityColName = _normalizeLocationName(
              city.isNotEmpty ? city : mun,
              fallback: 'Unspecified',
            );
            migBatch.set(
              doc.reference.collection(cityColName).doc(accDoc.id),
              accData,
              SetOptions(merge: true),
            );
            migBatch.delete(accDoc.reference);
            hasChanges = true;
          }
        }
      }

      if (hasChanges) {
        await migBatch.commit().timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Seeds default providers to Cloud Firestore if collection is empty
  Future<void> seedInitialDataIfEmpty(
    List<ProviderModel> defaultProviders,
    List<InquiryModel> defaultInquiries,
  ) async {
    if (!isInitialized || firestore == null) return;
    try {
      final col = providersCollection;
      if (col == null) return;

      // Ensure `residents`, `providers`, and `admin` documents exist under `users`.
      await Future.wait([
        _ensureRoleGroupDoc(UserRole.resident),
        _ensureRoleGroupDoc(UserRole.provider),
        _ensureRoleGroupDoc(UserRole.admin),
      ]);

      // Remove any legacy documents from the old top-level `providers` collection.
      try {
        final legacySnap = await firestore!
            .collection('providers')
            .limit(50)
            .get()
            .timeout(const Duration(seconds: 3));
        if (legacySnap.docs.isNotEmpty) {
          final cleanupBatch = firestore!.batch();
          for (final doc in legacySnap.docs) {
            cleanupBatch.delete(doc.reference);
          }
          await cleanupBatch.commit().timeout(const Duration(seconds: 3));
        }
      } catch (_) {}

      await _migrateLocationsIfNeeded();

      final snapshot = await col
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 3));

      if (snapshot.docs.isEmpty) {
        final batch = firestore!.batch();

        for (final provider in defaultProviders) {
          final docRef = col.doc(provider.id);
          batch.set(docRef, {
            ...provider.toMap(),
            'role': 'provider',
          });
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

      // Seed pre-created admin user under `users/admin/accounts/user_admin_01`
      final adminDocRef =
          usersCollectionForRole(UserRole.admin)?.doc('user_admin_01');
      if (adminDocRef != null) {
        try {
          final adminSnap = await adminDocRef.get().timeout(const Duration(seconds: 2));
          if (!adminSnap.exists) {
            await adminDocRef.set({
              'id': 'user_admin_01',
              'name': 'System Administrator',
              'email': 'admin@servicefinder.com',
              'phone': '+63 912 000 0000',
              'role': 'admin',
              'address': 'Central Admin Office',
              'avatarInitials': 'AD',
            });
          }
        } catch (_) {}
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
    String? barangay,
    String? city,
    String? municipality,
  }) async {
    if (!isInitialized || auth == null) {
      throw Exception('Firebase is not initialized on this platform.');
    }

    late String uid;

    try {
      final credential = await auth!
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password.trim(),
          )
          .timeout(const Duration(seconds: 10));
      uid = credential.user!.uid;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuth register error code: ${e.code}');
      if (e.code == 'email-already-in-use') {
        // Firebase Auth has this account but the Firestore profile may have
        // been deleted manually. Try signing in with the same password and
        // check if any Firestore profile exists. If not, it's an orphaned
        // Auth account — we complete registration with the new details.
        String? orphanUid;
        try {
          final signInCred = await auth!
              .signInWithEmailAndPassword(
                email: email.trim(),
                password: password.trim(),
              )
              .timeout(const Duration(seconds: 10));
          orphanUid = signInCred.user!.uid;
        } on FirebaseAuthException catch (signInErr) {
          debugPrint('FirebaseAuth signIn for orphan check error: ${signInErr.code}');
          // Wrong password = a real different user owns this Auth account
          throw Exception('email-already-in-use');
        }

        // Sign-in succeeded — check if Firestore profile exists for ANY role
        bool profileExists = false;
        try {
          for (final roleCheck in [UserRole.resident, UserRole.provider, UserRole.admin]) {
            final col = usersCollectionForRole(roleCheck);
            if (col == null) continue;
            final doc = await col
                .doc(orphanUid)
                .get()
                .timeout(const Duration(seconds: 3));
            if (doc.exists) {
              profileExists = true;
              break;
            }
          }
        } catch (_) {
          // Firestore unavailable — treat as profile-not-found and try to re-create
        }

        if (profileExists) {
          // Real existing account with a Firestore profile — cannot re-register
          throw Exception('email-already-in-use');
        }

        // Orphaned Auth account (no Firestore profile) — reuse the uid,
        // purge any leftover inquiries/messages/provider data from the
        // deleted account, and fall through to write a fresh profile below.
        uid = orphanUid;
        await cleanupUserRelatedData(uid: uid, email: email.trim());
      } else {
        rethrow;
      }
    }
    final initials = name.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase();

    final cleanBarangay = barangay?.trim() ?? '';
    final cleanCity = city?.trim() ?? '';
    final cleanMunicipality = municipality?.trim() ?? '';
    final parts = [
      if (cleanBarangay.isNotEmpty) cleanBarangay,
      if (cleanCity.isNotEmpty) cleanCity,
      if (cleanMunicipality.isNotEmpty) cleanMunicipality,
    ];
    final formattedAddress = parts.isNotEmpty
        ? parts.join(', ')
        : (location?.trim().isNotEmpty == true
            ? location!.trim()
            : 'Springfield Metro Area');

    final user = UserModel(
      id: uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: role,
      address: formattedAddress,
      barangay: cleanBarangay,
      city: cleanCity,
      municipality: cleanMunicipality,
      avatarInitials: initials.isEmpty ? (role == UserRole.provider ? 'P' : 'R') : initials,
    );

    // Save user profile under `users/{residents|providers|admin}/accounts/{uid}`
    await _ensureRoleGroupDoc(role);
    try {
      await usersCollectionForRole(role)?.doc(uid).set(user.toMap());
    } catch (e) {
      debugPrint('Firestore users role subcollection write error: $e');
      rethrow;
    }

    // Save location grouped by Municipality -> City subcollection:
    // `locations/{Municipality}/{City}/{uid}`
    final municipalityKey = _normalizeLocationName(
      cleanMunicipality.isNotEmpty ? cleanMunicipality : cleanCity,
      fallback: 'Unspecified',
    );
    final cityCollectionName = _normalizeLocationName(
      cleanCity.isNotEmpty ? cleanCity : cleanMunicipality,
      fallback: 'Unspecified',
    );
    try {
      final municipalityDoc = locationsCollection?.doc(municipalityKey);
      await municipalityDoc?.set({
        'municipality': municipalityKey,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await municipalityDoc?.collection(cityCollectionName).doc(uid).set({
        'userId': uid,
        'name': name.trim(),
        'role': role.name,
        'barangay': cleanBarangay,
        'city': cleanCity,
        'municipality': cleanMunicipality,
        'fullAddress': formattedAddress,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore locations collection write notice: $e');
    }

    // If registering as a provider, merge their provider profile into `users/providers/accounts/{uid}`
    if (role == UserRole.provider) {
      final provider = ProviderModel(
        id: uid,
        name: name.trim(),
        businessName: (businessName != null && businessName.trim().isNotEmpty)
            ? businessName.trim()
            : '${name.trim()} Services',
        category: category ?? 'Home Repair and Maintenance',
        shortDescription: 'Professional local service provider.',
        bio: 'Welcome! I am a verified local service provider on ServiceFinder, dedicated to providing reliable, top-quality services.',
        location: formattedAddress,
        barangay: cleanBarangay,
        city: cleanCity,
        municipality: cleanMunicipality,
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
        await providersCollection?.doc(uid).set({
          ...provider.toMap(),
          'role': 'provider',
        });
      } catch (e) {
        debugPrint('Firestore providers subcollection write error: $e');
        rethrow;
      }
    }

    return user;
  }

  /// Sign in with Firebase Auth and retrieve user document from `users/{role}/accounts/{uid}`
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
    final userDoc = await _fetchUserDocByUid(uid, preferredRole: expectedRole);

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
      await _ensureRoleGroupDoc(expectedRole);
      try {
        await usersCollectionForRole(expectedRole)
            ?.doc(uid)
            .set(user.toMap(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
      return user;
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _fetchUserDocByUid(
    String uid, {
    UserRole? preferredRole,
  }) async {
    final rolesToCheck = preferredRole != null
        ? [preferredRole, ...UserRole.values.where((r) => r != preferredRole)]
        : UserRole.values;

    for (final r in rolesToCheck) {
      try {
        final snap = await usersCollectionForRole(r)
            ?.doc(uid)
            .get()
            .timeout(const Duration(seconds: 3));
        if (snap != null && snap.exists && snap.data() != null) {
          return snap;
        }
      } catch (_) {}
    }

    try {
      final legacySnap = await usersCollection
          ?.doc(uid)
          .get()
          .timeout(const Duration(seconds: 3));
      if (legacySnap != null && legacySnap.exists && legacySnap.data() != null) {
        return legacySnap;
      }
    } catch (_) {}

    return null;
  }

  /// Restores the currently signed-in Firebase Auth user from Firestore.
  Future<UserModel?> restoreCurrentUser() async {
    if (!isInitialized) return null;
    final firebaseUser = currentFirebaseUser;
    if (firebaseUser == null) return null;

    final userDoc = await _fetchUserDocByUid(firebaseUser.uid);
    if (userDoc != null && userDoc.exists && userDoc.data() != null) {
      return UserModel.fromMap(userDoc.data()!, firebaseUser.uid);
    }
    return null;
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
          .set({
            ...provider.toMap(),
            'role': 'provider',
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> saveResidentProfile(UserModel user) async {
    if (!isInitialized) return;
    try {
      await _ensureRoleGroupDoc(UserRole.resident);
      await usersCollectionForRole(UserRole.resident)
          ?.doc(user.id)
          .set(user.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 3));

      final mun = (user.municipality ?? '').trim();
      final city = (user.city ?? '').trim();
      if (mun.isNotEmpty || city.isNotEmpty) {
        final munKey = _normalizeLocationName(
          mun.isNotEmpty ? mun : city,
          fallback: 'Unspecified',
        );
        final cityCol = _normalizeLocationName(
          city.isNotEmpty ? city : mun,
          fallback: 'Unspecified',
        );
        final munDoc = locationsCollection?.doc(munKey);
        await munDoc?.set({
          'municipality': munKey,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await munDoc?.collection(cityCol).doc(user.id).set({
          'userId': user.id,
          'name': user.name,
          'role': user.role.name,
          'barangay': user.barangay ?? '',
          'city': city,
          'municipality': mun,
          'fullAddress': user.address ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  /// Streams all registered resident accounts.
  Stream<List<UserModel>> getResidentsStream() {
    final col = usersCollectionForRole(UserRole.resident);
    if (!isInitialized || col == null) {
      return const Stream.empty();
    }
    return col.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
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
      final docRef = inquiriesCollection?.doc(inquiryId);
      if (docRef != null) {
        final msgSnap = await docRef
            .collection('messages')
            .get()
            .timeout(const Duration(seconds: 4));
        for (final msgDoc in msgSnap.docs) {
          await msgDoc.reference.delete();
        }
        await docRef.delete().timeout(const Duration(seconds: 3));
      }
    } catch (_) {}
  }

  /// Removes all leftover Firestore data (inquiries, chat messages, provider
  /// profile/services) associated with a deleted account's [uid] or [email].
  Future<void> cleanupUserRelatedData({String? uid, String? email}) async {
    if (!isInitialized) return;
    final normUid = uid?.trim() ?? '';
    final normEmail = email?.trim().toLowerCase() ?? '';

    try {
      final inqSnap =
          await inquiriesCollection?.get().timeout(const Duration(seconds: 5));
      if (inqSnap != null) {
        for (final doc in inqSnap.docs) {
          final data = doc.data();
          final docProviderId = (data['providerId'] ?? '').toString().trim();
          final docResidentEmail =
              (data['residentEmail'] ?? '').toString().trim().toLowerCase();
          final matchesUid = normUid.isNotEmpty && docProviderId == normUid;
          final matchesEmail =
              normEmail.isNotEmpty && docResidentEmail == normEmail;
          if (matchesUid || matchesEmail) {
            await deleteInquiry(doc.id);
          }
        }
      }
    } catch (_) {}

    if (normUid.isNotEmpty) {
      try {
        await providersCollection
            ?.doc(normUid)
            .delete()
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }

  // --- Messaging Operations ---

  Stream<List<ChatMessageModel>> getMessagesStream(String inquiryId) {
    final col = inquiriesCollection;
    if (!isInitialized || col == null) {
      return const Stream.empty();
    }
    return col
        .doc(inquiryId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ChatMessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  Future<void> sendMessage(ChatMessageModel message) async {
    if (!isInitialized) return;
    try {
      await inquiriesCollection
          ?.doc(message.inquiryId)
          .collection('messages')
          .doc(message.id)
          .set(message.toMap())
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> clearMessagesForInquiry(String inquiryId) async {
    if (!isInitialized) return;
    try {
      final docRef = inquiriesCollection?.doc(inquiryId);
      if (docRef != null) {
        final msgSnap = await docRef
            .collection('messages')
            .get()
            .timeout(const Duration(seconds: 4));
        for (final msgDoc in msgSnap.docs) {
          await msgDoc.reference.delete();
        }
      }
    } catch (_) {}
  }
}
