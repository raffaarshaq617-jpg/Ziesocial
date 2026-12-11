import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ziesocial/core/app_theme.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/main.dart';
import 'package:ziesocial/model/comment_model.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/search_model.dart';
import 'package:ziesocial/model/user_model.dart';
import 'package:ziesocial/view/comment_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/login_view.dart';
import 'package:ziesocial/view/profile_post_detail_view.dart';
import 'package:ziesocial/view/splash_view.dart';
import 'package:ziesocial/view/user_profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/comment_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/widget/post_card.dart';

Widget _wrapProviders({
  required Widget child,
  ApiClient? apiClient,
  LoginViewModel? loginVm,
  HomeViewModel? homeVm,
  ProfileViewModel? profileVm,
  SearchViewModel? searchVm,
}) {
  final client = apiClient ?? ApiClient();
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: client),
      ChangeNotifierProvider<LoginViewModel>.value(
        value: loginVm ?? LoginViewModel(client),
      ),
      ChangeNotifierProvider<HomeViewModel>.value(
        value: homeVm ?? HomeViewModel(client),
      ),
      ChangeNotifierProvider<ProfileViewModel>.value(
        value: profileVm ?? ProfileViewModel(apiClient: client),
      ),
      ChangeNotifierProvider<BookmarkViewModel>(
        create: (_) => BookmarkViewModel(),
      ),
      ChangeNotifierProvider<ArchiveViewModel>(
        create: (_) => ArchiveViewModel(),
      ),
      ChangeNotifierProvider<BlockViewModel>(
        create: (_) => BlockViewModel(),
      ),
      ChangeNotifierProvider<SearchViewModel>.value(
        value: searchVm ?? SearchViewModel(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: child,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Skenario Kriteria Selesai Fase 1-5', () {
    testWidgets(
      'Edit caption lalu hapus postingan sendiri dan tidak bisa edit/hapus postingan orang lain',
      (tester) async {
        final client = ApiClient();
        final homeVm = HomeViewModel(client);
        final profileVm = ProfileViewModel(apiClient: client);
        final ownPost = PostModel(
          id: -99,
          caption: 'Caption awal milikku',
          image: '',
          createDate: '2026-12-10T08:00:00Z',
          updatedDate: '',
          likeCount: 1,
          commentCount: 0,
          author: PostAuthor(
            id: 7,
            username: 'budi_zie',
            name: 'Budi Zie',
          ),
        );
        homeVm.prependPost(ownPost);
        profileVm.addCreatedPost(ownPost);

        await tester.pumpWidget(
          _wrapProviders(
            apiClient: client,
            homeVm: homeVm,
            profileVm: profileVm,
            child: ProfilePostDetailView(post: ownPost),
          ),
        );

        // Edit postingan sendiri via menu titik tiga
        await tester.tap(find.byKey(const Key('post_more_options_-99')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Postingan'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('edit_post_caption_input')),
            matching: find.byType(TextField),
          ),
          'Caption sudah diperbarui',
        );
        await tester.ensureVisible(find.text('Simpan Perubahan'));
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Caption sudah diperbarui', findRichText: true),
          findsOneWidget,
        );
        expect(find.textContaining('diedit'), findsOneWidget);

        // Hapus postingan sendiri dengan konfirmasi
        await tester.tap(find.byKey(const Key('post_more_options_-99')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus Postingan'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Hapus postingan ini?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(profileVm.createdPosts.any((p) => p.id == -99), isFalse);
        expect(homeVm.posts.any((p) => p.id == -99), isFalse);

        // Postingan orang lain: tidak boleh menampilkan menu edit/hapus
        final otherPost = PostModel(
          id: -88,
          caption: 'Postingan milik orang lain',
          image: '',
          createDate: '',
          updatedDate: '',
          likeCount: 0,
          commentCount: 0,
          author: PostAuthor(id: 999, username: 'orang_lain', name: 'Orang Lain'),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: PostCard(
                post: otherPost,
                isOwner: false,
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('post_more_options_-88')), findsNothing);
        expect(find.text('Edit Postingan'), findsNothing);
        expect(find.text('Hapus Postingan'), findsNothing);
      },
    );

    testWidgets(
      'Like lalu unlike memperbarui status dan jumlah like tanpa duplikasi',
      (tester) async {
        final client = ApiClient();
        final homeVm = HomeViewModel(client);
        final post = PostModel(
          id: -10,
          caption: 'Tes like dan unlike',
          image: '',
          createDate: '',
          updatedDate: '',
          likeCount: 2,
          commentCount: 0,
          isLiked: false,
          author: PostAuthor(id: 7, username: 'budi_zie', name: 'Budi Zie'),
        );
        homeVm.prependPost(post);

        await tester.pumpWidget(
          _wrapProviders(
            apiClient: client,
            homeVm: homeVm,
            child: ProfilePostDetailView(post: post),
          ),
        );

        expect(find.text('2'), findsAtLeastNWidgets(1));

        // Like
        await tester.tap(find.byKey(const Key('post_like_-10')));
        await tester.pumpAndSettle();
        expect(homeVm.posts.first.isLiked, isTrue);
        expect(homeVm.posts.first.likeCount, 3);

        // Unlike
        await tester.tap(find.byKey(const Key('post_like_-10')));
        await tester.pumpAndSettle();
        expect(homeVm.posts.first.isLiked, isFalse);
        expect(homeVm.posts.first.likeCount, 2);
      },
    );

    testWidgets(
      'Tambah lalu hapus komentar (pemilik komentar & pemilik postingan) memperbarui jumlah komentar',
      (tester) async {
        final client = ApiClient();
        final loginVm = LoginViewModel(client);
        loginVm.updateUser(
          UserModel(
            id: 7,
            username: 'budi_zie',
            email: 'budi@example.com',
            name: 'Budi Zie',
            avatar: '',
            bio: '',
          ),
        );
        int latestCount = 1;
        final initialOtherComment = CommentModel(
          id: -5,
          postId: -20,
          content: 'Komentar pengguna lain',
          createdAt: DateTime.now().toIso8601String(),
          author: PostAuthor(
            id: 99,
            username: 'tamu',
            name: 'Tamu',
          ),
        );
        final commentVm = CommentViewModel(
          client,
          postId: -20,
          initialComments: [initialOtherComment],
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: client),
              ChangeNotifierProvider<LoginViewModel>.value(value: loginVm),
              ChangeNotifierProvider<HomeViewModel>(
                create: (_) => HomeViewModel(client),
              ),
              ChangeNotifierProvider<ProfileViewModel>(
                create: (_) => ProfileViewModel(apiClient: client),
              ),
              ChangeNotifierProvider<SearchViewModel>(
                create: (_) => SearchViewModel(),
              ),
              ChangeNotifierProvider<BlockViewModel>(
                create: (_) => BlockViewModel(),
              ),
              ChangeNotifierProvider<CommentViewModel>.value(value: commentVm),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: ctx,
                        isScrollControlled: true,
                        builder: (_) => MultiProvider(
                          providers: [
                            ChangeNotifierProvider<LoginViewModel>.value(
                              value: loginVm,
                            ),
                            ChangeNotifierProvider<HomeViewModel>(
                              create: (_) => HomeViewModel(client),
                            ),
                            ChangeNotifierProvider<ProfileViewModel>(
                              create: (_) => ProfileViewModel(apiClient: client),
                            ),
                            ChangeNotifierProvider<CommentViewModel>.value(
                              value: commentVm,
                            ),
                          ],
                          child: CommentSheet(
                            postId: -20,
                            postAuthorId: 7,
                            initialCommentCount: 1,
                            onCountChanged: (c) => latestCount = c,
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Komentar'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Komentar'));
        await tester.pumpAndSettle();

        expect(find.text('Komentar (1)'), findsOneWidget);

        // Tambah komentar baru
        await tester.enterText(
          find.byKey(const Key('comment_input_field')),
          'Komentar baruku',
        );
        await tester.tap(find.byKey(const Key('comment_send_button')));
        await tester.pumpAndSettle();

        expect(find.text('Komentar baruku'), findsOneWidget);
        expect(find.text('Komentar (2)'), findsOneWidget);
        expect(latestCount, 2);

        // Pemilik postingan bisa menghapus komentar orang lain (-5)
        await tester.tap(find.byKey(const Key('delete_comment_-5')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Komentar pengguna lain'), findsNothing);
        expect(find.text('Komentar (1)'), findsOneWidget);
        expect(latestCount, 1);

        // Pemilik komentar bisa menghapus komentar sendiri (-1)
        await tester.tap(find.byKey(const Key('delete_comment_-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Komentar baruku'), findsNothing);
        expect(find.text('Komentar (0)'), findsOneWidget);
        expect(latestCount, 0);
      },
    );

    testWidgets(
      'Follow dan unfollow akun memperbarui jumlah followers dan following serta menolak follow diri sendiri',
      (tester) async {
        final client = ApiClient();
        final loginVm = LoginViewModel(client);
        loginVm.updateUser(
          UserModel(
            id: 1,
            username: 'aku_sendiri',
            email: 'aku@example.com',
            name: 'Aku Sendiri',
            avatar: '',
            bio: '',
            followingCount: 74,
          ),
        );
        final searchVm = SearchViewModel();
        final profileVm = ProfileViewModel(apiClient: client);
        final target = searchVm.findAccountById(101)!;

        await tester.pumpWidget(
          _wrapProviders(
            apiClient: client,
            loginVm: loginVm,
            profileVm: profileVm,
            searchVm: searchVm,
            child: UserProfileView(account: target),
          ),
        );

        expect(find.text('Ikuti'), findsOneWidget);
        expect(find.text('1240'), findsOneWidget);

        // Follow
        await tester.tap(find.byKey(const Key('user_profile_follow_button')));
        await tester.pumpAndSettle();

        expect(find.text('Mengikuti'), findsAtLeastNWidgets(1));
        expect(find.text('1241'), findsOneWidget);
        expect(profileVm.currentProfile(loginVm.user).followingCount, 75);

        // Unfollow
        await tester.tap(find.byKey(const Key('user_profile_follow_button')));
        await tester.pumpAndSettle();

        expect(find.text('Ikuti'), findsOneWidget);
        expect(find.text('1240'), findsOneWidget);
        expect(profileVm.currentProfile(loginVm.user).followingCount, 74);

        // Diri sendiri: tombol follow tidak tampil
        final selfAccount = SearchAccount(
          id: 1,
          name: 'Aku Sendiri',
          username: 'aku_sendiri',
          avatarInitials: 'AS',
          avatarColorValue: 0xFF0F9D8A,
          followersCount: 10,
          followingCount: 74,
          posts: const [],
        );
        await tester.pumpWidget(
          _wrapProviders(
            apiClient: client,
            loginVm: loginVm,
            profileVm: profileVm,
            searchVm: searchVm,
            child: UserProfileView(account: selfAccount),
          ),
        );
        expect(
          find.byKey(const Key('user_profile_follow_button')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Splash memulihkan sesi login lalu Logout dengan konfirmasi membersihkan sesi ke LoginView',
      (tester) async {
        final savedUser = UserModel(
          id: 7,
          username: 'budi_zie',
          email: 'budi@example.com',
          name: 'Budi Zie',
          avatar: '',
          bio: '',
        );
        SharedPreferences.setMockInitialValues({
          LoginViewModel.sessionStorageKey: jsonEncode(savedUser.toJson()),
        });

        await tester.pumpWidget(const MyApp());
        expect(find.byType(SplashView), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        expect(find.byType(HomeView), findsOneWidget);
        expect(find.byKey(const Key('home_logout_button')), findsOneWidget);

        // Tekan Logout -> muncul dialog konfirmasi
        await tester.tap(find.byKey(const Key('home_logout_button')));
        await tester.pumpAndSettle();
        expect(find.text('Keluar dari akun?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('confirm_logout_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LoginView), findsOneWidget);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(LoginViewModel.sessionStorageKey), isNull);
      },
    );

    testWidgets(
      'Foto postingan pada PostCard ditampilkan utuh dengan BoxFit.contain tanpa terpotong',
      (tester) async {
        final pngBytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        );
        final localPost = PostModel(
          id: -31,
          caption: 'Foto utuh lokal',
          image: '',
          localImageBytes: pngBytes,
          createDate: '',
          updatedDate: '',
          likeCount: 0,
          commentCount: 0,
          author: PostAuthor(id: 7, username: 'budi_zie', name: 'Budi Zie'),
        );
        final networkPost = PostModel(
          id: 32,
          caption: 'Foto utuh jaringan',
          image: 'https://example.com/foto.jpg',
          createDate: '',
          updatedDate: '',
          likeCount: 0,
          commentCount: 0,
          author: PostAuthor(id: 7, username: 'budi_zie', name: 'Budi Zie'),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    PostCard(post: localPost),
                    PostCard(post: networkPost),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final images = tester.widgetList<Image>(find.byType(Image)).toList();
        expect(images.length, 2);
        for (final image in images) {
          expect(image.fit, BoxFit.contain);
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
