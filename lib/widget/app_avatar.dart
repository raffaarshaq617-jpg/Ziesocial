import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Avatar squircle (bukan lingkaran) reusable untuk seluruh aplikasi ZieSocial.
class AppAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final String? imageAsset;
  final String? initials;
  final String? displayName;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData fallbackIcon;
  final VoidCallback? onTap;

  const AppAvatar({
    super.key,
    this.size = 44,
    this.imageUrl,
    this.imageBytes,
    this.imageAsset,
    this.initials,
    this.displayName,
    this.backgroundColor,
    this.foregroundColor,
    this.fallbackIcon = Icons.person_outline_rounded,
    this.onTap,
  });

  double get _cornerRadius => (size * 0.34).clamp(10.0, 24.0);

  String get _resolvedInitials {
    if (initials != null && initials!.trim().isNotEmpty) {
      return initials!.trim().toUpperCase();
    }
    final name = (displayName ?? '').trim();
    if (name.isEmpty) return '';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bgColor = backgroundColor ?? colorScheme.primaryContainer;
    final fgColor = foregroundColor ?? colorScheme.onPrimaryContainer;

    Widget buildFallback() {
      final text = _resolvedInitials;
      if (text.isNotEmpty) {
        return Center(
          child: Text(
            text,
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.bold,
              fontSize: (size * 0.36).clamp(11.0, 26.0),
            ),
          ),
        );
      }
      return Center(
        child: Icon(
          fallbackIcon,
          color: fgColor,
          size: (size * 0.5).clamp(16.0, 40.0),
        ),
      );
    }

    Widget buildContent() {
      if (imageBytes != null) {
        return Image.memory(
          imageBytes!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => buildFallback(),
        );
      }
      if (imageAsset != null && imageAsset!.trim().isNotEmpty) {
        return Image.asset(
          imageAsset!.trim(),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => buildFallback(),
        );
      }
      if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
        return Image.network(
          imageUrl!.trim(),
          headers: imageUrl!.contains('ngrok')
              ? const {'ngrok-skip-browser-warning': 'true'}
              : null,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => buildFallback(),
        );
      }
      return buildFallback();
    }

    final squircle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(_cornerRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: buildContent(),
    );

    if (onTap == null) return squircle;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_cornerRadius),
      child: squircle,
    );
  }
}
