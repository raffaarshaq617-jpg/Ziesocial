import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/search_view.dart';
import 'package:ziesocial/view/user_profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/follow_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/notification_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';

Widget _buildSearchTestApp({Widget? home, SearchViewModel? searchVm}) {
  final apiClient = ApiClient();
  final vm = searchVm ?? SearchViewModel();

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
      ChangeNotifierProvider<SearchViewModel>.value(value: vm),
      ChangeNotifierProvider(create: (_) => StoryViewModel()),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: home ?? const SearchView(),
    ),
  );
}

void main() {
  group('SearchViewModel', () {
    test('debounce 300 ms dan pencarian tidak sensitif huruf besar/kecil', () async {
      final vm = SearchViewModel();
      addTearDown(vm.dispose);

      vm.onQueryChanged('RAKA');
      expect(vm.isDebouncing, isTrue);
      expect(vm.accountResults, isEmpty);

      // Sebelum 300 ms belum dieksekusi
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(vm.accountResults, isEmpty);

      // Setelah >= 300 ms hasil muncul case-insensitive
      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(vm.isDebouncing, isFalse);
      expect(vm.accountResults.length, 1);
      expect(vm.accountResults.first.username, 'raka.pratama');
      expect(vm.postResults, isNotEmpty);
    });

    test('riwayat pencarian bisa dihapus satu per satu maupun semua', () {
      final vm = SearchViewModel();
      addTearDown(vm.dispose);

      expect(vm.history, contains('Bandung'));
      vm.removeHistoryItem('Bandung');
      expect(vm.history, isNot(contains('Bandung')));

      vm.clearHistory();
      expect(vm.history, isEmpty);
    });
  });

  group('SearchView & UserProfileView', () {
    testWidgets(
      'menampilkan riwayat pencarian, menghapus satu per satu dan semua tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildSearchTestApp());

        expect(find.text('Riwayat pencarian'), findsOneWidget);
        expect(find.text('Bandung'), findsOneWidget);
        expect(find.text('raka'), findsOneWidget);

        // Hapus satu item riwayat
        await tester.tap(find.byTooltip('Hapus Bandung'));
        await tester.pumpAndSettle();
        expect(find.text('Bandung'), findsNothing);
        expect(find.text('raka'), findsOneWidget);

        // Hapus semua riwayat
        await tester.tap(find.text('Hapus semua'));
        await tester.pumpAndSettle();
        expect(find.text('Belum ada riwayat pencarian'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'pencarian real-time setelah debounce 300ms menampilkan tab Akun & Postingan, empty state, dan buka profil akun',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildSearchTestApp());

        // Ketik query tidak ditemukan -> empty state di Akun & Postingan
        await tester.enterText(find.byType(TextField), 'tidakadayangcocok');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.text('Akun (0)'), findsOneWidget);
        expect(find.text('Postingan (0)'), findsOneWidget);
        expect(find.text('Akun tidak ditemukan'), findsOneWidget);

        await tester.tap(find.text('Postingan (0)'));
        await tester.pumpAndSettle();
        expect(find.text('Postingan tidak ditemukan'), findsOneWidget);

        // Ketik "RAKA" (huruf besar) -> hasil Akun & Postingan muncul
        await tester.enterText(find.byType(TextField), 'RAKA');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.text('Akun (1)'), findsOneWidget);
        expect(find.text('Postingan (6)'), findsOneWidget);
        expect(
          find.text('Pagi yang cerah di Dago atas Bandung'),
          findsOneWidget,
        );

        // Pindah ke tab Akun lalu ketuk akun Raka Pratama -> buka UserProfileView
        await tester.tap(find.text('Akun (1)'));
        await tester.pumpAndSettle();

        expect(find.text('Raka Pratama'), findsOneWidget);
        await tester.tap(find.text('Raka Pratama'));
        await tester.pumpAndSettle();

        expect(find.byType(UserProfileView), findsOneWidget);
        expect(find.text('@raka.pratama'), findsNWidgets(2));
        expect(find.text('Postingan'), findsOneWidget);
        expect(find.text('Pengikut'), findsOneWidget);
        expect(find.text('Mengikuti'), findsOneWidget);
        expect(find.byType(GridView), findsOneWidget);
      },
    );

    testWidgets(
      'HomeView memiliki ikon cari tanpa overflow dan membuka SearchView',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildSearchTestApp(home: const HomeView()));
        await tester.pump();

        expect(find.byIcon(Icons.search), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Cari'));
        await tester.pumpAndSettle();

        expect(find.byType(SearchView), findsOneWidget);
      },
    );
  });
}
