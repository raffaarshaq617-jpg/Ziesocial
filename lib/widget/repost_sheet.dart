import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/post_model.dart';
import '../viewmodel/repost_viewmodel.dart';

/// Bottom sheet untuk memilih aksi Repost atau Kutip dengan komentar.
class RepostSheet extends StatefulWidget {
  final PostModel post;
  final VoidCallback onDirectRepost;
  final void Function(String comment) onQuoteRepost;

  const RepostSheet({
    super.key,
    required this.post,
    required this.onDirectRepost,
    required this.onQuoteRepost,
  });

  @override
  State<RepostSheet> createState() => _RepostSheetState();
}

class _RepostSheetState extends State<RepostSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  bool _isQuoteMode = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitQuote() {
    if (_formKey.currentState?.validate() != true) return;
    final text = _commentController.text.trim();
    Navigator.of(context).pop();
    widget.onQuoteRepost(text);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final target = widget.post.quotedPost ?? widget.post;
    final authorName = target.author?.name ?? 'Pengguna';
    final username = target.author?.username ?? 'pengguna';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(12),
              if (!_isQuoteMode) ...[
                Text(
                  'Bagikan Ulang Postingan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Gap(8),
                ListTile(
                  key: const Key('repost_option_direct'),
                  leading: const Icon(Icons.repeat),
                  title: const Text(
                    'Repost',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Tampilkan postingan ini di profil kamu'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onDirectRepost();
                  },
                ),
                ListTile(
                  key: const Key('repost_option_quote'),
                  leading: const Icon(Icons.edit_note),
                  title: const Text(
                    'Kutip dengan komentar',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Tambahkan komentar hingga 150 karakter',
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    setState(() {
                      _isQuoteMode = true;
                    });
                  },
                ),
              ] else ...[
                Text(
                  'Kutip dengan komentar',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Gap(12),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    key: const Key('quote_repost_input'),
                    controller: _commentController,
                    maxLength: RepostViewModel.maxQuoteLength,
                    maxLines: 3,
                    minLines: 2,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Tulis komentar kutipan (maks. 150 karakter)...',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Komentar tidak boleh kosong';
                      }
                      if (trimmed.length > RepostViewModel.maxQuoteLength) {
                        return 'Komentar maksimal ${RepostViewModel.maxQuoteLength} karakter';
                      }
                      return null;
                    },
                  ),
                ),
                const Gap(8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$authorName (@$username)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (target.caption.isNotEmpty) ...[
                        const Gap(4),
                        Text(
                          target.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const Gap(14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      key: const Key('quote_cancel_button'),
                      onPressed: () {
                        setState(() {
                          _isQuoteMode = false;
                        });
                      },
                      child: const Text('Batal'),
                    ),
                    const Gap(8),
                    FilledButton(
                      key: const Key('quote_submit_button'),
                      onPressed: _submitQuote,
                      child: const Text('Posting'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
