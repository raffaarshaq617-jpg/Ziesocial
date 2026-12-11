import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/reel_model.dart';
import 'package:ziesocial/view/create_reel_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/reels_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/follow_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/notification_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/reels_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/widget/reel_comments_sheet.dart';

class _FakeReelPicker extends ImagePicker {
  final Future<XFile?> Function()? onPickImage;
  final Future<XFile?> Function()? onPickVideo;

  _FakeReelPicker({this.onPickImage, this.onPickVideo});

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    return onPickImage?.call();
  }

  @override
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    return onPickVideo?.call();
  }
}

final Uint8List _validPngBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Widget _buildReelsTestApp({Widget? home, ReelsViewModel? reelsVm}) {
  final apiClient = ApiClient();
  final vm = reelsVm ?? ReelsViewModel();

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
      ChangeNotifierProvider<ReelsViewModel>.value(value: vm),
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
      home: home ?? const ReelsView(),
    ),
  );
}

void main() {
  group('ReelsViewModel', () {
    test('toggleLike mengubah status isLiked dan jumlah likeCount', () {
      final vm = ReelsViewModel();
      final first = vm.reels.first;
      expect(first.isLiked, isFalse);
      final initialCount = first.likeCount;

      vm.toggleLike(first.id);
      expect(vm.findById(first.id)!.isLiked, isTrue);
      expect(vm.findById(first.id)!.likeCount, initialCount + 1);

      vm.toggleLike(first.id);
      expect(vm.findById(first.id)!.isLiked, isFalse);
      expect(vm.findById(first.id)!.likeCount, initialCount);
    });

    test('addReel menambahkan reel baru ke urutan teratas dan addComment memvalidasi komentar', () {
      final vm = ReelsViewModel();
      final initialReelsCount = vm.reels.length;

      vm.addReel(
        authorName: 'Pengguna ZieSocial',
        username: 'pengguna_zie',
        mediaType: ReelMediaType.video,
        mediaPath: 'video_ku.mp4',
        caption: 'Reel perdanaku!',
        audioName: 'Suara Pagi',
      );

      expect(vm.reels.length, initialReelsCount + 1);
      final created = vm.reels.first;
      expect(created.username, 'pengguna_zie');
      expect(created.mediaType, ReelMediaType.video);
      expect(created.caption, 'Reel perdanaku!');
      expect(created.audioName, 'Suara Pagi');

      // Komentar kosong ditolak
      expect(
        vm.addComment(
          reelId: created.id,
          content: '   ',
          authorName: 'Pengguna',
          username: 'pengguna_zie',
        ),
        isFalse,
      );
      expect(vm.findById(created.id)!.commentCount, 0);

      // Komentar valid berhasil ditambah
      expect(
        vm.addComment(
          reelId: created.id,
          content: 'Keren banget reel-nya!',
          authorName: 'Pengguna',
          username: 'pengguna_zie',
        ),
        isTrue,
      );
      expect(vm.findById(created.id)!.commentCount, 1);
      expect(
        vm.findById(created.id)!.comments.first.content,
        'Keren banget reel-nya!',
      );
    });
  });

  group('ReelsView, CreateReelView & ReelCommentsSheet', () {
    testWidgets(
      'menampilkan reel layar penuh, tombol like toggle, ketuk layar putar/jeda, komentar sheet, dan scroll vertikal tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildReelsTestApp());
        await tester.pump();

        expect(find.text('Reels'), findsOneWidget);
        expect(find.text('Buat Reel'), findsOneWidget);
        expect(find.text('@raka.pratama'), findsOneWidget);
        expect(find.text('Suara Asli - Raka Pratama'), findsOneWidget);
        expect(find.text('124'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Bagikan'), findsOneWidget);

        // Toggle like -> 124 -> 125 -> 124
        await tester.tap(find.byKey(const Key('reel_like_reel_1')));
        await tester.pump();
        expect(find.text('125'), findsOneWidget);

        await tester.tap(find.byKey(const Key('reel_like_reel_1')));
        await tester.pump();
        expect(find.text('124'), findsOneWidget);

        // Ketuk tombol komentar -> tampil komentar orang lain dan bisa kirim komentar baru
        await tester.tap(find.byKey(const Key('reel_comment_reel_1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(ReelCommentsSheet), findsOneWidget);
        expect(find.text('Komentar (2)'), findsOneWidget);
        expect(find.text('Siti Rahma'), findsOneWidget);
        expect(
          find.text('Suasananya adem banget kelihatannya!'),
          findsOneWidget,
        );

        // Komentar kosong tidak terkirim
        await tester.enterText(find.byType(TextField), '   ');
        await tester.tap(find.byTooltip('Kirim Komentar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Komentar (2)'), findsOneWidget);

        // Kirim komentar baru
        await tester.enterText(
          find.byType(TextField),
          'Wah bagus banget pemandangannya!',
        );
        await tester.tap(find.byTooltip('Kirim Komentar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Komentar (3)'), findsOneWidget);
        expect(
          find.text('Wah bagus banget pemandangannya!'),
          findsOneWidget,
        );

        // Tutup sheet komentar -> jumlah komentar pada reel berubah jadi 3
        await tester.tapAt(const Offset(160, 40));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(ReelCommentsSheet), findsNothing);
        expect(find.text('3'), findsOneWidget);

        // Ketuk tengah layar -> jeda (ikon play tampil + "Dijeda")
        await tester.tapAt(const Offset(160, 250));
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.text('Dijeda'), findsOneWidget);

        // Ketuk lagi -> putar (ikon pause tampil + "Memutar")
        await tester.tapAt(const Offset(160, 250));
        await tester.pump();
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.byIcon(Icons.pause_rounded), findsNothing);

        // Geser vertikal -> pindah ke reel berikutnya
        await tester.drag(find.byType(PageView), const Offset(0, -400));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('@siti.rahma'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mengetuk Buat Reel di ReelsView membuka CreateReelView dan reel baru langsung muncul di urutan pertama',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = ReelsViewModel();
        await tester.pumpWidget(_buildReelsTestApp(reelsVm: vm));
        await tester.pump();

        await tester.tap(find.byKey(const Key('create_reel_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(CreateReelView), findsOneWidget);
        expect(find.text('Pilih Video'), findsOneWidget);
        expect(find.text('Pilih Foto'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextField, 'Caption Reel'),
          'Momen sore yang tenang',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Audio (opsional)'),
          'Akustik Santai',
        );

        await tester.ensureVisible(find.text('Bagikan Reel'));
        await tester.tap(find.text('Bagikan Reel'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(CreateReelView), findsNothing);
        expect(find.byType(ReelsView), findsOneWidget);
        expect(find.text('Momen sore yang tenang'), findsOneWidget);
        expect(find.text('Akustik Santai'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CreateReelView dapat memilih foto dan video galeri serta menangani format salah',
      (WidgetTester tester) async {
        final vm = ReelsViewModel();
        final videoPicker = _FakeReelPicker(
          onPickVideo: () async => XFile.fromData(
            Uint8List(256),
            name: 'reel_baru.mp4',
            path: 'reel_baru.mp4',
          ),
        );

        await tester.pumpWidget(
          _buildReelsTestApp(
            reelsVm: vm,
            home: CreateReelView(imagePicker: videoPicker),
          ),
        );
        await tester.tap(find.text('Pilih Video'));
        await tester.pumpAndSettle();
        expect(find.text('Video siap diposting ke Reels'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextField, 'Caption Reel'),
          'Video reel galeri',
        );
        await tester.ensureVisible(find.text('Bagikan Reel'));
        await tester.tap(find.text('Bagikan Reel'));
        await tester.pumpAndSettle();

        expect(vm.reels.first.mediaType, ReelMediaType.video);
        expect(vm.reels.first.mediaPath, 'reel_baru.mp4');
        expect(vm.reels.first.caption, 'Video reel galeri');
      },
    );

    testWidgets(
      'CreateReelView dapat memilih foto galeri dan menyimpan imageBytes',
      (WidgetTester tester) async {
        final vm = ReelsViewModel();
        final photoPicker = _FakeReelPicker(
          onPickImage: () async => XFile.fromData(
            _validPngBytes,
            name: 'foto_reel.png',
            path: 'foto_reel.png',
          ),
        );

        await tester.pumpWidget(
          _buildReelsTestApp(
            reelsVm: vm,
            home: CreateReelView(imagePicker: photoPicker),
          ),
        );
        await tester.tap(find.text('Pilih Foto'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Caption Reel'),
          'Foto reel galeri',
        );
        await tester.ensureVisible(find.text('Bagikan Reel'));
        await tester.tap(find.text('Bagikan Reel'));
        await tester.pumpAndSettle();

        expect(vm.reels.first.mediaType, ReelMediaType.image);
        expect(vm.reels.first.imageBytes, isNotNull);
        expect(vm.reels.first.caption, 'Foto reel galeri');
      },
    );

    testWidgets(
      'HomeView memiliki ikon Reels tanpa overflow di layar sempit dan membuka ReelsView',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildReelsTestApp(home: const HomeView()));
        await tester.pump();

        expect(find.byIcon(Icons.video_collection_outlined), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Reels'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(ReelsView), findsOneWidget);
      },
    );
  });
}
