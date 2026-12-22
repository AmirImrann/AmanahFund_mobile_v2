import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'theme.dart';

/// Takes a photo with the camera. There is deliberately no gallery option,
/// so an edited picture cannot be chosen.
class CameraField extends StatefulWidget {
  final File? photo;
  final bool enabled;
  final ValueChanged<File> onChanged;

  const CameraField({
    super.key,
    required this.photo,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<CameraField> createState() => _CameraFieldState();
}

class _CameraFieldState extends State<CameraField> {
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    recoverPhoto();
  }

  /// Android may close the app while the camera is open to free memory.
  /// This brings the photo back instead of losing it.
  Future<void> recoverPhoto() async {
    if (!Platform.isAndroid) return;

    try {
      final image = (await _picker.retrieveLostData()).file;

      if (image != null && mounted) widget.onChanged(File(image.path));
    } catch (_) {
      // There was no photo to recover.
    }
  }

  Future<void> takePhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (image != null && mounted) widget.onChanged(File(image.path));
    } catch (_) {
      if (!mounted) return;

      showMessage(
        context,
        'Could not open the camera. Allow camera access in phone settings.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;

    if (photo == null) {
      return SizedBox(
        width: double.infinity,
        height: 160,
        child: OutlinedButton.icon(
          onPressed: widget.enabled ? takePhoto : null,
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Take photo'),
        ),
      );
    }

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            photo,
            width: double.infinity,
            height: 240,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: widget.enabled ? takePhoto : null,
            child: const Text('Retake photo'),
          ),
        ),
      ],
    );
  }
}
