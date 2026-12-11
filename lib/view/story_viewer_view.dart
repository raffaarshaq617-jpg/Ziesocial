import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/story_video_helper.dart';
import '../model/story_model.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/story_viewmodel.dart';
import '../widget/app_avatar.dart';

class StoryViewerView extends StatefulWidget {
  final String initialUserId;
  final Duration storyDuration;

  const StoryViewerView({
    super.key,
    required this.initialUserId,
    this.storyDuration = const Duration(seconds: 5),
  });

  @override
  State<StoryViewerView> createState() => _StoryViewerViewState();
}

class _StoryViewerViewState extends State<StoryViewerView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  late List<UserStoryGroup> _groups;
  int _groupIndex = 0;
  int _storyIndex = 0;
  bool _isPaused = false;
  double _dragOffsetY = 0;
  bool _isClosing = false;

  VideoPlayerController? _videoController;
  bool _isVideoLoading = false;
  bool _videoFallbackMode = false;

  @override
  void initState() {
    super.initState();
    final vm = context.read<StoryViewModel>();
    BlockViewModel? blockVm;
    try {
      blockVm = context.read<BlockViewModel>();
    } on ProviderNotFoundException {
      blockVm = null;
    }
    _groups = vm.playableGroups
        .where(
          (g) => g.isOwn || !(blockVm?.isBlocked(username: g.username) ?? false),
        )
        .toList();
    final foundIndex =
        _groups.indexWhere((g) => g.userId == widget.initialUserId);
    _groupIndex = foundIndex >= 0 ? foundIndex : 0;
    _storyIndex =
        _groups.isNotEmpty ? _groups[_groupIndex].firstUnviewedIndex : 0;

    _progressController = AnimationController(
      vsync: this,
      duration: widget.storyDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && !_isClosing) {
          _goNext();
        }
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _markCurrentViewed();
      _prepareCurrentStoryMedia();
    });
  }

  @override
  void dispose() {
    final controller = _videoController;
    _videoController = null;
    if (controller != null && controller.value.isInitialized) {
      controller.dispose();
    }
    _progressController.dispose();
    super.dispose();
  }

  UserStoryGroup? get _currentGroup =>
      _groups.isNotEmpty && _groupIndex < _groups.length
          ? _groups[_groupIndex]
          : null;

  StoryItem? get _currentStory {
    final group = _currentGroup;
    if (group == null || group.stories.isEmpty) return null;
    final safeIdx = _storyIndex.clamp(0, group.stories.length - 1);
    return group.stories[safeIdx];
  }

  void _markCurrentViewed() {
    final group = _currentGroup;
    final story = _currentStory;
    if (group == null || story == null) return;
    context.read<StoryViewModel>().markStoryViewed(group.userId, story.id);
  }

  Future<void> _disposeVideoController() async {
    final old = _videoController;
    _videoController = null;
    if (old != null) {
      await old.dispose();
    }
  }

  Future<void> _prepareCurrentStoryMedia() async {
    final story = _currentStory;
    if (story == null || _isClosing) return;

    _progressController.stop();
    await _disposeVideoController();
    if (!mounted || _isClosing) return;

    if (story.mediaType == StoryMediaType.video &&
        story.mediaPath != null &&
        story.mediaPath!.isNotEmpty) {
      setState(() {
        _isVideoLoading = true;
        _videoFallbackMode = false;
      });

      VideoPlayerController? controller;
      try {
        controller = createLocalVideoController(story.mediaPath!);
        await controller.initialize();
        if (!mounted || _isClosing || _currentStory?.id != story.id) {
          if (controller.value.isInitialized) {
            try {
              await controller.dispose();
            } catch (_) {}
          }
          return;
        }

        final rawDuration = controller.value.duration;
        final effectiveDuration = rawDuration.inMilliseconds >= 1000
            ? (rawDuration.inSeconds > 30
                ? const Duration(seconds: 30)
                : rawDuration)
            : widget.storyDuration;

        _progressController.duration = effectiveDuration;
        await controller.setLooping(false);

        setState(() {
          _videoController = controller;
          _isVideoLoading = false;
          _videoFallbackMode = false;
        });

        if (!_isPaused) {
          await controller.play();
          _progressController.forward(from: 0);
        }
      } catch (_) {
        if (controller != null && controller.value.isInitialized) {
          try {
            await controller.dispose();
          } catch (_) {}
        }
        if (!mounted || _isClosing || _currentStory?.id != story.id) return;
        _progressController.duration = widget.storyDuration;
        setState(() {
          _videoController = null;
          _isVideoLoading = false;
          _videoFallbackMode = true;
        });
        if (!_isPaused) {
          _progressController.forward(from: 0);
        }
      }
      return;
    }

    _progressController.duration = widget.storyDuration;
    setState(() {
      _isVideoLoading = false;
      _videoFallbackMode = false;
    });
    if (!_isPaused) {
      _progressController.forward(from: 0);
    }
  }

  void _closeViewer() {
    if (_isClosing) return;
    _isClosing = true;
    _progressController.stop();
    _videoController?.pause();
    Navigator.pop(context);
  }

  void _goNext() {
    final group = _currentGroup;
    if (group == null) {
      _closeViewer();
      return;
    }

    if (_storyIndex + 1 < group.stories.length) {
      setState(() {
        _storyIndex++;
      });
      _markCurrentViewed();
      _prepareCurrentStoryMedia();
      return;
    }

    // Semua story akun saat ini selesai -> lanjut ke akun berikutnya
    if (_groupIndex + 1 < _groups.length) {
      setState(() {
        _groupIndex++;
        _storyIndex = _groups[_groupIndex].firstUnviewedIndex;
      });
      _markCurrentViewed();
      _prepareCurrentStoryMedia();
      return;
    }

    _closeViewer();
  }

  void _goPrevious() {
    if (_storyIndex > 0) {
      setState(() {
        _storyIndex--;
      });
      _markCurrentViewed();
      _prepareCurrentStoryMedia();
      return;
    }

    if (_groupIndex > 0) {
      setState(() {
        _groupIndex--;
        final prevStories = _groups[_groupIndex].stories;
        _storyIndex = prevStories.isNotEmpty ? prevStories.length - 1 : 0;
      });
      _markCurrentViewed();
      _prepareCurrentStoryMedia();
      return;
    }

    _prepareCurrentStoryMedia();
  }

  void _pauseStory() {
    if (_isPaused) return;
    _progressController.stop();
    _videoController?.pause();
    setState(() {
      _isPaused = true;
    });
  }

  void _resumeStory() {
    if (!_isPaused || _isClosing) return;
    setState(() {
      _isPaused = false;
    });
    _videoController?.play();
    if (!_isVideoLoading) {
      _progressController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _currentGroup;
    final story = _currentStory;

    if (group == null || story == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'Story tidak tersedia.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final accentColor = Color(group.avatarColorValue);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Transform.translate(
          offset: Offset(0, _dragOffsetY),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              if (details.localPosition.dx < screenWidth * 0.5) {
                _goPrevious();
              } else {
                _goNext();
              }
            },
            onLongPressStart: (_) => _pauseStory(),
            onLongPressEnd: (_) => _resumeStory(),
            onVerticalDragUpdate: (details) {
              if (details.delta.dy > 0 || _dragOffsetY > 0) {
                if (!_isPaused) {
                  _progressController.stop();
                  _videoController?.pause();
                }
                setState(() {
                  _dragOffsetY =
                      (_dragOffsetY + details.delta.dy).clamp(0.0, 260.0);
                });
              }
            },
            onVerticalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (_dragOffsetY > 90 || velocity > 350) {
                _closeViewer();
              } else {
                setState(() {
                  _dragOffsetY = 0;
                });
                if (!_isPaused) {
                  _videoController?.play();
                  if (!_isVideoLoading) {
                    _progressController.forward();
                  }
                }
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Konten media story (foto dari galeri / asset lokal, atau video)
                _buildStoryMedia(story),

                // Gradasi gelap atas & bawah agar teks & progress bar terbaca jelas
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.65),
                      ],
                      stops: const [0.0, 0.25, 0.7, 1.0],
                    ),
                  ),
                ),

                // Progress bar + Header akun + Caption
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Progress bar tersegmentasi di bagian atas
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                      child: Row(
                        children: List.generate(group.stories.length, (idx) {
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: idx < _storyIndex
                                    ? const LinearProgressIndicator(
                                        value: 1.0,
                                        minHeight: 3,
                                        backgroundColor: Colors.white30,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      )
                                    : idx == _storyIndex
                                        ? AnimatedBuilder(
                                            animation: _progressController,
                                            builder: (_, _) =>
                                                LinearProgressIndicator(
                                              value: _progressController.value,
                                              minHeight: 3,
                                              backgroundColor: Colors.white30,
                                              valueColor:
                                                  const AlwaysStoppedAnimation<
                                                      Color>(
                                                Colors.white,
                                              ),
                                            ),
                                          )
                                        : const LinearProgressIndicator(
                                            value: 0.0,
                                            minHeight: 3,
                                            backgroundColor: Colors.white30,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // Header pembuat story
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          AppAvatar(
                            size: 36,
                            initials: group.avatarInitials,
                            displayName: group.name,
                            backgroundColor: accentColor,
                            foregroundColor: Colors.white,
                          ),
                          const Gap(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  group.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  story.timeLabel,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isPaused)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Dijeda',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          IconButton(
                            onPressed: _closeViewer,
                            icon: const Icon(Icons.close, color: Colors.white),
                            tooltip: 'Tutup',
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Caption di bagian bawah
                    if (story.caption.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                        child: Text(
                          story.caption,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoryMedia(StoryItem story) {
    if (story.mediaType == StoryMediaType.video) {
      if (_isVideoLoading) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      }
      final controller = _videoController;
      if (controller != null && controller.value.isInitialized) {
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),
        );
      }
      if (_videoFallbackMode || controller == null) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_circle_outline, color: Colors.white70, size: 64),
              Gap(10),
              Text(
                'Video Story',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }
    }

    if (story.imageBytes != null) {
      return Image.memory(
        story.imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (story.imageAsset != null && story.imageAsset!.isNotEmpty) {
      return Image.asset(
        story.imageAsset!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    return const Center(
      child: Icon(Icons.photo_outlined, color: Colors.white54, size: 56),
    );
  }
}
