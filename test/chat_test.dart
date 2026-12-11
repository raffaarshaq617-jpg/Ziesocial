import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/chat_list_view.dart';
import 'package:ziesocial/view/chat_room_view.dart';
import 'package:ziesocial/view/home_view.dart';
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
import 'package:ziesocial/widget/chat_bubble.dart';

Widget _buildChatTestApp({Widget? home, ChatViewModel? chatVm}) {
  final apiClient = ApiClient();
  final chatViewModel = chatVm ?? ChatViewModel();

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider(create: (_) => LoginViewModel(apiClient)),
      ChangeNotifierProvider(create: (_) => HomeViewModel(apiClient)),
      ChangeNotifierProvider(create: (_) => FollowViewModel(apiClient)),
      ChangeNotifierProvider(
        create: (_) => ProfileViewModel(apiClient: apiClient),
      ),
      ChangeNotifierProvider<ChatViewModel>.value(value: chatViewModel),
      ChangeNotifierProvider(create: (_) => NotificationViewModel()),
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
      home: home ?? const ChatListView(),
    ),
  );
}

void main() {
  group('ChatViewModel', () {
    test('menolak pesan kosong atau hanya spasi dan menerima pesan valid', () {
      final vm = ChatViewModel();
      final initialCount = vm.findById('chat_1')!.messages.length;

      expect(vm.sendMessage('chat_1', ''), isFalse);
      expect(vm.sendMessage('chat_1', '   \n\t  '), isFalse);
      expect(vm.findById('chat_1')!.messages.length, initialCount);

      final sent = vm.sendMessage('chat_1', '  Sampai jumpa besok!  ');
      expect(sent, isTrue);

      final updated = vm.findById('chat_1')!;
      expect(updated.messages.length, initialCount + 1);
      expect(updated.messages.last.text, 'Sampai jumpa besok!');
      expect(updated.messages.last.isMe, isTrue);
      expect(updated.unreadCount, 0);
      expect(updated.lastMessage, 'Sampai jumpa besok!');
    });

    test('markAsRead menghapus jumlah unread pada percakapan', () {
      final vm = ChatViewModel();
      expect(vm.findById('chat_1')!.unreadCount, greaterThan(0));

      vm.markAsRead('chat_1');
      expect(vm.findById('chat_1')!.unreadCount, 0);
    });
  });

  group('ChatListView & ChatRoomView', () {
    testWidgets(
      'menampilkan daftar chat lengkap (avatar, nama, pesan terakhir, jam, badge) tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildChatTestApp());

        expect(find.text('Pesan'), findsOneWidget);
        expect(find.text('Raka Pratama'), findsOneWidget);
        expect(find.text('RP'), findsOneWidget);
        expect(
          find.text('Siap, sudah kusiapkan. Sampai ketemu hari Sabtu!'),
          findsOneWidget,
        );
        expect(find.text('09:44'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'menekan chat membuka percakapan, bubble kiri/kanan tampil, pesan kosong ditolak, pesan baru auto-scroll ke bawah',
      (WidgetTester tester) async {
        final chatVm = ChatViewModel();
        await tester.pumpWidget(_buildChatTestApp(chatVm: chatVm));

        // Buka percakapan pertama (Raka Pratama)
        await tester.tap(find.text('Raka Pratama'));
        await tester.pumpAndSettle();

        expect(find.byType(ChatRoomView), findsOneWidget);
        expect(find.text('@raka.pratama'), findsOneWidget);
        expect(chatVm.findById('chat_1')!.unreadCount, 0);

        // Pastikan ada bubble lawan (kiri) dan aku (kanan)
        final bubbles = tester.widgetList<ChatBubble>(find.byType(ChatBubble));
        expect(bubbles.any((b) => !b.message.isMe), isTrue);
        expect(bubbles.any((b) => b.message.isMe), isTrue);

        final aligns = tester
            .widgetList<Align>(
              find.descendant(
                of: find.byType(ChatBubble),
                matching: find.byType(Align),
              ),
            )
            .toList();
        expect(
          aligns.any((a) => a.alignment == Alignment.centerLeft),
          isTrue,
        );
        expect(
          aligns.any((a) => a.alignment == Alignment.centerRight),
          isTrue,
        );

        final beforeCount = chatVm.findById('chat_1')!.messages.length;

        // Coba kirim pesan kosong / spasi -> tidak terkirim
        await tester.enterText(find.byType(TextField), '   ');
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();
        expect(chatVm.findById('chat_1')!.messages.length, beforeCount);

        // Kirim pesan valid -> langsung muncul dan auto-scroll ke bawah
        await tester.enterText(
          find.byType(TextField),
          'Oke siap, nanti aku kabari pas sudah di lokasi.',
        );
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();

        expect(
          find.text('Oke siap, nanti aku kabari pas sudah di lokasi.'),
          findsOneWidget,
        );
        expect(chatVm.findById('chat_1')!.messages.length, beforeCount + 1);

        final listView = tester.widget<ListView>(find.byType(ListView));
        final controller = listView.controller!;
        expect(
          controller.offset,
          closeTo(controller.position.maxScrollExtent, 2.0),
        );
      },
    );

    testWidgets(
      'navigasi utama HomeView memiliki ikon pesan yang membuka ChatListView',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildChatTestApp(home: const HomeView()));
        await tester.pump();

        expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
        await tester.tap(find.byTooltip('Pesan'));
        await tester.pumpAndSettle();

        expect(find.byType(ChatListView), findsOneWidget);
        expect(find.text('Pesan'), findsOneWidget);
      },
    );
  });
}
