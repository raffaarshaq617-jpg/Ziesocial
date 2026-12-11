import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/explore_model.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/view/explore_detail_view.dart';
import 'package:ziesocial/view/explore_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/search_view.dart';
import 'package:ziesocial/view/user_profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/explore_viewmodel.dart';
import 'package:ziesocial/viewmodel/follow_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/notification_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/widget/post_card.dart';

Widget _buildExploreTestApp({
  Widget? home,
  ExploreViewModel? exploreVm,
}) {
  final apiClient = ApiClient();
  final vm = exploreVm ?? ExploreViewModel();

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider(create: (_) => LoginViewModel(apiClient)),
      ChangeNotifierProvider(create: (_) => HomeViewModel(apiClient)),
      ChangeNotifierProvider(create: (_) => FollowViewModel(apiClient)),
      ChangeNotifierProvider(
        create: (_) => ProfileViewModel(apiClient: apiClient),
      ),
      ChangeNotifierProvider(create: (_) => ChatViewModel()),
      ChangeNotifierProvider(create: (_) => NotificationViewModel()),
      ChangeNotifierProvider(create: (_) => SearchViewModel()),
      ChangeNotifierProvider(create: (_) => StoryViewModel()),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
      ChangeNotifierProvider<ExploreViewModel>.value(value: vm),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: home ?? const ExploreView(),
    ),
  );
}

void main() {
  group('ExploreViewModel', () {
    test('filter kategori, acak urutan pull-to-refresh, dan toggleLike', () async {
      final vm = ExploreViewModel();

      expect(vm.selectedCategory, ExploreCategory.untukKamu);
      expect(vm.filteredPosts.length, 12);

      final initialOrder = vm.filteredPosts.map((e) => e.id).toList();

      // Filter Kuliner
      vm.selectCategory(ExploreCategory.kuliner);
      expect(vm.filteredPosts, isNotEmpty);
      expect(
        vm.filteredPosts.every((p) => p.category == ExploreCategory.kuliner),
        isTrue,
      );

      // Kembali ke Untuk Kamu dan shuffle
      vm.selectCategory(ExploreCategory.untukKamu);
      await vm.shufflePosts();
      final shuffledOrder = vm.filteredPosts.map((e) => e.id).toList();
      expect(shuffledOrder, isNot(equals(initialOrder)));

      // Toggle like pada item pertama
      final target = vm.filteredPosts.first;
      final beforeCount = target.likeCount;
      vm.toggleLike(target.id);
      expect(vm.findById(target.id)!.isLiked, isTrue);
      expect(vm.findById(target.id)!.likeCount, beforeCount + 1);
    });
  });

  group('Explore UI & Lihat Profil Orang Lain', () {
    testWidgets(
        'menampilkan chip kategori, masonry grid kombinasi ukuran, filter, detail, dan buka profil orang lain',
        (tester) async {
      final vm = ExploreViewModel();
      await tester.pumpWidget(_buildExploreTestApp(exploreVm: vm));
      await tester.pump();

      // 5 chip kategori tampil
      for (final category in ExploreCategory.values) {
        expect(find.text(category.label), findsOneWidget);
      }

      // Grid masonry memiliki lebih dari 1 variasi AspectRatio kotak
      final aspectRatios = tester
          .widgetList<AspectRatio>(find.byType(AspectRatio))
          .map((w) => w.aspectRatio)
          .toSet();
      expect(aspectRatios.length, greaterThan(1));

      // Filter chip Travel
      await tester.tap(find.byKey(const Key('explore_chip_travel')));
      await tester.pumpAndSettle();
      expect(vm.selectedCategory, ExploreCategory.travel);
      expect(find.byKey(const Key('explore_tile_exp_2')), findsOneWidget);
      expect(find.byKey(const Key('explore_tile_exp_1')), findsNothing);

      // Ketuk postingan exp_2 -> buka ExploreDetailView
      await tester.tap(find.byKey(const Key('explore_tile_exp_2')));
      await tester.pumpAndSettle();
      expect(find.byType(ExploreDetailView), findsOneWidget);
      expect(find.text('@sinta.jelajah'), findsOneWidget);
      expect(find.text('615 suka'), findsOneWidget);

      // Toggle like di detail
      final likeFinder = find.byKey(const Key('explore_detail_like'));
      await tester.ensureVisible(likeFinder);
      await tester.tap(likeFinder);
      await tester.pump();
      expect(find.text('616 suka'), findsOneWidget);

      // Ketuk penulis -> buka UserProfileView (profil orang lain)
      await tester.tap(find.byKey(const Key('explore_detail_author')));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileView), findsOneWidget);
      expect(find.text('Sinta Wijaya'), findsOneWidget);
    });

    testWidgets('kolom pencarian di atas menuju SearchView dan pull-to-refresh mengacak',
        (tester) async {
      final vm = ExploreViewModel();
      await tester.pumpWidget(_buildExploreTestApp(exploreVm: vm));
      await tester.pump();

      final beforeIds = vm.allPosts.map((e) => e.id).toList();

      // Simulasi pull-to-refresh
      await tester.fling(
        find.byKey(const Key('explore_tile_exp_1')),
        const Offset(0, 300),
        800,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final afterIds = vm.allPosts.map((e) => e.id).toList();
      expect(afterIds, isNot(equals(beforeIds)));

      // Ketuk kolom pencarian di atas -> buka SearchView
      await tester.tap(find.byKey(const Key('explore_search_bar')));
      await tester.pumpAndSettle();
      expect(find.byType(SearchView), findsOneWidget);
    });

    testWidgets('HomeView AppBar memiliki ikon Jelajahi tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildExploreTestApp(home: const HomeView()));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Jelajahi'));
      await tester.pumpAndSettle();
      expect(find.byType(ExploreView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ketuk author pada PostCard membuka UserProfileView tanpa overflow',
        (tester) async {
      final samplePost = PostModel(
        id: 777,
        caption: 'Belajar desain antarmuka Material 3.',
        image: '',
        createDate: '2026-12-09 09:00:00',
        updatedDate: '2026-12-09 09:00:00',
        author: PostAuthor(
          id: 99,
          name: 'Raka Pratama',
          username: 'raka.pratama',
        ),
        likeCount: 18,
        commentCount: 2,
      );

      await tester.pumpWidget(
        _buildExploreTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: PostCard(
                post: samplePost,
                isOwner: false,
                onAuthorTap: () {
                  final account = context
                      .read<SearchViewModel>()
                      .findAccountByUsername('raka.pratama')!;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UserProfileView(account: account),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('post_author_777')));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileView), findsOneWidget);
      expect(find.text('Raka Pratama'), findsOneWidget);
    });
  });
}
