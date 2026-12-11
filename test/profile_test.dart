import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/user_model.dart';
import 'package:ziesocial/view/edit_profile_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';

class _FakeImagePicker extends ImagePicker {
  final Future<XFile?> Function() onPick;

  _FakeImagePicker(this.onPick);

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

/// 1x1 transparent PNG bytes valid untuk MemoryImage di widget test
final Uint8List _validPngBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Widget _buildTestApp({
  UserModel? initialUser,
  ImagePicker? imagePicker,
  Widget? home,
}) {
  final apiClient = ApiClient();
  final loginVm = LoginViewModel(apiClient);
  if (initialUser != null) {
    loginVm.updateUser(initialUser);
  }
  final homeVm = HomeViewModel(apiClient);
  final profileVm = ProfileViewModel();

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider<LoginViewModel>.value(value: loginVm),
      ChangeNotifierProvider<HomeViewModel>.value(value: homeVm),
      ChangeNotifierProvider<ProfileViewModel>.value(value: profileVm),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
    ],
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: home ?? const ProfileView(),
      routes: {
        '/edit': (_) => EditProfileView(imagePicker: imagePicker),
      },
    ),
  );
}

void main() {
  group('Validasi ProfileViewModel', () {
    test('validasi nama wajib diisi dan maksimal 50 karakter', () {
      expect(ProfileViewModel.validateName(''), 'Nama wajib diisi.');
      expect(ProfileViewModel.validateName('   '), 'Nama wajib diisi.');
      expect(
        ProfileViewModel.validateName('a' * 51),
        'Nama maksimal 50 karakter.',
      );
      expect(ProfileViewModel.validateName('Budi Santoso'), isNull);
    });

    test('validasi username format, panjang, dan keunikan', () {
      const taken = {'admin', 'budi_santoso'};

      expect(ProfileViewModel.validateUsername('', otherUsernames: taken),
          'Username wajib diisi.');
      expect(ProfileViewModel.validateUsername('ab', otherUsernames: taken),
          'Username harus 3-20 karakter.');
      expect(
          ProfileViewModel.validateUsername('a' * 21, otherUsernames: taken),
          'Username harus 3-20 karakter.');
      expect(
        ProfileViewModel.validateUsername('Budi.Test', otherUsernames: taken),
        'Username hanya boleh huruf kecil, angka, titik (.), atau underscore (_).'
                .contains('huruf kecil')
            ? 'Gunakan huruf kecil, angka, titik (.), atau underscore (_).'
            : null,
      );
      expect(
        ProfileViewModel.validateUsername('budi test', otherUsernames: taken),
        'Gunakan huruf kecil, angka, titik (.), atau underscore (_).',
      );
      expect(
        ProfileViewModel.validateUsername('admin', otherUsernames: taken),
        'Username sudah digunakan pengguna lain.',
      );
      expect(
        ProfileViewModel.validateUsername(
          'Fauzan',
          initialUsername: 'Fauzan',
          otherUsernames: taken,
        ),
        isNull,
      );
      expect(
        ProfileViewModel.validateUsername('budi.123_ok', otherUsernames: taken),
        isNull,
      );
    });

    test('validasi file avatar jpg/png/webp dan maksimal 2 MB', () {
      expect(
        ProfileViewModel.validateAvatarFile(
          fileName: 'foto.gif',
          sizeInBytes: 1024,
        ),
        'Format foto harus JPG, PNG, atau WEBP.',
      );
      expect(
        ProfileViewModel.validateAvatarFile(
          fileName: 'foto.jpg',
          sizeInBytes: (2 * 1024 * 1024) + 1,
        ),
        'Ukuran foto maksimal 2 MB.',
      );
      expect(
        ProfileViewModel.validateAvatarFile(
          fileName: 'foto.webp',
          sizeInBytes: 2 * 1024 * 1024,
        ),
        isNull,
      );
      expect(
        ProfileViewModel.validateAvatarFile(
          fileName: 'foto.png',
          sizeInBytes: 500000,
        ),
        isNull,
      );
    });

    test('otherUsernames mengumpulkan author lain dari PostModel', () {
      final vm = ProfileViewModel();
      final currentUser = UserModel(
        id: 1,
        username: 'aku_sendiri',
        email: 'a@b.com',
        name: 'Aku',
        avatar: '',
        bio: '',
      );
      final posts = [
        PostModel(
          id: 1,
          caption: 'Post',
          image: '',
          createDate: '',
          updatedDate: '',
          likeCount: 0,
          commentCount: 0,
          author: PostAuthor(id: 2, username: 'teman_lain', name: 'Teman'),
        ),
      ];

      final others = vm.otherUsernames(currentUser, posts);
      expect(others.contains('teman_lain'), isTrue);
      expect(others.contains('aku_sendiri'), isFalse);
    });
  });

  group('Widget ProfileView & EditProfileView', () {
    testWidgets(
      'menampilkan elemen profil lengkap dan tidak overflow di layar kecil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());

        expect(find.text('Profil'), findsOneWidget);
        expect(find.byIcon(Icons.person), findsOneWidget);
        expect(find.text('Pengguna ZieSocial'), findsOneWidget);
        expect(find.text('@pengguna_zie'), findsOneWidget);
        expect(find.text('Postingan'), findsOneWidget);
        expect(find.text('Pengikut'), findsOneWidget);
        expect(find.text('Mengikuti'), findsOneWidget);
        expect(find.text('Edit Profil'), findsOneWidget);
        expect(find.byType(GridView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'edit profil: tombol Batal tidak mengubah data dan Simpan langsung update ProfileView',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp());

        // Buka Edit Profil
        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Profil'), findsOneWidget);

        // Ubah teks lalu tekan Batal
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Nama Sementara',
        );
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(find.text('Pengguna ZieSocial'), findsOneWidget);
        expect(find.text('Nama Sementara'), findsNothing);

        // Buka lagi dan simpan perubahan valid
        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Sari Wulandari',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username'),
          'sari.wulan_99',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Sari Wulandari'), findsOneWidget);
        expect(find.text('@sari.wulan_99'), findsOneWidget);
      },
    );

    testWidgets(
      'validasi error nama kosong dan username terpakai muncul di EditProfileView',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildTestApp(home: const EditProfileView()),
        );

        await tester.enterText(find.widgetWithText(TextFormField, 'Nama'), '');
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username'),
          'admin',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Nama wajib diisi.'), findsOneWidget);
        expect(
          find.text('Username sudah digunakan pengguna lain.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'edit foto menolak format selain jpg/png/webp',
      (WidgetTester tester) async {
        final gifPicker = _FakeImagePicker(
          () async => XFile.fromData(
            _validPngBytes,
            name: 'animasi.gif',
            path: 'animasi.gif',
          ),
        );
        await tester.pumpWidget(
          _buildTestApp(home: EditProfileView(imagePicker: gifPicker)),
        );
        await tester.tap(find.text('Pilih Foto dari Galeri'));
        await tester.pumpAndSettle();
        expect(
          find.text('Format foto harus JPG, PNG, atau WEBP.'),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets(
      'edit foto menolak ukuran lebih dari 2 MB',
      (WidgetTester tester) async {
        final bigBytes = Uint8List((2 * 1024 * 1024) + 10);
        final bigPicker = _FakeImagePicker(
          () async => XFile.fromData(
            bigBytes,
            name: 'besar.jpg',
            path: 'besar.jpg',
          ),
        );
        await tester.pumpWidget(
          _buildTestApp(home: EditProfileView(imagePicker: bigPicker)),
        );
        await tester.tap(find.text('Pilih Foto dari Galeri'));
        await tester.pumpAndSettle();
        expect(
          find.text('Ukuran foto maksimal 2 MB.'),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets(
      'edit foto menangani user membatalkan pemilihan gambar',
      (WidgetTester tester) async {
        final cancelPicker = _FakeImagePicker(() async => null);
        await tester.pumpWidget(
          _buildTestApp(home: EditProfileView(imagePicker: cancelPicker)),
        );
        await tester.tap(find.text('Pilih Foto dari Galeri'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.person), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'edit foto menangani izin akses galeri ditolak',
      (WidgetTester tester) async {
        final deniedPicker = _FakeImagePicker(
          () async => throw PlatformException(
            code: 'photo_access_denied',
            message: 'User denied permission',
          ),
        );
        await tester.pumpWidget(
          _buildTestApp(home: EditProfileView(imagePicker: deniedPicker)),
        );
        await tester.tap(find.text('Pilih Foto dari Galeri'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Izin akses galeri ditolak. Silakan aktifkan izin di pengaturan.',
          ),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets(
      'edit foto menampilkan preview foto valid dan foto tetap tersimpan saat edit nama berikutnya',
      (WidgetTester tester) async {
        final validPicker = _FakeImagePicker(
          () async => XFile.fromData(
            _validPngBytes,
            name: 'avatar.png',
            path: 'avatar.png',
          ),
        );
        await tester.pumpWidget(
          _buildTestApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              EditProfileView(imagePicker: validPicker),
                        ),
                      );
                    },
                    child: const Text('Buka Edit'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Edit'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih Foto dari Galeri'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.person), findsNothing);

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        // Buka Edit Profil lagi tanpa mengganti foto, hanya ubah nama -> foto tetap ada
        await tester.tap(find.text('Buka Edit'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.person), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Nama Baru Saja',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'user dengan username lama berhuruf besar tidak dipaksa mengubah username saat edit nama/foto',
      (WidgetTester tester) async {
        final userFauzan = UserModel(
          id: 3,
          username: 'Fauzan',
          email: 'fauzan@example.com',
          name: 'Fauzan',
          avatar: '',
          bio: '',
        );

        await tester.pumpWidget(_buildTestApp(initialUser: userFauzan));
        expect(find.text('@Fauzan'), findsOneWidget);

        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();

        // Ubah hanya nama, jangan ubah username "Fauzan"
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama'),
          'Fauzan Update',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Fauzan Update'), findsOneWidget);
        expect(find.text('@Fauzan'), findsOneWidget);
      },
    );
  });
}
