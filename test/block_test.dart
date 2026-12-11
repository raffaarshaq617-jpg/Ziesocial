import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/search_model.dart';
import 'package:ziesocial/model/user_model.dart';
import 'package:ziesocial/view/blocked_accounts_view.dart';
import 'package:ziesocial/view/chat_list_view.dart';
import 'package:ziesocial/view/explore_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/search_view.dart';
import 'package:ziesocial/view/settings_view.dart';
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
import 'package:ziesocial/viewmodel/theme_viewmodel.dart';

Widget _buildBlockTestApp({
  required BlockViewModel blockVm,
  HomeViewModel? homeVm,
  LoginViewModel? loginVm,
  SearchViewModel? searchVm,
  Widget? home,
}) {
  final apiClient = ApiClient();
  final hVm = homeVm ?? HomeViewModel(apiClient);
  final lVm = loginVm ?? LoginViewModel(apiClient);
  final sVm = searchVm ?? SearchViewModel();

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider<LoginViewModel>.value(value: lVm),
      ChangeNotifierProvider<HomeViewModel>.value(value: hVm),
      ChangeNotifierProvider(create: (_) => FollowViewModel(apiClient)),
      ChangeNotifierProvider(
        create: (_) => ProfileViewModel(apiClient: apiClient),
      ),
      ChangeNotifierProvider(create: (_) => ChatViewModel()),
      ChangeNotifierProvider(create: (_) => NotificationViewModel()),
      ChangeNotifierProvider<SearchViewModel>.value(value: sVm),
      ChangeNotifierProvider(create: (_) => StoryViewModel()),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => ExploreViewModel()),
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ThemeViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider<BlockViewModel>.value(value: blockVm),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: home ?? const SettingsView(),
    ),
  );
}

void main() {
  group('BlockViewModel', () {
    test('menolak blokir akun sendiri dan mendukung block & unblock akun lain', () {
      final vm = BlockViewModel();
      final selfUser = UserModel(
        id: 1,
        username: 'alya.rahma',
        email: 'alya@mail.com',
        name: 'Alya Rahma',
        avatar: '',
        bio: '',
      );

      // Tidak bisa memblokir akun sendiri
      final blockedSelf = vm.blockAccount(
        id: 1,
        name: 'Alya Rahma',
        username: 'alya.rahma',
        currentUser: selfUser,
      );
      expect(blockedSelf, isFalse);
      expect(vm.blockedAccounts, isEmpty);

      // Blokir akun orang lain berhasil
      final blockedOther = vm.blockAccount(
        id: 101,
        name: 'Raka Pratama',
        username: 'raka.pratama',
        currentUser: selfUser,
      );
      expect(blockedOther, isTrue);
      expect(vm.isBlocked(username: 'RAKA.PRATAMA'), isTrue);
      expect(vm.blockedAccounts.length, 1);

      // Buka blokir
      vm.unblockAccount('raka.pratama');
      expect(vm.isBlocked(username: 'raka.pratama'), isFalse);
      expect(vm.blockedAccounts, isEmpty);
    });
  });

  group('Blokir Akun UI & Filter Lintas Fitur', () {
    testWidgets('tidak menampilkan menu Blokir pada profil akun sendiri',
        (tester) async {
      final apiClient = ApiClient();
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(
          UserModel(
            id: 99,
            username: 'alya.rahma',
            email: 'alya@mail.com',
            name: 'Alya Rahma',
            avatar: '',
            bio: '',
          ),
        );
      final searchVm = SearchViewModel();
      final blockVm = BlockViewModel();

      await tester.pumpWidget(
        _buildBlockTestApp(
          blockVm: blockVm,
          loginVm: loginVm,
          searchVm: searchVm,
          home: UserProfileView(
            account: SearchAccount(
              id: 99,
              name: 'Alya Rahma',
              username: 'alya.rahma',
              avatarInitials: 'AR',
              avatarColorValue: 0xFF006A6A,
              followersCount: 10,
              followingCount: 5,
              posts: const [],
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('user_profile_more_button')), findsNothing);
    });

    testWidgets(
        'menu Blokir dengan dialog konfirmasi dan Pengaturan -> Akun Diblokir -> Buka Blokir + empty state',
        (tester) async {
      final apiClient = ApiClient();
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(
          UserModel(
            id: 99,
            username: 'alya.rahma',
            email: 'alya@mail.com',
            name: 'Alya Rahma',
            avatar: '',
            bio: '',
          ),
        );
      final searchVm = SearchViewModel();
      final blockVm = BlockViewModel();
      final rakaAccount = searchVm.findAccountByUsername('raka.pratama')!;

      await tester.pumpWidget(
        _buildBlockTestApp(
          blockVm: blockVm,
          loginVm: loginVm,
          searchVm: searchVm,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    key: const Key('open_other_profile'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileView(account: rakaAccount),
                      ),
                    ),
                    child: const Text('Buka Raka'),
                  ),
                  ElevatedButton(
                    key: const Key('open_settings'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsView()),
                    ),
                    child: const Text('Buka Pengaturan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_other_profile')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('user_profile_more_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blokir'));
      await tester.pumpAndSettle();

      expect(find.text('Blokir @raka.pratama?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_block_account_button')));
      await tester.pumpAndSettle();

      expect(blockVm.isBlocked(username: 'raka.pratama'), isTrue);

      // 3. Buka Pengaturan -> Akun Diblokir -> Buka Blokir -> Empty state
      await tester.tap(find.byKey(const Key('open_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_blocked_accounts_tile')));
      await tester.pumpAndSettle();

      expect(find.byType(BlockedAccountsView), findsOneWidget);
      expect(find.text('Raka Pratama'), findsOneWidget);

      await tester.tap(find.byKey(const Key('unblock_raka.pratama')));
      await tester.pumpAndSettle();

      expect(blockVm.blockedAccounts, isEmpty);
      expect(find.text('Belum ada akun diblokir'), findsOneWidget);
    });

    testWidgets(
        'akun diblokir hilang dari Feed, Story, Pencarian, Explore, dan Daftar Chat',
        (tester) async {
      final apiClient = ApiClient();
      final homeVm = HomeViewModel(apiClient)
        ..prependPost(
          PostModel(
            id: 901,
            caption: 'Postingan milik Raka',
            image: '',
            createDate: '2026-12-10 10:00:00',
            updatedDate: '2026-12-10 10:00:00',
            author: PostAuthor(
              id: 101,
              name: 'Raka Pratama',
              username: 'raka.pratama',
            ),
            likeCount: 5,
            commentCount: 1,
          ),
        )
        ..prependPost(
          PostModel(
            id: 902,
            caption: 'Postingan milik Nadia',
            image: '',
            createDate: '2026-12-10 11:00:00',
            updatedDate: '2026-12-10 11:00:00',
            author: PostAuthor(
              id: 104,
              name: 'Nadia Putri',
              username: 'nadia.putri',
            ),
            likeCount: 8,
            commentCount: 2,
          ),
        );

      final searchVm = SearchViewModel()..submitSearch('raka');
      final blockVm = BlockViewModel()
        ..blockAccount(
          id: 101,
          name: 'Raka Pratama',
          username: 'raka.pratama',
        );

      // Feed & Story (HomeView)
      await tester.pumpWidget(
        _buildBlockTestApp(
          blockVm: blockVm,
          homeVm: homeVm,
          searchVm: searchVm,
          home: const HomeView(),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Postingan milik Nadia', findRichText: true), findsOneWidget);
      expect(find.textContaining('Postingan milik Raka', findRichText: true), findsNothing);
      expect(find.text('Raka'), findsNothing);
      expect(find.text('Story Kamu'), findsOneWidget);

      // ExploreView
      await tester.tap(find.byTooltip('Jelajahi'));
      await tester.pumpAndSettle();
      expect(find.byType(ExploreView), findsOneWidget);
      expect(find.byKey(const Key('explore_tile_exp_1')), findsNothing);
      expect(find.byKey(const Key('explore_tile_exp_9')), findsNothing);
      expect(find.byKey(const Key('explore_tile_exp_2')), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // SearchView
      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchView), findsOneWidget);
      expect(find.text('Raka Pratama'), findsNothing);
      expect(find.text('Akun tidak ditemukan'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // ChatListView
      await tester.tap(find.byTooltip('Pesan'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatListView), findsOneWidget);
      expect(find.text('Raka Pratama'), findsNothing);
      expect(find.text('Siti Rahma'), findsOneWidget);
    });

    testWidgets('halaman Akun Diblokir aman tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final blockVm = BlockViewModel()
        ..blockAccount(
          id: 101,
          name: 'Raka Pratama Putra Panjang',
          username: 'raka.pratama',
        );

      await tester.pumpWidget(
        _buildBlockTestApp(
          blockVm: blockVm,
          home: const BlockedAccountsView(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
