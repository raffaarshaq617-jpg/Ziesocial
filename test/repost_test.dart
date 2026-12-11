import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/user_model.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/follow_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/widget/post_card.dart';
import 'package:ziesocial/widget/repost_sheet.dart';

class _TestFeedApp extends StatelessWidget {
  final HomeViewModel homeVm;
  final RepostViewModel repostVm;
  final ProfileViewModel profileVm;
  final LoginViewModel loginVm;

  const _TestFeedApp({
    required this.homeVm,
    required this.repostVm,
    required this.profileVm,
    required this.loginVm,
  });

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<LoginViewModel>.value(value: loginVm),
        ChangeNotifierProvider<HomeViewModel>.value(value: homeVm),
        ChangeNotifierProvider<ProfileViewModel>.value(value: profileVm),
        ChangeNotifierProvider<RepostViewModel>.value(value: repostVm),
        ChangeNotifierProvider(create: (_) => FollowViewModel(apiClient)),
        ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ],
      child: MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: Builder(
          builder: (context) {
            final vm = context.watch<HomeViewModel>();
            final repVm = context.watch<RepostViewModel>();
            final profVm = context.watch<ProfileViewModel>();
            final user = context.watch<LoginViewModel>().user;
            final profile = profVm.currentProfile(user);

            return Scaffold(
              appBar: AppBar(
                title: const Text('ZieSocial'),
                actions: [
                  IconButton(
                    key: const Key('open_profile_button'),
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
              body: ListView.builder(
                itemCount: vm.posts.length,
                itemBuilder: (context, index) {
                  final post = vm.posts[index];
                  return PostCard(
                    post: post,
                    onRepost: () {
                      final targetId = post.quotedPost?.id ?? post.id;
                      if (post.isReposted || repVm.isReposted(targetId)) {
                        repVm.cancelRepost(post, vm);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(content: Text('Repost dibatalkan.')),
                          );
                        return;
                      }
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => RepostSheet(
                          post: post,
                          onDirectRepost: () => repVm.repost(post, vm),
                          onQuoteRepost: (comment) => repVm.quoteRepost(
                            post: post,
                            comment: comment,
                            authorId: profile.id,
                            authorName: profile.name,
                            username: profile.username,
                            homeVm: vm,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

PostModel _samplePost({
  int id = 101,
  String caption = 'Menikmati kopi sore sambil coding Flutter.',
  int repostCount = 4,
}) {
  return PostModel(
    id: id,
    caption: caption,
    image: '',
    createDate: '2026-12-01 10:00:00',
    updatedDate: '2026-12-01 10:00:00',
    author: PostAuthor(
      id: 77,
      name: 'Nadia Putri',
      username: 'nadia.putri',
      isFollowing: false,
    ),
    likeCount: 12,
    commentCount: 3,
    isLiked: false,
    repostCount: repostCount,
  );
}

void main() {
  group('PostModel & RepostViewModel', () {
    test('PostModel.fromJson aman tanpa field repost baru (backward-compatible)', () {
      final legacy = PostModel.fromJson({
        'id': 10,
        'caption': 'Postingan lama',
        'image': '',
        'create_date': '2026-01-01 08:00:00',
        'updated_date': '2026-01-01 08:00:00',
        'like_count': 5,
        'comment_count': 2,
        'is_liked': 1,
      });

      expect(legacy.id, 10);
      expect(legacy.repostCount, 0);
      expect(legacy.isReposted, isFalse);
      expect(legacy.repostedByLabel, isNull);
      expect(legacy.quoteComment, isNull);
      expect(legacy.quotedPost, isNull);
    });

    test('repost, quoteRepost (validasi maks 150 karakter), dan cancelRepost', () {
      final homeVm = HomeViewModel(ApiClient());
      final post = _samplePost(id: 201, repostCount: 2);
      homeVm.prependPost(post);

      final repostVm = RepostViewModel();

      // Validasi komentar kosong & > 150 karakter
      expect(repostVm.validateQuoteComment(''), isNotNull);
      expect(repostVm.validateQuoteComment('   '), isNotNull);
      expect(repostVm.validateQuoteComment('a' * 151), isNotNull);
      expect(repostVm.validateQuoteComment('Setuju banget!'), isNull);

      // Direct repost
      repostVm.repost(post, homeVm);
      expect(repostVm.isReposted(201), isTrue);
      expect(repostVm.repostedPosts.length, 1);
      expect(repostVm.repostedPosts.first.repostedByLabel, 'Kamu me-repost');
      expect(homeVm.posts.first.repostCount, 3);
      expect(homeVm.posts.first.isReposted, isTrue);

      // Cancel repost
      repostVm.cancelRepost(homeVm.posts.first, homeVm);
      expect(repostVm.isReposted(201), isFalse);
      expect(repostVm.repostedPosts, isEmpty);
      expect(homeVm.posts.first.repostCount, 2);
      expect(homeVm.posts.first.isReposted, isFalse);

      // Quote repost
      final quoted = repostVm.quoteRepost(
        post: homeVm.posts.first,
        comment: 'Setuju banget dengan postingan ini!',
        authorId: 1,
        authorName: 'Alya',
        username: 'alya.rahma',
        homeVm: homeVm,
      );
      expect(quoted, isTrue);
      expect(repostVm.repostedPosts.length, 1);
      expect(repostVm.repostedPosts.first.quotedPost?.id, 201);
      expect(homeVm.posts.length, 2);
      expect(homeVm.posts.first.repostedByLabel, 'Kamu me-repost');

      // Cancel quote repost menghapus quote dari feed & mengembalikan count asli
      repostVm.cancelRepost(homeVm.posts.first, homeVm);
      expect(repostVm.repostedPosts, isEmpty);
      expect(homeVm.posts.length, 1);
      expect(homeVm.posts.first.repostCount, 2);
      expect(homeVm.posts.first.isReposted, isFalse);
    });
  });

  group('Repost UI & Profile Integration', () {
    testWidgets('repost langsung muncul di Profile dan tap lagi membatalkan repost',
        (tester) async {
      final apiClient = ApiClient();
      final homeVm = HomeViewModel(apiClient)..prependPost(_samplePost(id: 301, repostCount: 5));
      final repostVm = RepostViewModel();
      final profileVm = ProfileViewModel(apiClient: apiClient);
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(UserModel(id: 1, name: 'Alya Rahma', username: 'alya.rahma', email: 'a@b.c', avatar: '', bio: ''));

      await tester.pumpWidget(
        _TestFeedApp(
          homeVm: homeVm,
          repostVm: repostVm,
          profileVm: profileVm,
          loginVm: loginVm,
        ),
      );

      // Jumlah repost awal = 5
      expect(find.text('5'), findsOneWidget);

      // Tap tombol repost -> muncul bottom sheet
      await tester.tap(find.byKey(const Key('post_repost_301')));
      await tester.pumpAndSettle();

      expect(find.text('Repost'), findsOneWidget);
      expect(find.text('Kutip dengan komentar'), findsOneWidget);

      // Pilih Repost
      await tester.tap(find.byKey(const Key('repost_option_direct')));
      await tester.pumpAndSettle();

      expect(find.text('6'), findsOneWidget);

      // Buka Profile -> label "Kamu me-repost" tampil
      await tester.tap(find.byKey(const Key('open_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kamu me-repost'), findsOneWidget);

      // Kembali ke feed & tap lagi pada postingan yang sudah di-repost -> batalkan
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('post_repost_301')));
      await tester.pumpAndSettle();

      expect(find.text('Repost dibatalkan.'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(repostVm.repostedPosts, isEmpty);
    });

    testWidgets('kutip dengan komentar validasi kosong & sukses posting ke feed dan profile',
        (tester) async {
      final apiClient = ApiClient();
      final homeVm = HomeViewModel(apiClient)..prependPost(_samplePost(id: 401, repostCount: 1));
      final repostVm = RepostViewModel();
      final profileVm = ProfileViewModel(apiClient: apiClient);
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(UserModel(id: 1, name: 'Alya Rahma', username: 'alya.rahma', email: 'a@b.c', avatar: '', bio: ''));

      await tester.pumpWidget(
        _TestFeedApp(
          homeVm: homeVm,
          repostVm: repostVm,
          profileVm: profileVm,
          loginVm: loginVm,
        ),
      );

      await tester.tap(find.byKey(const Key('post_repost_401')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('repost_option_quote')));
      await tester.pumpAndSettle();

      // Validasi kosong
      await tester.tap(find.byKey(const Key('quote_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Komentar tidak boleh kosong'), findsOneWidget);

      // Masukkan komentar valid
      await tester.enterText(
        find.byKey(const Key('quote_repost_input')),
        'Keren banget inspirasinya!',
      );
      await tester.tap(find.byKey(const Key('quote_submit_button')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Keren banget inspirasinya!', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Kamu me-repost'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kamu me-repost'), findsOneWidget);
    });

    testWidgets('layout PostCard, RepostSheet, dan ProfileView aman tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiClient = ApiClient();
      final homeVm = HomeViewModel(apiClient)..prependPost(_samplePost(id: 501, repostCount: 3));
      final repostVm = RepostViewModel();
      final profileVm = ProfileViewModel(apiClient: apiClient);
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(UserModel(id: 1, name: 'Alya Rahma', username: 'alya.rahma', email: 'a@b.c', avatar: '', bio: ''));

      await tester.pumpWidget(
        _TestFeedApp(
          homeVm: homeVm,
          repostVm: repostVm,
          profileVm: profileVm,
          loginVm: loginVm,
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('post_repost_501')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('repost_option_quote')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byKey(const Key('quote_repost_input')), 'Mantap!');
      await tester.tap(find.byKey(const Key('quote_submit_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('open_profile_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
