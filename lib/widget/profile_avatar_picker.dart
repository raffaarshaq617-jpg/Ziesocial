import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import 'app_avatar.dart';

class ProfileAvatarPicker extends StatelessWidget {
  final Uint8List? previewBytes;
  final String? existingAvatarUrl;
  final String? errorText;
  final VoidCallback? onPickPhoto;

  const ProfileAvatarPicker({
    super.key,
    this.previewBytes,
    this.existingAvatarUrl,
    this.errorText,
    required this.onPickPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppAvatar(
          size: 104,
          imageBytes: previewBytes,
          imageUrl: previewBytes == null ? existingAvatarUrl : null,
          fallbackIcon: Icons.person,
        ),
        const Gap(12),
        OutlinedButton.icon(
          onPressed: onPickPhoto,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text('Pilih Foto dari Galeri'),
        ),
        if (errorText != null) ...[
          const Gap(6),
          Text(
            errorText!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
          ),
        ],
      ],
    );
  }
}
