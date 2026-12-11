import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/view/archive_view.dart';
import 'package:ziesocial/view/profile_post_detail_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/view/settings_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/theme_viewmodel.dart';
import 'package:ziesocial/widget/profile_post_grid.dart';

Widget _buildArchiveTestApp({
  required ArchiveViewModel archiveVm,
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
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ThemeViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
      ChangeNotifierProvider<ArchiveViewModel>.value(value: archiveVm),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: home ?? const ProfileView(),
    ),
  );
}

PostModel _post(int id, String caption) {
  return PostModel(
    id: id,
    caption: caption,
    image: '',
    createDate: '2026-12-10 09:00:00',
    updatedDate: '2026-12-10 09:00:00',
    author: PostAuthor(id: 1, name: 'Alya', username: 'alya'),
    likeCount: 10,
    commentCount: 1,
  );
}

void main() {
  group('ArchiveViewModel', () {
    test('archivePost dan restorePost mengembalikan postingan ke posisi indeks semula',
        () {
      final homeVm = HomeViewModel(ApiClient())
        ..prependPost(_post(3, 'Ketiga'))
        ..prependPost(_post(2, 'Kedua'))
        ..prependPost(_post(1, 'Pertama'));

      expect(homeVm.posts.map((p) => p.id).toList(), [1, 2, 3]);

      final archiveVm = ArchiveViewModel();
      archiveVm.archivePost(homeVm.posts[1], homeVm: homeVm);

      expect(archiveVm.isArchived(2), isTrue);
      expect(homeVm.posts.map((p) => p.id).toList(), [1, 3]);

      archiveVm.restorePost(2, homeVm: homeVm);
      expect(archiveVm.isArchived(2), isFalse);
      expect(archiveVm.archivedPosts, isEmpty);
      expect(homeVm.posts.map((p) => p.id).toList(), [1, 2, 3]);
    });
  });

  group('Arsip Postingan UI & Profile Grid', () {
    testWidgets(
        'arsipkan dari menu titik tiga menghilangkan postingan dari grid & mengurangi count, lalu pulihkan mengembalikan ke posisi semula',
        (tester) async {
      final archiveVm = ArchiveViewModel();
      await tester.pumpWidget(_buildArchiveTestApp(archiveVm: archiveVm));

      // Awalnya ada 6 postingan guest di ProfileView
      expect(find.text('6'), findsOneWidget);
      var grid = tester.widget<ProfilePostGrid>(find.byType(ProfilePostGrid));
      expect(grid.posts.map((p) => p.id).toList(), [-1, -2, -3, -4, -5, -6]);

      // Ketuk postingan kedua (-2) untuk membuka detail
      await tester.tap(find.byKey(const Key('grid_post_-2')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePostDetailView), findsOneWidget);

      // Buka menu titik tiga -> pilih Arsipkan
      await tester.tap(find.byKey(const Key('post_more_options_-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arsipkan'));
      await tester.pumpAndSettle();

      // Kembali ke ProfileView: jumlah berkurang jadi 5 dan -2 hilang dari grid
      expect(find.byType(ProfileView), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      grid = tester.widget<ProfilePostGrid>(find.byType(ProfilePostGrid));
      expect(grid.posts.map((p) => p.id).toList(), [-1, -3, -4, -5, -6]);

      // Buka Pengaturan -> Arsip
      await tester.tap(find.byKey(const Key('profile_header_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsView), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_archive_tile')));
      await tester.pumpAndSettle();
      expect(find.byType(ArchiveView), findsOneWidget);
      expect(find.text('Momen #2'), findsOneWidget);

      // Ketuk Pulihkan
      await tester.tap(find.byKey(const Key('restore_post_-2')));
      await tester.pumpAndSettle();

      // Empty state arsip tampil setelah semua dipulihkan
      expect(find.text('Belum ada postingan diarsipkan'), findsOneWidget);

      // Kembali ke ProfileView -> posisi -2 kembali tepat di indeks 1 & count jadi 6
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('6'), findsOneWidget);
      grid = tester.widget<ProfilePostGrid>(find.byType(ProfilePostGrid));
      expect(grid.posts.map((p) => p.id).toList(), [-1, -2, -3, -4, -5, -6]);
    });

    testWidgets(
        'empty state ArchiveView dan layout aman tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final archiveVm = ArchiveViewModel();
      await tester.pumpWidget(_buildArchiveTestApp(archiveVm: archiveVm));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('profile_archive_button')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada postingan diarsipkan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
