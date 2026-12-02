import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/profile_photo_service.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'motion_widgets.dart';

/// Reusable circular profile avatar that displays a cached network photo when
/// available, or falls back to a default placeholder icon / initials.
///
/// Pass [userId] to stream `photoUrl` from Firestore (`users/{userId}`), and/or
/// pass [photoUrl] directly. Set [editable] to `true` to allow tapping the
/// avatar to take a photo or choose one from the gallery.
class ProfileAvatar extends StatefulWidget {
  final String? userId;
  final String? photoUrl;
  final double radius;
  final bool editable;
  final bool isProvider;
  final String? initials;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final ValueChanged<String>? onPhotoUpdated;

  const ProfileAvatar({
    super.key,
    this.userId,
    this.photoUrl,
    this.radius = 24,
    this.editable = false,
    this.isProvider = false,
    this.initials,
    this.backgroundColor,
    this.foregroundColor,
    this.onPhotoUpdated,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  final ProfilePhotoService _photoService = ProfilePhotoService();
  bool _isUploading = false;
  String? _localOverrideUrl;
  Stream<String?>? _photoStream;
  String? _streamUserId;

  @override
  void initState() {
    super.initState();
    _syncStream();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.isProvider != widget.isProvider) {
      _syncStream();
    }
    if (widget.photoUrl != null &&
        widget.photoUrl!.isNotEmpty &&
        widget.photoUrl != oldWidget.photoUrl) {
      _localOverrideUrl = widget.photoUrl;
    }
  }

  void _syncStream() {
    final uid = widget.userId?.trim() ?? '';
    if (uid.isNotEmpty &&
        (_streamUserId != uid || _photoStream == null)) {
      _streamUserId = uid;
      _photoStream = _photoService
          .streamUserPhotoUrl(uid, isProvider: widget.isProvider)
          .asBroadcastStream();
    } else if (uid.isEmpty) {
      _streamUserId = null;
      _photoStream = null;
    }
  }

  void _showSourceSheet() {
    if (!widget.editable || _isUploading) return;
    final uid = widget.userId?.trim() ?? '';
    if (uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to update your photo.')),
      );
      return;
    }

    showAppModalSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Update Profile Photo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Take a photo',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handlePick(ImageSource.camera);
                },
              ),
              const SizedBox(height: 4),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Choose from gallery',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handlePick(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handlePick(ImageSource source) async {
    final uid = widget.userId?.trim() ?? '';
    if (uid.isEmpty || !mounted) return;

    setState(() => _isUploading = true);
    try {
      final url = await _photoService.pickCropAndUpload(
        context,
        userId: uid,
        source: source,
        isProvider: widget.isProvider,
      );

      // Cancelled by user — do nothing.
      if (url == null || !mounted) return;

      setState(() => _localOverrideUrl = url);
      await AppStateScope.of(context).updateCurrentUserPhotoUrl(url);
      widget.onPhotoUpdated?.call(url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated!')),
        );
      }
    } on ProfilePhotoException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to update profile photo.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final directUrl = (_localOverrideUrl ?? widget.photoUrl)?.trim();

    if (directUrl != null && directUrl.isNotEmpty) {
      return _buildAvatarContainer(directUrl);
    }

    if (_photoStream != null) {
      return StreamBuilder<String?>(
        stream: _photoStream,
        builder: (context, snapshot) {
          return _buildAvatarContainer(snapshot.data);
        },
      );
    }

    return _buildAvatarContainer(null);
  }

  Widget _buildAvatarContainer(String? effectiveUrl) {
    final diameter = widget.radius * 2;
    final bgColor = widget.backgroundColor ?? AppColors.primaryLight;
    final fgColor = widget.foregroundColor ?? AppColors.primary;

    Widget content;
    if (effectiveUrl != null && effectiveUrl.isNotEmpty) {
      if (effectiveUrl.startsWith('data:image/')) {
        final Uint8List? bytes = _decodeDataUri(effectiveUrl);
        content = bytes != null
            ? ClipOval(
                child: Image.memory(
                  bytes,
                  width: diameter,
                  height: diameter,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              )
            : _buildFallback(bgColor, fgColor);
      } else {
        content = ClipOval(
          child: CachedNetworkImage(
            imageUrl: effectiveUrl,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            placeholder: (_, _) => _buildFallback(bgColor, fgColor),
            errorWidget: (_, _, _) => _buildFallback(bgColor, fgColor),
          ),
        );
      }
    } else {
      content = _buildFallback(bgColor, fgColor);
    }

    final avatar = SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: content),
          if (_isUploading)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          if (widget.editable && !_isUploading)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );

    if (!widget.editable) return avatar;

    return PressScale(
      child: GestureDetector(
        onTap: _showSourceSheet,
        child: avatar,
      ),
    );
  }

  Uint8List? _decodeDataUri(String dataUri) {
    try {
      final commaIndex = dataUri.indexOf(',');
      if (commaIndex == -1) return null;
      return base64Decode(dataUri.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  Widget _buildFallback(Color bgColor, Color fgColor) {
    final hasInitials =
        widget.initials != null && widget.initials!.trim().isNotEmpty;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: bgColor,
      child: hasInitials
          ? Text(
              widget.initials!,
              style: TextStyle(
                color: fgColor,
                fontWeight: FontWeight.w700,
                fontSize: widget.radius * 0.62,
              ),
            )
          : Icon(
              Icons.person_rounded,
              size: widget.radius * 1.05,
              color: fgColor,
            ),
    );
  }
}
