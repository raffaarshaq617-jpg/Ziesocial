import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../model/post_model.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../widget/app_button.dart';
import '../widget/app_text_field.dart';
import 'hapus_postingan_view.dart';

class EditPostView extends StatefulWidget {
  final PostModel post;

  const EditPostView({
    super.key,
    required this.post,
  });

  @override
  State<EditPostView> createState() => _EditPostViewState();
}

class _EditPostViewState extends State<EditPostView> {
  late final TextEditingController captionController;
  final ImagePicker picker = ImagePicker();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;

  @override
  void initState() {
    super.initState();
    captionController = TextEditingController(text: widget.post.caption);
  }

  @override
  void dispose() {
    captionController.dispose();
    super.dispose();
  }

  Future<void> pickNewImage() async {
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image == null) return;

    final fileSize = await image.length();
    if (fileSize > 5 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ukuran gambar maksimal 5MB.')),
      );
      return;
    }

    final fileName = image.name.isNotEmpty ? image.name : image.path;
    final extension = fileName.split('.').last.toLowerCase();

    if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hanya format JPG/JPEG/PNG yang diperbolehkan.')),
      );
      return;
    }

    final bytes = await image.readAsBytes();
    setState(() {
      selectedImage = image;
      selectedImageBytes = bytes;
    });
  }

  void resetImage() {
    setState(() {
      selectedImage = null;
      selectedImageBytes = null;
    });
  }

  Future<void> _saveChanges() async {
    final user = context.read<LoginViewModel>().user;
    final profileVm = context.read<ProfileViewModel>();
    final isLocalPost = widget.post.id <= 0;

    if (user == null && !isLocalPost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi login telah berakhir. Silakan login kembali.')),
      );
      return;
    }

    final homeVm = context.read<HomeViewModel>();
    final newCaption = captionController.text.trim();

    if (newCaption.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caption tidak boleh kosong.')),
      );
      return;
    }

    if (newCaption.length > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caption maksimal 300 karakter.')),
      );
      return;
    }

    // Cegah submit ganda saat masih loading
    if (homeVm.isLoading) return;

    final effectiveUserId = user?.id ?? 0;
    final success = await homeVm.updatePost(
      postId: widget.post.id,
      userId: effectiveUserId,
      caption: newCaption,
      imagePath: selectedImage?.path,
      imageBytes: selectedImageBytes,
      filename: selectedImage?.name,
    );

    if (!mounted) return;

    if (success) {
      final updatedInFeed = homeVm.posts.where((p) => p.id == widget.post.id);
      final updatedPost = updatedInFeed.isNotEmpty
          ? updatedInFeed.first
          : widget.post.copyWith(
              caption: newCaption,
              isEdited: true,
              updatedDate: DateTime.now().toIso8601String(),
              localImageBytes: selectedImageBytes ?? widget.post.localImageBytes,
            );
      profileVm.updateCreatedPost(updatedPost);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Postingan berhasil diperbarui.')),
      );
      Navigator.pop(context, true);
    } else {
      final error = homeVm.errorMessage ?? 'Gagal memperbarui postingan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _deletePost() async {
    final user = context.read<LoginViewModel>().user;
    final profileVm = context.read<ProfileViewModel>();
    final isLocalPost = widget.post.id <= 0;
    if (user == null && !isLocalPost) return;

    final confirm = await HapusPostinganDialog.show(context);
    if (confirm != true || !mounted) return;

    final homeVm = context.read<HomeViewModel>();
    final success = await homeVm.deletePost(
      postId: widget.post.id,
      userId: user?.id ?? 0,
    );

    if (!mounted) return;

    if (success) {
      profileVm.removeCreatedPost(widget.post.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Postingan berhasil dihapus')),
      );
      Navigator.pop(context, true);
    } else {
      final error = homeVm.errorMessage ?? 'Gagal menghapus postingan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeVm = context.watch<HomeViewModel>();
    final hasNewImage = selectedImageBytes != null;
    final hasLocalImage = widget.post.localImageBytes != null;
    final hasExistingImage = widget.post.imageUrl.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Postingan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Hapus Postingan',
            onPressed: homeVm.isLoading ? null : _deletePost,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Preview Gambar
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: 340,
                  minHeight:
                      (hasNewImage || hasLocalImage || hasExistingImage)
                          ? 0
                          : 160,
                ),
                width: double.infinity,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: hasNewImage
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.memory(
                            selectedImageBytes!,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Gambar Baru',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : hasLocalImage
                        ? Image.memory(
                            widget.post.localImageBytes!,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          )
                        : hasExistingImage
                            ? Image.network(
                                widget.post.imageUrl,
                                headers: widget.post.imageUrl.contains('ngrok')
                                    ? const {
                                        'ngrok-skip-browser-warning': 'true',
                                      }
                                    : null,
                                width: double.infinity,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox(
                                  height: 180,
                                  child: Center(
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 48,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              )
                            : const Center(
                                child: Text(
                                  'Tidak ada gambar pada postingan ini',
                                ),
                              ),
              ),
            ),

            const Gap(12),

            // Tombol Ganti / Batal Ganti Gambar
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: homeVm.isLoading ? null : pickNewImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(hasNewImage ? 'Pilih Gambar Lain' : 'Ganti Gambar'),
                  ),
                ),
                if (hasNewImage) ...[
                  const Gap(8),
                  IconButton.outlined(
                    onPressed: homeVm.isLoading ? null : resetImage,
                    icon: const Icon(Icons.undo, color: Colors.red),
                    tooltip: 'Batal Ganti Gambar',
                  ),
                ],
              ],
            ),

            const Gap(20),

            // Field Edit Caption (maks 300 karakter)
            AppTextField(
              key: const Key('edit_post_caption_input'),
              controller: captionController,
              labelText: 'Caption',
              hintText: 'Tulis caption (maks. 300 karakter)...',
              prefixIcon: const Icon(Icons.edit_note),
              maxLength: 300,
              maxLines: 3,
            ),

            const Gap(24),

            // Tombol Simpan Perubahan
            AppButton(
              text: 'Simpan Perubahan',
              isLoading: homeVm.isLoading,
              onPressed: _saveChanges,
            ),
          ],
        ),
      ),
    );
  }
}
