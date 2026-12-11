import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/story_video_helper.dart';
import '../model/reel_model.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/reels_viewmodel.dart';
import '../viewmodel/story_viewmodel.dart';

class CreateReelView extends StatefulWidget {
  final ImagePicker? imagePicker;

  const CreateReelView({
    super.key,
    this.imagePicker,
  });

  @override
  State<CreateReelView> createState() => _CreateReelViewState();
}

class _CreateReelViewState extends State<CreateReelView> {
  final TextEditingController _captionController = TextEditingController();
  final TextEditingController _audioController = TextEditingController();

  ReelMediaType _mediaType = ReelMediaType.image;
  String? _selectedAsset = StoryViewModel.storyTemplates.first.asset;
  Uint8List? _selectedImageBytes;
  String? _selectedMediaPath;
  String? _selectedVideoName;
  VideoPlayerController? _videoController;
  String? _mediaError;
  bool _isPicking = false;

  @override
  void dispose() {
    _captionController.dispose();
    _audioController.dispose();
    final controller = _videoController;
    _videoController = null;
    if (controller != null && controller.value.isInitialized) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _disposeVideoController() async {
    final old = _videoController;
    _videoController = null;
    if (old != null && old.value.isInitialized) {
      try {
        await old.dispose();
      } catch (_) {}
    }
  }

  Future<void> _pickPhoto() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final fileName = picked.name.isNotEmpty ? picked.name : picked.path;
      final error = StoryViewModel.validateStoryImage(
        fileName: fileName,
        mimeType: picked.mimeType,
        sizeInBytes: bytes.length,
        bytes: bytes,
      );

      if (!mounted) return;
      if (error != null) {
        _showMediaError(error);
        return;
      }

      await _disposeVideoController();
      if (!mounted) return;

      setState(() {
        _mediaType = ReelMediaType.image;
        _selectedImageBytes = bytes;
        _selectedMediaPath = picked.path;
        _selectedAsset = null;
        _selectedVideoName = null;
        _mediaError = null;
      });
    } on PlatformException catch (e) {
      _handlePickerPlatformError(e);
    } catch (_) {
      _showMediaError('Gagal memilih foto reel.');
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  Future<void> _pickVideo() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;

      int fileSize;
      try {
        fileSize = await picked.length();
      } catch (_) {
        fileSize = (await picked.readAsBytes()).length;
      }

      final fileName = picked.name.isNotEmpty ? picked.name : picked.path;
      final error = StoryViewModel.validateStoryVideo(
        fileName: fileName,
        mimeType: picked.mimeType,
        sizeInBytes: fileSize,
      );

      if (!mounted) return;
      if (error != null) {
        _showMediaError(error);
        return;
      }

      await _disposeVideoController();
      VideoPlayerController? controller;
      try {
        controller = createLocalVideoController(picked.path);
        await controller.initialize();
        await controller.setLooping(true);
        await controller.play();
      } catch (_) {
        if (controller != null && controller.value.isInitialized) {
          try {
            await controller.dispose();
          } catch (_) {}
        }
        controller = null;
      }

      if (!mounted) {
        if (controller != null && controller.value.isInitialized) {
          try {
            await controller.dispose();
          } catch (_) {}
        }
        return;
      }

      setState(() {
        _mediaType = ReelMediaType.video;
        _videoController = controller;
        _selectedMediaPath = picked.path;
        _selectedVideoName = fileName;
        _selectedImageBytes = null;
        _selectedAsset = null;
        _mediaError = null;
      });
    } on PlatformException catch (e) {
      _handlePickerPlatformError(e);
    } catch (_) {
      _showMediaError('Gagal memilih video reel.');
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  void _handlePickerPlatformError(PlatformException e) {
    final code = e.code.toLowerCase();
    final msg = e.message?.toLowerCase() ?? '';
    final isDenied = code.contains('denied') ||
        code.contains('permission') ||
        msg.contains('denied') ||
        msg.contains('permission');
    _showMediaError(
      isDenied
          ? 'Izin akses galeri ditolak. Silakan aktifkan izin di pengaturan.'
          : 'Gagal mengakses galeri. Silakan coba lagi.',
    );
  }

  void _showMediaError(String message) {
    if (!mounted) return;
    setState(() => _mediaError = message);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _selectTemplate(String asset) async {
    await _disposeVideoController();
    if (!mounted) return;
    setState(() {
      _mediaType = ReelMediaType.image;
      _selectedAsset = asset;
      _selectedImageBytes = null;
      _selectedMediaPath = null;
      _selectedVideoName = null;
      _mediaError = null;
    });
  }

  void _submitReel() {
    final loggedInUser = context.read<LoginViewModel>().user;
    final profile =
        context.read<ProfileViewModel>().currentProfile(loggedInUser);

    context.read<ReelsViewModel>().addReel(
          authorName: profile.name,
          username: profile.username,
          mediaType: _mediaType,
          imageAsset: _selectedAsset,
          imageBytes: _selectedImageBytes,
          mediaPath: _selectedMediaPath,
          caption: _captionController.text,
          audioName: _audioController.text,
        );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reel berhasil diposting.')),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Reel'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isPicking ? null : _pickVideo,
                      icon: const Icon(Icons.videocam_outlined),
                      label: const Text('Pilih Video'),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isPicking ? null : _pickPhoto,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pilih Foto'),
                    ),
                  ),
                ],
              ),
              if (_mediaError != null) ...[
                const Gap(8),
                Text(
                  _mediaError!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                      ),
                ),
              ],
              const Gap(14),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 280,
                  width: double.infinity,
                  color: Colors.black,
                  child: _buildPreviewContent(colorScheme),
                ),
              ),
              const Gap(14),
              const Text(
                'Atau pilih latar template:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const Gap(8),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: StoryViewModel.storyTemplates.length,
                  separatorBuilder: (_, _) => const Gap(8),
                  itemBuilder: (context, index) {
                    final tpl = StoryViewModel.storyTemplates[index];
                    final isSelected = _selectedAsset == tpl.asset &&
                        _mediaType == ReelMediaType.image &&
                        _selectedImageBytes == null;
                    return GestureDetector(
                      onTap: () => _selectTemplate(tpl.asset),
                      child: Container(
                        width: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.primary
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(tpl.asset, fit: BoxFit.cover),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Gap(16),
              TextField(
                controller: _captionController,
                maxLength: 150,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Caption Reel',
                  hintText: 'Tulis deskripsi singkat reel Anda...',
                  border: OutlineInputBorder(),
                ),
              ),
              const Gap(12),
              TextField(
                controller: _audioController,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nama Audio (opsional)',
                  hintText: 'contoh: Suara Asli - Kamu',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.music_note_outlined),
                ),
              ),
              const Gap(16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isPicking ? null : _submitReel,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Bagikan Reel'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewContent(ColorScheme colorScheme) {
    if (_mediaType == ReelMediaType.image && _selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (_mediaType == ReelMediaType.video) {
      final controller = _videoController;
      if (controller != null && controller.value.isInitialized) {
        return GestureDetector(
          onTap: () {
            setState(() {
              if (controller.value.isPlaying) {
                controller.pause();
              } else {
                controller.play();
              }
            });
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.size.width,
                    height: controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
              if (!controller.value.isPlaying)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
            ],
          ),
        );
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam, color: Colors.white70, size: 48),
              const Gap(8),
              const Text(
                'Video siap diposting ke Reels',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_selectedVideoName != null &&
                  _selectedVideoName!.isNotEmpty) ...[
                const Gap(4),
                Text(
                  _selectedVideoName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (_selectedAsset != null) {
      return Image.asset(
        _selectedAsset!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    return Center(
      child: Icon(
        Icons.video_library_outlined,
        size: 48,
        color: colorScheme.outline,
      ),
    );
  }
}
