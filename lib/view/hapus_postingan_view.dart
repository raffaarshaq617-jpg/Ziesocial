import 'package:flutter/material.dart';

/// Helper dialog untuk konfirmasi hapus postingan
class HapusPostinganDialog extends StatelessWidget {
  const HapusPostinganDialog({super.key});

  /// Menampilkan dialog konfirmasi hapus postingan
  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => const HapusPostinganDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hapus Postingan'),
      content: const Text(
        'Hapus postingan ini? Tindakan ini tidak bisa dibatalkan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}
