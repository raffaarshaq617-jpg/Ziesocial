import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodel/reels_viewmodel.dart';
import '../widget/reel_item_view.dart';
import 'create_reel_view.dart';

class ReelsView extends StatefulWidget {
  const ReelsView({super.key});

  @override
  State<ReelsView> createState() => _ReelsViewState();
}

class _ReelsViewState extends State<ReelsView> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openCreateReel() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateReelView()),
    );
    if (created == true && mounted && _pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reelsVm = context.watch<ReelsViewModel>();
    final reels = reelsVm.reels;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: reels.length,
              itemBuilder: (context, index) {
                final reel = reels[index];
                return ReelItemView(
                  key: ValueKey(reel.id),
                  reel: reel,
                  onToggleLike: () => reelsVm.toggleLike(reel.id),
                );
              },
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 12,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    tooltip: 'Kembali',
                  ),
                  const Expanded(
                    child: Text(
                      'Reels',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('create_reel_button'),
                    onPressed: _openCreateReel,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.black45,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Buat Reel'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
