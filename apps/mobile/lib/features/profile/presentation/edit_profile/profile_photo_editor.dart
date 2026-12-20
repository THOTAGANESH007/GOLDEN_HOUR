import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/profile_provider.dart';

/// Picks a photo from the camera or gallery and returns a cropped file
/// path, or null if the user cancelled.
typedef PhotoPicker = Future<String?> Function(ImageSource source);

/// Round profile photo with camera / gallery / remove options. Uploads
/// immediately; the saved photo URL is read from the profile provider.
class ProfilePhotoEditor extends ConsumerStatefulWidget {
  const ProfilePhotoEditor({super.key, this.pickerOverride});

  /// Replaces the real picker + cropper (used by tests).
  final PhotoPicker? pickerOverride;

  @override
  ConsumerState<ProfilePhotoEditor> createState() => _ProfilePhotoEditorState();
}

class _ProfilePhotoEditorState extends ConsumerState<ProfilePhotoEditor> {
  /// The freshly picked file, shown while (and after) it uploads.
  String? _localPath;
  bool _busy = false;

  Future<String?> _pickAndCrop(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      maxWidth: 512,
      maxHeight: 512,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Photo',
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
        IOSUiSettings(
          title: 'Crop Profile Photo',
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
      ],
    );
    return cropped?.path;
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await (widget.pickerOverride ?? _pickAndCrop)(source);
      if (path == null || path.isEmpty) return;

      setState(() {
        _localPath = path;
        _busy = true;
      });
      final ok =
          await ref.read(profileNotifierProvider.notifier).uploadPhoto(path);
      if (!mounted) return;
      setState(() => _busy = false);

      final err = ref.read(profileNotifierProvider).errorMessage;
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Profile photo updated successfully!'
              : (err ?? 'Failed to upload photo')),
          backgroundColor: ok ? AppColors.success : AppColors.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error selecting image: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    final ok = await ref.read(profileNotifierProvider.notifier).deletePhoto();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _localPath = null;
    });
  }

  void _showOptions(bool hasPhoto) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        Widget option({
          Key? key,
          required IconData icon,
          required String title,
          required String subtitle,
          required VoidCallback onTap,
          bool destructive = false,
        }) {
          return ListTile(
            key: key,
            leading: CircleAvatar(
              backgroundColor:
                  destructive ? AppColors.errorLight : AppColors.primaryLight,
              child: Icon(icon,
                  color: destructive ? AppColors.error : AppColors.primary),
            ),
            title: Text(title),
            subtitle: Text(subtitle),
            onTap: () {
              Navigator.pop(ctx);
              onTap();
            },
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Profile Photo',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                option(
                  icon: Icons.camera_alt_rounded,
                  title: 'Take a photo',
                  subtitle: 'Use device camera',
                  onTap: () => _pickAndUpload(ImageSource.camera),
                ),
                option(
                  key: const Key('pick_photo_gallery'),
                  icon: Icons.photo_library_rounded,
                  title: 'Choose from gallery',
                  subtitle: 'Select existing photo',
                  onTap: () => _pickAndUpload(ImageSource.gallery),
                ),
                if (hasPhoto)
                  option(
                    key: const Key('remove_photo_tile'),
                    icon: Icons.delete_outline_rounded,
                    title: 'Remove photo',
                    subtitle: 'Revert to default initials',
                    destructive: true,
                    onTap: _remove,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoUrl =
        ref.watch(profileNotifierProvider.select((s) => s.profile?.photoUrl));
    final hasRemote = photoUrl != null && photoUrl.isNotEmpty;
    final localPath = _localPath;
    final hasLocal = localPath != null && File(localPath).existsSync();
    const placeholder =
        Icon(Icons.person_rounded, size: 56, color: AppColors.textSecondary);

    final Widget image;
    if (_busy) {
      image = const Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      );
    } else if (hasLocal) {
      image = Image.file(File(localPath), fit: BoxFit.cover);
    } else if (hasRemote) {
      image = Image.network(photoUrl,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
    } else {
      image = placeholder;
    }

    final onEdit = _busy ? null : () => _showOptions(hasRemote || hasLocal);

    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    width: 3,
                  ),
                  color: context.tokens.surfaceSubtle,
                ),
                child: ClipOval(child: image),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: theme.scaffoldBackgroundColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.add_a_photo_outlined, size: 16),
            label: Text(
              hasRemote ? 'Change Profile Photo' : 'Add Profile Photo',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
