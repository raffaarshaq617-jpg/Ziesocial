import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/story_video_helper.dart';
import '../model/story_model.dart';
import '../viewmodel/story_viewmodel.dart';

class CreateStoryView extends StatefulWidget {
  final ImagePicker? imagePicker;

  const CreateStoryView({
    super.key,
    this.imagePicker,
  });

  @override
  State<CreateStoryView> createState() => _CreateStoryViewState();
}

class _CreateStoryViewState extends State<CreateStoryView> {
  final TextEditingController _captionController = TextEditingController();

  StoryMediaType _mediaType = StoryMediaType.image;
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
        setState(() => _mediaError = error);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
        return;
      }

      await _disposeVideoController();
      if (!mounted) return;

      setState(() {
        _mediaType = StoryMediaType.image;
        _selectedImageBytes = bytes;
        _selectedMediaPath = picked.path;
        _selectedAsset = null;
        _selectedVideoName = null;
        _mediaError = null;
      });
    } on PlatformException catch (e) {
      _handlePickerPlatformError(e);
    } catch (_) {
      _showMediaError('Gagal memilih foto story.');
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
        setState(() => _mediaError = error);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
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
        // Jangan memanggil dispose() jika initialize() gagal sebelum selesai
        // karena _creatingCompleter di VideoPlayerController belum complete.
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
        _mediaType = StoryMediaType.video;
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
      _showMediaError('Gagal memilih video story.');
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
      _mediaType = StoryMediaType.image;
      _selectedAsset = asset;
      _selectedImageBytes = null;
      _selectedMediaPath = null;
      _selectedVideoName = null;
      _mediaError = null;
    });
  }

  void _submitStory() {
    context.read<StoryViewModel>().addOwnStory(
          mediaType: _mediaType,
          imageAsset: _selectedAsset,
          imageBytes: _selectedImageBytes,
          mediaPath: _selectedMediaPath,
          caption: _captionController.text,
        );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Story berhasil dibagikan.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Story'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tombol pilih foto atau video dari galeri
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isPicking ? null : _pickPhoto,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pilih Foto'),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isPicking ? null : _pickVideo,
                      icon: const Icon(Icons.videocam_outlined),
                      label: const Text('Pilih Video'),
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

              // Area Preview Foto / Video / Template
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 300,
                  width: double.infinity,
                  color: Colors.black,
                  child: _buildPreviewContent(colorScheme),
                ),
              ),

              const Gap(14),

              // Pilihan latar template lokal
              const Text(
                'Atau pilih latar template:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const Gap(8),
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: StoryViewModel.storyTemplates.length,
                  separatorBuilder: (_, _) => const Gap(8),
                  itemBuilder: (context, index) {
                    final tpl = StoryViewModel.storyTemplates[index];
                    final isSelected = _selectedAsset == tpl.asset &&
                        _mediaType == StoryMediaType.image &&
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
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Teks story (opsional)',
                  hintText: 'Bagikan momen Anda...',
                  border: OutlineInputBorder(),
                ),
              ),

              const Gap(16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isPicking ? null : _submitStory,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Bagikan Story'),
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
    if (_mediaType == StoryMediaType.image && _selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (_mediaType == StoryMediaType.video) {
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
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.videocam, color: Colors.white, size: 14),
                      Gap(4),
                      Text(
                        'Video',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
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
                'Video siap diposting ke Story',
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
        Icons.photo_outlined,
        size: 48,
        color: colorScheme.outline,
      ),
    );
  }
}
