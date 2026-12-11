import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../viewmodel/create_post_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../widget/app_button.dart';
import '../widget/app_text_field.dart';

class CreatePostView extends StatefulWidget {
  final ImagePicker? imagePicker;

  const CreatePostView({
    super.key,
    this.imagePicker,
  });

  @override
  State<CreatePostView> createState() => _CreatePostViewState();
}

class _CreatePostViewState extends State<CreatePostView> {
  final captionController = TextEditingController();
  late final ImagePicker _picker = widget.imagePicker ?? ImagePicker();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;
  String? _imageError;

  @override
  void dispose() {
    captionController.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    setState(() {
      _imageError = null;
    });

    XFile? image;
    try {
      image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      final message = e.code.contains('denied') || e.code.contains('access')
          ? 'Izin akses galeri ditolak.'
          : 'Gagal membuka galeri: ${e.message ?? e.code}';
      setState(() => _imageError = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      return;
    } catch (_) {
      if (!mounted) return;
      const message = 'Terjadi kesalahan saat memilih gambar.';
      setState(() => _imageError = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(message)));
      return;
    }

    if (image == null) {
      // Pengguna membatalkan pemilihan gambar
      return;
    }

    final bytes = await image.readAsBytes();
    final validationError = CreatePostViewModel.validateImageFile(
      fileName: image.name.isNotEmpty ? image.name : image.path,
      mimeType: image.mimeType,
      bytes: bytes,
    );

    if (validationError != null) {
      if (!mounted) return;
      setState(() => _imageError = validationError);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(validationError)));
      return;
    }

    if (!mounted) return;
    setState(() {
      selectedImage = image;
      selectedImageBytes = bytes;
      _imageError = null;
    });
  }

  Future<void> _createPost() async {
    if (selectedImageBytes == null) {
      const message = 'Silakan pilih gambar terlebih dahulu.';
      setState(() => _imageError = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(message)));
      return;
    }

    final user = context.read<LoginViewModel>().user;
    final profileVm = context.read<ProfileViewModel>();
    final homeVm = context.read<HomeViewModel>();
    final createPostVm = context.read<CreatePostViewModel>();
    final profile = profileVm.currentProfile(user);

    final success = await createPostVm.createPost(
      authorProfile: profile,
      imageBytes: selectedImageBytes!,
      imagePath: selectedImage?.path ?? '',
      filename: selectedImage?.name,
      caption: captionController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      final createdPost = createPostVm.lastCreatedPost;
      if (createdPost != null) {
        profileVm.addCreatedPost(createdPost);
        homeVm.prependPost(createdPost);
      }

      final message = createPostVm.successMessage ?? 'Postingan berhasil dibuat.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

      Navigator.pop(context, true);
    } else {
      final message = createPostVm.errorMessage ?? 'Gagal membuat postingan.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CreatePostViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Postingan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (selectedImageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 340),
                    width: double.infinity,
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.35,
                    ),
                    child: Image.memory(
                      selectedImageBytes!,
                      key: const Key('create_post_preview_image'),
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                )
              else
                Container(
                  height: 240,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 48,
                        color: colorScheme.outline,
                      ),
                      const Gap(8),
                      Text(
                        'Belum ada gambar dipilih',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),

              if (_imageError != null) ...[
                const Gap(8),
                Text(
                  _imageError!,
                  style: TextStyle(
                    color: colorScheme.error,
                    fontSize: 13,
                  ),
                ),
              ],

              const Gap(14),

              OutlinedButton.icon(
                key: const Key('create_post_pick_button'),
                onPressed: vm.isLoading ? null : pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  selectedImageBytes != null
                      ? 'Ganti Gambar dari Galeri'
                      : 'Pilih Gambar dari Galeri',
                ),
              ),

              const Gap(16),

              AppTextField(
                key: const Key('create_post_caption_input'),
                controller: captionController,
                labelText: 'Caption',
                hintText: 'Tulis caption...',
                prefixIcon: const Icon(Icons.edit),
              ),

              const Gap(20),

              AppButton(
                key: const Key('create_post_submit_button'),
                text: 'Posting',
                isLoading: vm.isLoading,
                onPressed: _createPost,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
