import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Custom exception thrown when picking, cropping, or saving a profile photo fails.
class ProfilePhotoException implements Exception {
  final String message;

  const ProfilePhotoException(this.message);

  @override
  String toString() => message;
}

/// Service that handles picking, 1:1 square cropping, compressing, and saving
/// `photoUrl` (as a compact JPEG data URI) directly in Cloud Firestore
/// (`users/{userId}`), working 100% free on the Firebase Spark plan.
class ProfilePhotoService {
  final ImagePicker _picker;
  final ImageCropper _cropper;
  final FirebaseFirestore _firestore;

  ProfilePhotoService({
    ImagePicker? picker,
    ImageCropper? cropper,
    FirebaseFirestore? firestore,
  })  : _picker = picker ?? ImagePicker(),
        _cropper = cropper ?? ImageCropper(),
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Picks an image from [source] (camera or gallery), opens a 1:1 cropper
  /// with a circular preview, compresses it (~400x400, quality 72), and saves
  /// the resulting JPEG data URI to `users/{userId}` under `photoUrl`.
  ///
  /// Returns the saved `photoUrl` string, or `null` if the user cancelled
  /// picking or cropping. Throws [ProfilePhotoException] on errors.
  Future<String?> pickCropAndUpload(
    BuildContext context, {
    required String userId,
    required ImageSource source,
    bool isProvider = false,
  }) async {
    // 1. Pick image from camera or gallery.
    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
    } on MissingPluginException {
      throw const ProfilePhotoException(
        'Photo plugins not loaded yet. Please stop and re-run the app (flutter run).',
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('denied') || code.contains('permission')) {
        throw const ProfilePhotoException(
          'Permission denied. Please allow camera/photo access in Settings.',
        );
      }
      throw ProfilePhotoException(e.message ?? 'Could not pick image.');
    } catch (e) {
      throw ProfilePhotoException('Could not access camera or gallery: $e');
    }

    // User cancelled picking — do nothing.
    if (picked == null) return null;
    if (!context.mounted) return null;

    // 2. Crop to 1:1 square with circular preview and compress (~400x400, quality 72)
    //    so the base64 JPEG stays small (~15-45 KB) inside Firestore.
    final CroppedFile? cropped;
    try {
      cropped = await _cropper.cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        maxWidth: 400,
        maxHeight: 400,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 72,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: const Color(0xFF1E293B),
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            cropStyle: CropStyle.circle,
          ),
          IOSUiSettings(
            title: 'Crop Profile Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            cropStyle: CropStyle.circle,
          ),
          WebUiSettings(
            context: context,
            presentStyle: WebPresentStyle.dialog,
            size: const CropperSize(width: 340, height: 340),
          ),
        ],
      );
    } catch (e) {
      throw ProfilePhotoException('Failed to crop image: $e');
    }

    // User cancelled cropping — do nothing.
    if (cropped == null) return null;

    // 3. Encode cropped JPEG bytes as a compact data URI and save to Firestore.
    final String dataUrl;
    try {
      final authUid = FirebaseAuth.instance.currentUser?.uid;
      if (authUid == null) {
        throw const ProfilePhotoException(
          'Not signed in to Firebase Auth. Please sign out and sign in again.',
        );
      }

      final Uint8List bytes = await cropped.readAsBytes();
      if (bytes.lengthInBytes > 700 * 1024) {
        throw const ProfilePhotoException(
          'Image is too large. Please choose a smaller photo.',
        );
      }
      dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      final roleGroup = isProvider ? 'providers' : 'residents';
      await _firestore
          .collection('users')
          .doc(roleGroup)
          .collection('accounts')
          .doc(userId)
          .set({'photoUrl': dataUrl}, SetOptions(merge: true))
          .timeout(const Duration(seconds: 15));
    } on ProfilePhotoException {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const ProfilePhotoException(
          'Firestore permission denied. Publish the Firestore rules in Firebase Console.',
        );
      }
      throw ProfilePhotoException('Firestore error (${e.code}): ${e.message}');
    } catch (e) {
      throw ProfilePhotoException('Failed to save profile photo: $e');
    }

    return dataUrl;
  }

  /// Streams `photoUrl` for [userId] from
  /// `users/{providers|residents}/accounts/{userId}` in Firestore so all users
  /// see updates in real time.
  Stream<String?> streamUserPhotoUrl(String userId, {bool isProvider = false}) {
    if (userId.trim().isEmpty) return const Stream.empty();
    final roleGroup = isProvider ? 'providers' : 'residents';
    return _firestore
        .collection('users')
        .doc(roleGroup)
        .collection('accounts')
        .doc(userId)
        .snapshots()
        .map((snap) {
      final url = (snap.data()?['photoUrl'] ?? '').toString().trim();
      return url.isEmpty ? null : url;
    });
  }
}
