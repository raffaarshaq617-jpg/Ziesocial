import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/view/saved_post_detail_view.dart';
import 'package:ziesocial/view/saved_posts_view.dart';
import 'package:ziesocial/view/settings_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/theme_viewmodel.dart';
import 'package:ziesocial/widget/post_card.dart';

Widget _buildBookmarkTestApp({
  required BookmarkViewModel bookmarkVm,
  HomeViewModel? homeVm,
  Widget? home,
}) {
  final apiClient = ApiClient();
  final hVm = homeVm ?? HomeViewModel(apiClient);

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider(create: (_) => LoginViewModel(apiClient)),
      ChangeNotifierProvider<HomeViewModel>.value(value: hVm),
      ChangeNotifierProvider(
        create: (_) => ProfileViewModel(apiClient: apiClient),
      ),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => ThemeViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
      ChangeNotifierProvider<BookmarkViewModel>.value(value: bookmarkVm),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: home ?? const ProfileView(),
    ),
  );
}

PostModel _samplePost({
  int id = 11,
  String caption = 'Pagi cerah di Jakarta.',
}) {
  return PostModel(
    id: id,
    caption: caption,
    image: '',
    createDate: '2026-12-10 08:00:00',
    updatedDate: '2026-12-10 08:00:00',
    author: PostAuthor(
      id: 42,
      name: 'Nadia Putri',
      username: 'nadia.putri',
    ),
    likeCount: 15,
    commentCount: 2,
  );
}

void main() {
  group('BookmarkViewModel', () {
    test('toggleSave menambah dan menghapus postingan tersimpan', () {
      final vm = BookmarkViewModel();
      final post = _samplePost(id: 101);

      expect(vm.savedPosts, isEmpty);
      expect(vm.isSaved(101), isFalse);

      final saved = vm.toggleSave(post);
      expect(saved, isTrue);
      expect(vm.isSaved(101), isTrue);
      expect(vm.savedPosts.length, 1);

      final unsaved = vm.toggleSave(post);
      expect(unsaved, isFalse);
      expect(vm.isSaved(101), isFalse);
      expect(vm.savedPosts, isEmpty);
    });
  });

  group('Simpan (Bookmark) UI & Navigation', () {
    testWidgets(
        'ikon simpan toggle terisi/kosong, tampil di Postingan Tersimpan (dari Profile & Pengaturan), ketuk buka detail, ketuk lagi batal simpan, dan empty state',
        (tester) async {
      final bookmarkVm = BookmarkViewModel();
      final post = _samplePost(id: 202, caption: 'Ngopi santai sore ini');

      await tester.pumpWidget(
        _buildBookmarkTestApp(
          bookmarkVm: bookmarkVm,
          home: Builder(
            builder: (context) {
              final bVm = context.watch<BookmarkViewModel>();
              return Scaffold(
                appBar: AppBar(
                  title: const Text('Feed Test'),
                  actions: [
                    IconButton(
                      key: const Key('go_profile'),
                      icon: const Icon(Icons.person_outline),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProfileView()),
                        );
                      },
                    ),
                  ],
                ),
                body: PostCard(
                  post: post,
                  isSaved: bVm.isSaved(post.id),
                  onSave: () => bVm.toggleSave(post),
                ),
              );
            },
          ),
        ),
      );

      // Awalnya ikon bookmark kosong (outline)
      expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
      expect(find.byIcon(Icons.bookmark), findsNothing);

      // Tap simpan -> ikon terisi
      await tester.tap(find.byKey(const Key('post_bookmark_202')));
      await tester.pump();
      expect(find.byIcon(Icons.bookmark), findsOneWidget);
      expect(bookmarkVm.savedPosts.length, 1);

      // Buka Profile -> Pengaturan -> Postingan Tersimpan
      await tester.tap(find.byKey(const Key('go_profile')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsView), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_saved_posts_tile')));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPostsView), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);

      // Ketuk postingan di grid -> buka detail
      await tester.tap(find.byKey(const Key('grid_post_202')));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPostDetailView), findsOneWidget);
      expect(find.byIcon(Icons.bookmark), findsOneWidget);

      // Ketuk ikon simpan lagi di detail -> batal simpan
      await tester.tap(find.byKey(const Key('post_bookmark_202')));
      await tester.pumpAndSettle();
      expect(bookmarkVm.savedPosts, isEmpty);

      // Kembali ke Postingan Tersimpan -> tampil empty state
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Belum ada postingan tersimpan'), findsOneWidget);
    });

    testWidgets(
        'akses Postingan Tersimpan langsung dari AppBar Profile dan aman tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final bookmarkVm = BookmarkViewModel();
      final post = _samplePost(id: 303);
      bookmarkVm.toggleSave(post);

      await tester.pumpWidget(_buildBookmarkTestApp(bookmarkVm: bookmarkVm));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('profile_saved_posts_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPostsView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('grid_post_303')));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPostDetailView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
