import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/story_model.dart';
import 'package:ziesocial/view/create_story_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/story_viewer_view.dart';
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
import 'package:ziesocial/widget/story_bar.dart';

class _FakeStoryImagePicker extends ImagePicker {
  final Future<XFile?> Function()? onPickImage;
  final Future<XFile?> Function()? onPickVideo;

  _FakeStoryImagePicker({
    this.onPickImage,
    this.onPickVideo,
  });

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

Widget _buildStoryTestApp({Widget? home, StoryViewModel? storyVm}) {
  final apiClient = ApiClient();
  final vm = storyVm ?? StoryViewModel();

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
      ChangeNotifierProvider<StoryViewModel>.value(value: vm),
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
      home: home ?? const Scaffold(body: SafeArea(child: StoryBar())),
    ),
  );
}

void main() {
  group('StoryViewModel', () {
    test('markStoryViewed mengubah status hasUnviewed menjadi false setelah semua story dilihat', () {
      final vm = StoryViewModel();
      final raka = vm.findGroup('story_raka')!;
      expect(raka.hasUnviewed, isTrue);

      vm.markStoryViewed('story_raka', 'raka_1');
      expect(vm.findGroup('story_raka')!.hasUnviewed, isTrue);

      vm.markStoryViewed('story_raka', 'raka_2');
      expect(vm.findGroup('story_raka')!.hasUnviewed, isFalse);
    });

    test('validasi foto dan video story memeriksa format dan batas ukuran', () {
      expect(
        StoryViewModel.validateStoryImage(
          fileName: 'anim.gif',
          sizeInBytes: 512,
        ),
        'Format foto story harus JPG, PNG, atau WEBP.',
      );
      expect(
        StoryViewModel.validateStoryImage(
          fileName: 'besar.jpg',
          sizeInBytes: (5 * 1024 * 1024) + 1,
        ),
        'Ukuran foto story maksimal 5 MB.',
      );
      expect(
        StoryViewModel.validateStoryImage(
          fileName: 'foto.png',
          sizeInBytes: 1024,
        ),
        isNull,
      );

      expect(
        StoryViewModel.validateStoryVideo(
          fileName: 'dokumen.pdf',
          sizeInBytes: 1024,
        ),
        'Format video story harus MP4, MOV, atau WEBM.',
      );
      expect(
        StoryViewModel.validateStoryVideo(
          fileName: 'klip.mp4',
          sizeInBytes: (25 * 1024 * 1024) + 1,
        ),
        'Ukuran video story maksimal 25 MB.',
      );
      expect(
        StoryViewModel.validateStoryVideo(
          fileName: 'klip.mp4',
          sizeInBytes: 1024 * 1024,
        ),
        isNull,
      );
    });

    test('addOwnStory menambahkan story foto dan video ke Story Kamu', () {
      final vm = StoryViewModel();
      expect(vm.findGroup('own_user')!.hasStories, isFalse);

      vm.addOwnStory(
        mediaType: StoryMediaType.image,
        imageBytes: _validPngBytes,
        caption: 'Foto story pertamaku!',
      );
      vm.addOwnStory(
        mediaType: StoryMediaType.video,
        mediaPath: 'klip.mp4',
        caption: 'Video story seru!',
      );

      final own = vm.findGroup('own_user')!;
      expect(own.hasStories, isTrue);
      expect(own.hasUnviewed, isTrue);
      expect(own.stories.length, 2);
      expect(own.stories[0].mediaType, StoryMediaType.image);
      expect(own.stories[1].mediaType, StoryMediaType.video);
    });
  });

  group('StoryBar, CreateStoryView & StoryViewerView', () {
    testWidgets(
      'StoryBar tampil di atas HomeView dengan Story Kamu + tombol +, ring gradasi & abu-abu tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildStoryTestApp(home: const HomeView()));
        await tester.pump();

        expect(find.byType(StoryBar), findsOneWidget);
        expect(find.text('Story Kamu'), findsOneWidget);
        expect(find.byKey(const Key('add_own_story_button')), findsOneWidget);
        expect(find.text('Raka'), findsOneWidget);

        // Ring Raka belum dilihat -> memakai warna solid teal tanpa gradasi
        final rakaRing = tester.widget<Container>(
          find.byKey(const Key('story_ring_story_raka')),
        );
        final rakaDecoration = rakaRing.decoration! as BoxDecoration;
        expect(rakaDecoration.gradient, isNull);
        expect(rakaDecoration.color, const Color(0xFF0F9D8A));

        // Scroll ke Nadia (sudah dilihat) -> ring abu-abu (tanpa gradient)
        await tester.scrollUntilVisible(
          find.text('Nadia'),
          100,
          scrollable: find.descendant(
            of: find.byType(StoryBar),
            matching: find.byType(Scrollable),
          ),
        );
        final nadiaRing = tester.widget<Container>(
          find.byKey(const Key('story_ring_story_nadia')),
        );
        final nadiaDecoration = nadiaRing.decoration! as BoxDecoration;
        expect(nadiaDecoration.gradient, isNull);
        expect(nadiaDecoration.color, Colors.grey.shade400);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mengetuk Story Kamu + tombol + membuka CreateStoryView dan dapat posting template tanpa overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = StoryViewModel();
        await tester.pumpWidget(_buildStoryTestApp(storyVm: vm));

        await tester.tap(find.byKey(const Key('add_own_story_button')));
        await tester.pumpAndSettle();

        expect(find.byType(CreateStoryView), findsOneWidget);
        expect(find.text('Pilih Foto'), findsOneWidget);
        expect(find.text('Pilih Video'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Lagi santai sore');
        await tester.ensureVisible(find.text('Bagikan Story'));
        await tester.tap(find.text('Bagikan Story'));
        await tester.pumpAndSettle();

        expect(vm.findGroup('own_user')!.stories.length, 1);
        final ownRing = tester.widget<Container>(
          find.byKey(const Key('story_ring_own_user')),
        );
        final ownDecoration = ownRing.decoration! as BoxDecoration;
        expect(ownDecoration.gradient, isNull);
        expect(ownDecoration.color, const Color(0xFF0F9D8A));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CreateStoryView menolak format foto yang salah',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        final badPicker = _FakeStoryImagePicker(
          onPickImage: () async => XFile.fromData(
            _validPngBytes,
            name: 'salah.gif',
            path: 'salah.gif',
          ),
        );
        await tester.pumpWidget(
          _buildStoryTestApp(
            storyVm: vm,
            home: CreateStoryView(imagePicker: badPicker),
          ),
        );
        await tester.tap(find.text('Pilih Foto'));
        await tester.pumpAndSettle();
        expect(
          find.text('Format foto story harus JPG, PNG, atau WEBP.'),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets(
      'CreateStoryView dapat memilih dan memposting foto galeri',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        final validPicker = _FakeStoryImagePicker(
          onPickImage: () async => XFile.fromData(
            _validPngBytes,
            name: 'liburan.png',
            path: 'liburan.png',
          ),
        );
        await tester.pumpWidget(
          _buildStoryTestApp(
            storyVm: vm,
            home: CreateStoryView(imagePicker: validPicker),
          ),
        );
        await tester.tap(find.text('Pilih Foto'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Foto dari galeri');
        await tester.ensureVisible(find.text('Bagikan Story'));
        await tester.tap(find.text('Bagikan Story'));
        await tester.pumpAndSettle();

        final own = vm.findGroup('own_user')!;
        expect(own.stories.length, 1);
        expect(own.stories.first.mediaType, StoryMediaType.image);
        expect(own.stories.first.imageBytes, isNotNull);
        expect(own.stories.first.caption, 'Foto dari galeri');
      },
    );

    testWidgets(
      'CreateStoryView menolak format video yang salah',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        final badVideoPicker = _FakeStoryImagePicker(
          onPickVideo: () async => XFile.fromData(
            Uint8List(32),
            name: 'catatan.txt',
            path: 'catatan.txt',
          ),
        );
        await tester.pumpWidget(
          _buildStoryTestApp(
            storyVm: vm,
            home: CreateStoryView(imagePicker: badVideoPicker),
          ),
        );
        await tester.tap(find.text('Pilih Video'));
        await tester.pumpAndSettle();
        expect(
          find.text('Format video story harus MP4, MOV, atau WEBM.'),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets(
      'CreateStoryView dapat memilih dan memposting video galeri',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        final validVideoPicker = _FakeStoryImagePicker(
          onPickVideo: () async => XFile.fromData(
            Uint8List(256),
            name: 'momen.mp4',
            path: 'momen.mp4',
          ),
        );
        await tester.pumpWidget(
          _buildStoryTestApp(
            storyVm: vm,
            home: CreateStoryView(imagePicker: validVideoPicker),
          ),
        );
        await tester.tap(find.text('Pilih Video'));
        await tester.pumpAndSettle();

        expect(find.text('Video siap diposting ke Story'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Video dari galeri');
        await tester.ensureVisible(find.text('Bagikan Story'));
        await tester.tap(find.text('Bagikan Story'));
        await tester.pumpAndSettle();

        final own = vm.findGroup('own_user')!;
        expect(own.stories.length, 1);
        expect(own.stories.first.mediaType, StoryMediaType.video);
        expect(own.stories.first.mediaPath, 'momen.mp4');
      },
    );

    testWidgets(
      'StoryViewerView menampilkan story foto dan video yang baru diposting tanpa error',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        vm.addOwnStory(
          mediaType: StoryMediaType.video,
          mediaPath: 'momen.mp4',
          caption: 'Video dari galeri',
        );

        await tester.pumpWidget(
          _buildStoryTestApp(
            storyVm: vm,
            home: const StoryViewerView(initialUserId: 'own_user'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Video dari galeri'), findsOneWidget);
        expect(find.text('Video Story'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'StoryViewerView: progress bar, auto-lanjut 5 detik, ketuk kanan/kiri, lanjut ke akun berikutnya, tahan jeda, dan geser bawah tutup',
      (WidgetTester tester) async {
        final vm = StoryViewModel();
        await tester.pumpWidget(_buildStoryTestApp(storyVm: vm));

        // Buka story Raka (punya 2 story: raka_1, raka_2; berikutnya Siti)
        await tester.tap(find.text('Raka'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(StoryViewerView), findsOneWidget);
        expect(
          find.text('Jalan pagi di Dago atas sebelum kerja'),
          findsOneWidget,
        );
        expect(find.byType(LinearProgressIndicator), findsNWidgets(2));

        // Auto-lanjut setelah 5 detik ke raka_2
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Langitnya cerah banget hari ini!'), findsOneWidget);

        // Ketuk kanan -> semua story Raka selesai, lanjut ke akun berikutnya (Siti)
        final viewerSize = tester.getSize(find.byType(StoryViewerView));
        await tester.tapAt(
          Offset(viewerSize.width * 0.85, viewerSize.height * 0.5),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Siti'), findsOneWidget);
        expect(
          find.text('Lagi nyusun palet warna baru untuk UI'),
          findsOneWidget,
        );

        // Ketuk kiri -> kembali ke story terakhir Raka (raka_2)
        await tester.tapAt(
          Offset(viewerSize.width * 0.15, viewerSize.height * 0.5),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Langitnya cerah banget hari ini!'), findsOneWidget);

        // Tahan (long press) -> jeda
        final gesture = await tester.startGesture(
          Offset(viewerSize.width * 0.5, viewerSize.height * 0.5),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Dijeda'), findsOneWidget);
        await gesture.up();
        await tester.pump();
        expect(find.text('Dijeda'), findsNothing);

        // Geser ke bawah -> tutup StoryViewerView
        await tester.drag(
          find.byType(StoryViewerView),
          const Offset(0, 220),
        );
        await tester.pumpAndSettle();
        expect(find.byType(StoryViewerView), findsNothing);

        // Ring Raka sekarang berubah menjadi abu-abu (sudah dilihat semua)
        final rakaRingAfter = tester.widget<Container>(
          find.byKey(const Key('story_ring_story_raka')),
        );
        final rakaDecAfter = rakaRingAfter.decoration! as BoxDecoration;
        expect(rakaDecAfter.gradient, isNull);
        expect(rakaDecAfter.color, Colors.grey.shade400);
      },
    );
  });
}
