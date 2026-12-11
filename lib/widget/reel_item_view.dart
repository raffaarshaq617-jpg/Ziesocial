import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:video_player/video_player.dart';

import '../core/story_video_helper.dart';
import '../model/reel_model.dart';
import 'app_avatar.dart';
import 'reel_comments_sheet.dart';

class ReelItemView extends StatefulWidget {
  final ReelModel reel;
  final VoidCallback onToggleLike;

  const ReelItemView({
    super.key,
    required this.reel,
    required this.onToggleLike,
  });

  @override
  State<ReelItemView> createState() => _ReelItemViewState();
}

class _ReelItemViewState extends State<ReelItemView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _simController;
  Timer? _hideIconTimer;
  bool _isPlaying = true;
  bool _showTransientPauseIcon = false;
  VideoPlayerController? _videoController;
  bool _videoFallbackMode = false;

  @override
  void initState() {
    super.initState();
    _simController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _initVideoIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ReelItemView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reel.id != widget.reel.id ||
        oldWidget.reel.mediaType != widget.reel.mediaType ||
        oldWidget.reel.mediaPath != widget.reel.mediaPath) {
      final old = _videoController;
      _videoController = null;
      if (old != null && old.value.isInitialized) {
        old.dispose();
      }
      _initVideoIfNeeded();
    }
  }

  @override
  void dispose() {
    _hideIconTimer?.cancel();
    final controller = _videoController;
    _videoController = null;
    if (controller != null && controller.value.isInitialized) {
      controller.dispose();
    }
    _simController.dispose();
    super.dispose();
  }

  Future<void> _initVideoIfNeeded() async {
    final reel = widget.reel;
    if (reel.mediaType != ReelMediaType.video ||
        reel.mediaPath == null ||
        reel.mediaPath!.isEmpty) {
      return;
    }

    VideoPlayerController? controller;
    try {
      controller = createLocalVideoController(reel.mediaPath!);
      await controller.initialize();
      if (!mounted) {
        if (controller.value.isInitialized) {
          try {
            await controller.dispose();
          } catch (_) {}
        }
        return;
      }

      await controller.setLooping(true);
      if (_isPlaying) {
        await controller.play();
      }
      setState(() {
        _videoController = controller;
        _videoFallbackMode = false;
      });
    } catch (_) {
      if (controller != null && controller.value.isInitialized) {
        try {
          await controller.dispose();
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _videoController = null;
          _videoFallbackMode = true;
        });
      }
    }
  }

  void _togglePlayPause() {
    _hideIconTimer?.cancel();
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _simController.repeat();
        _videoController?.play();
        _showTransientPauseIcon = true;
        _hideIconTimer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) {
            setState(() {
              _showTransientPauseIcon = false;
            });
          }
        });
      } else {
        _simController.stop();
        _videoController?.pause();
        _showTransientPauseIcon = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final accentColor = Color(reel.avatarColorValue);
    final showCenterIcon = !_isPlaying || _showTransientPauseIcon;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Latar media (video lokal, foto memori, atau asset lokal) + ketuk layar putar/jeda
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _togglePlayPause,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildBackgroundMedia(reel),
              // Gradasi gelap atas & bawah agar teks dan ikon kontras
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                    stops: const [0.0, 0.25, 0.6, 1.0],
                  ),
                ),
              ),
              if (showCenterIcon)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                      const Gap(8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _isPlaying ? 'Memutar' : 'Dijeda',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Info username, caption, dan nama audio di sisi kiri bawah
        Positioned(
          left: 16,
          right: 84,
          bottom: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  AppAvatar(
                    size: 34,
                    initials: reel.avatarInitials,
                    displayName: reel.username,
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                  ),
                  const Gap(10),
                  Expanded(
                    child: Text(
                      '@${reel.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const Gap(10),
              Text(
                reel.caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const Gap(10),
              Row(
                children: [
                  const Icon(
                    Icons.music_note_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const Gap(6),
                  Expanded(
                    child: Text(
                      reel.audioName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Tombol Like, Komentar, dan Bagikan di sisi kanan
        Positioned(
          right: 12,
          bottom: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ReelActionButton(
                buttonKey: Key('reel_like_${reel.id}'),
                icon: reel.isLiked ? Icons.favorite : Icons.favorite_border,
                iconColor: reel.isLiked ? Colors.redAccent : Colors.white,
                label: '${reel.likeCount}',
                onTap: widget.onToggleLike,
              ),
              const Gap(16),
              _ReelActionButton(
                buttonKey: Key('reel_comment_${reel.id}'),
                icon: Icons.chat_bubble_outline,
                iconColor: Colors.white,
                label: '${reel.commentCount}',
                onTap: () => ReelCommentsSheet.show(context, reelId: reel.id),
              ),
              const Gap(16),
              _ReelActionButton(
                buttonKey: Key('reel_share_${reel.id}'),
                icon: Icons.share_outlined,
                iconColor: Colors.white,
                label: 'Bagikan',
                onTap: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Tautan reel @${reel.username} disalin.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        // Progress bar simulasi pemutaran di bagian bawah
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedBuilder(
            animation: _simController,
            builder: (_, _) => LinearProgressIndicator(
              value: _simController.value,
              minHeight: 2.5,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackgroundMedia(ReelModel reel) {
    if (reel.mediaType == ReelMediaType.video) {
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
        return Container(
          color: const Color(0xFF1A1A24),
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_rounded, color: Colors.white38, size: 64),
              Gap(8),
              Text(
                'Video Reel',
                style: TextStyle(color: Colors.white60, fontSize: 15),
              ),
            ],
          ),
        );
      }
    }

    if (reel.imageBytes != null) {
      return Image.memory(
        reel.imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (reel.imageAsset != null && reel.imageAsset!.isNotEmpty) {
      return Image.asset(
        reel.imageAsset!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    return Container(
      color: const Color(0xFF1A1A24),
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: Colors.white38, size: 56),
    );
  }
}

class _ReelActionButton extends StatelessWidget {
  final Key? buttonKey;
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _ReelActionButton({
    this.buttonKey,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 30,
              color: iconColor,
            ),
            const Gap(4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
