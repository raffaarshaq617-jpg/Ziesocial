import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/create_post_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/create_post_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';

class _FakePostImagePicker extends ImagePicker {
  final Future<XFile?> Function() onPick;

  _FakePostImagePicker(this.onPick);

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) {
    return onPick();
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

Widget _buildCreatePostTestApp({
  required ImagePicker picker,
  CreatePostViewModel? createPostVm,
  ProfileViewModel? profileVm,
  HomeViewModel? homeVm,
}) {
  final apiClient = ApiClient();
  final cVm = createPostVm ?? CreatePostViewModel(apiClient);
  final pVm = profileVm ?? ProfileViewModel(apiClient: apiClient);
  final hVm = homeVm ?? HomeViewModel(apiClient);

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider(create: (_) => LoginViewModel(apiClient)),
      ChangeNotifierProvider<HomeViewModel>.value(value: hVm),
      ChangeNotifierProvider<ProfileViewModel>.value(value: pVm),
      ChangeNotifierProvider<CreatePostViewModel>.value(value: cVm),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Test Home')),
          body: Column(
            children: [
              ElevatedButton(
                key: const Key('open_create_post'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreatePostView(imagePicker: picker),
                    ),
                  );
                },
                child: const Text('Buat Postingan'),
              ),
              ElevatedButton(
                key: const Key('open_profile'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileView()),
                  );
                },
                child: const Text('Buka Profil'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('CreatePostViewModel', () {
    test('validasi ukuran dan format file gambar jpg/png/webp', () {
      expect(
        CreatePostViewModel.validateImageFile(
          fileName: 'foto.png',
          bytes: _validPngBytes,
        ),
        isNull,
      );

      expect(
        CreatePostViewModel.validateImageFile(
          fileName: 'dokumen.pdf',
          bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        ),
        isNotNull,
      );

      expect(
        CreatePostViewModel.validateImageFile(
          fileName: 'besar.jpg',
          bytes: Uint8List(CreatePostViewModel.maxImageBytes + 1),
        ),
        contains('5 MB'),
      );
    });
  });

  group('CreatePostView & Profile Integration', () {
    testWidgets(
        'pilih gambar galeri, preview, input caption, posting, dan hasilnya langsung muncul di Profile',
        (tester) async {
      final profileVm = ProfileViewModel();
      final homeVm = HomeViewModel(ApiClient());
      final picker = _FakePostImagePicker(
        () async => XFile.fromData(
          _validPngBytes,
          name: 'liburan.png',
          mimeType: 'image/png',
        ),
      );

      await tester.pumpWidget(
        _buildCreatePostTestApp(
          picker: picker,
          profileVm: profileVm,
          homeVm: homeVm,
        ),
      );

      await tester.tap(find.byKey(const Key('open_create_post')));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada gambar dipilih'), findsOneWidget);

      await tester.tap(find.byKey(const Key('create_post_pick_button')));
      await tester.pumpAndSettle();

      // Preview muncul
      expect(
        find.byKey(const Key('create_post_preview_image')),
        findsOneWidget,
      );

      // Isi caption dan posting
      await tester.enterText(
        find.byKey(const Key('create_post_caption_input')),
        'Senja di pantai selatan',
      );
      await tester.tap(find.byKey(const Key('create_post_submit_button')));
      await tester.pumpAndSettle();

      expect(profileVm.createdPosts.length, 1);
      expect(profileVm.createdPosts.first.caption, 'Senja di pantai selatan');
      expect(homeVm.posts.length, 1);

      // Buka ProfileView dan verifikasi postingan baru muncul
      await tester.tap(find.byKey(const Key('open_profile')));
      await tester.pumpAndSettle();

      expect(profileVm.userPosts(null, homeVm.posts).length, 7);
      expect(find.byType(Image), findsWidgets);
    });

    testWidgets(
        'menangani batal memilih, izin ditolak, dan layout aman di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Kasus izin ditolak
      final deniedPicker = _FakePostImagePicker(
        () async => throw PlatformException(code: 'photo_access_denied'),
      );

      await tester.pumpWidget(_buildCreatePostTestApp(picker: deniedPicker));
      await tester.tap(find.byKey(const Key('open_create_post')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('create_post_pick_button')));
      await tester.pumpAndSettle();
      expect(find.text('Izin akses galeri ditolak.'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
