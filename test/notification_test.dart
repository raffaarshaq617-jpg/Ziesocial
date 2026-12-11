import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/notification_view.dart';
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
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/widget/notification_item_tile.dart';

Widget _buildNotificationTestApp({
  Widget? home,
  NotificationViewModel? notificationVm,
}) {
  final apiClient = ApiClient();
  final vm = notificationVm ?? NotificationViewModel();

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
      ChangeNotifierProvider<NotificationViewModel>.value(value: vm),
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
      home: home ?? const NotificationView(),
    ),
  );
}

void main() {
  group('NotificationViewModel', () {
    test('mengelompokkan Hari ini & Minggu ini dan menghitung unreadCount', () {
      final vm = NotificationViewModel();

      expect(vm.todayNotifications, isNotEmpty);
      expect(vm.thisWeekNotifications, isNotEmpty);
      expect(vm.unreadCount, 4);

      vm.markAsRead('notif_1');
      expect(vm.unreadCount, 3);

      vm.markAllAsRead();
      expect(vm.unreadCount, 0);
    });

    test('isEmpty bernilai true ketika daftar notifikasi kosong', () {
      final vm = NotificationViewModel(initialNotifications: const []);

      expect(vm.isEmpty, isTrue);
      expect(vm.unreadCount, 0);
    });
  });

  group('NotificationView & Integrasi Badge', () {
    testWidgets(
      'menampilkan kelompok Hari ini & Minggu ini, 4 jenis notifikasi, titik biru, dan tidak overflow di layar kecil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildNotificationTestApp());

        expect(find.text('Notifikasi'), findsOneWidget);
        expect(find.text('Hari ini'), findsOneWidget);
        expect(find.text('Tandai semua dibaca'), findsOneWidget);

        // Titik biru penanda belum dibaca pada item yang terlihat
        expect(find.byKey(const Key('unread_dot_notif_1')), findsOneWidget);
        expect(find.byKey(const Key('unread_dot_notif_2')), findsOneWidget);
        expect(find.byKey(const Key('unread_dot_notif_3')), findsOneWidget);

        // Keempat jenis ikon notifikasi tampil pada kelompok Hari ini
        expect(find.byIcon(Icons.favorite), findsAtLeastNWidgets(1));
        expect(find.byIcon(Icons.chat_bubble), findsAtLeastNWidgets(1));
        expect(find.byIcon(Icons.person_add), findsAtLeastNWidgets(1));
        expect(find.byIcon(Icons.alternate_email), findsAtLeastNWidgets(1));

        // Scroll ke bawah untuk memeriksa kelompok Minggu ini
        await tester.scrollUntilVisible(find.text('Minggu ini'), 200);
        expect(find.text('Minggu ini'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mengetuk notifikasi menandai dibaca dan mengurangi badge di ikon notifikasi HomeView',
      (WidgetTester tester) async {
        final vm = NotificationViewModel();
        await tester.pumpWidget(
          _buildNotificationTestApp(
            home: const HomeView(),
            notificationVm: vm,
          ),
        );
        await tester.pump();

        // Badge awal = 4 di ikon notifikasi HomeView
        final badgeBefore = tester.widget<Badge>(
          find.descendant(
            of: find.byTooltip('Notifikasi'),
            matching: find.byType(Badge),
          ),
        );
        expect(badgeBefore.isLabelVisible, isTrue);
        expect(find.text('4'), findsOneWidget);

        // Buka NotificationView lewat ikon notifikasi
        await tester.tap(find.byTooltip('Notifikasi'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationView), findsOneWidget);

        // Ketuk notifikasi pertama (unread) -> titik biru item 1 hilang & unread jadi 3
        expect(find.byKey(const Key('unread_dot_notif_1')), findsOneWidget);
        await tester.tap(find.byType(NotificationItemTile).first);
        await tester.pumpAndSettle();
        expect(vm.unreadCount, 3);
        expect(find.byKey(const Key('unread_dot_notif_1')), findsNothing);

        // Kembali ke HomeView -> badge di ikon notifikasi ikut berkurang jadi 3
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);

        // Buka lagi dan tekan "Tandai semua dibaca"
        await tester.tap(find.byTooltip('Notifikasi'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tandai semua dibaca'));
        await tester.pumpAndSettle();

        expect(vm.unreadCount, 0);
        expect(find.byKey(const Key('unread_dot_notif_2')), findsNothing);
        expect(find.byKey(const Key('unread_dot_notif_3')), findsNothing);

        // Kembali ke HomeView -> badge sudah tidak tampil
        await tester.pageBack();
        await tester.pumpAndSettle();
        final badgeAfter = tester.widget<Badge>(
          find.descendant(
            of: find.byTooltip('Notifikasi'),
            matching: find.byType(Badge),
          ),
        );
        expect(badgeAfter.isLabelVisible, isFalse);
      },
    );

    testWidgets(
      'menampilkan empty state ketika tidak ada notifikasi',
      (WidgetTester tester) async {
        final emptyVm = NotificationViewModel(initialNotifications: const []);
        await tester.pumpWidget(
          _buildNotificationTestApp(notificationVm: emptyVm),
        );

        expect(find.byIcon(Icons.notifications_none_outlined), findsOneWidget);
        expect(find.text('Belum ada notifikasi'), findsOneWidget);
        expect(find.text('Tandai semua dibaca'), findsNothing);
      },
    );
  });
}
