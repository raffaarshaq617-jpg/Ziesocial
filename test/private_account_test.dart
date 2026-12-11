import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/user_model.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/view/settings_view.dart';
import 'package:ziesocial/view/user_profile_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/viewmodel/theme_viewmodel.dart';

Widget _buildPrivateTestApp({
  required ProfileViewModel profileVm,
  LoginViewModel? loginVm,
  SearchViewModel? searchVm,
  Widget? home,
}) {
  final apiClient = ApiClient();
  final lVm = loginVm ?? LoginViewModel(apiClient);
  final sVm = searchVm ?? SearchViewModel();

  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider<LoginViewModel>.value(value: lVm),
      ChangeNotifierProvider(create: (_) => HomeViewModel(apiClient)),
      ChangeNotifierProvider<ProfileViewModel>.value(value: profileVm),
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ThemeViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
      ChangeNotifierProvider<SearchViewModel>.value(value: sVm),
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UserModel & ProfileViewModel Akun Privat', () {
    test('status privat tersimpan di UserModel dan persist via SharedPreferences',
        () async {
      final user = UserModel.fromJson({
        'id': 7,
        'username': 'alya.rahma',
        'email': 'alya@mail.com',
        'name': 'Alya Rahma',
        'avatar': '',
        'bio': '',
        'is_private': 1,
      });
      expect(user.isPrivate, isTrue);

      final apiClient = ApiClient();
      final loginVm = LoginViewModel(apiClient)..updateUser(user);
      final profileVm = ProfileViewModel(apiClient: apiClient);

      await profileVm.setPrivateAccount(
        loginVm.user,
        false,
        loginViewModel: loginVm,
      );
      expect(loginVm.user!.isPrivate, isFalse);
      expect(profileVm.currentProfile(loginVm.user).isPrivate, isFalse);

      await profileVm.setPrivateAccount(
        loginVm.user,
        true,
        loginViewModel: loginVm,
      );
      expect(loginVm.user!.isPrivate, isTrue);

      final reloadedVm = ProfileViewModel(apiClient: apiClient);
      await reloadedVm.loadPrivateStatus(7);
      expect(
        reloadedVm.currentProfile(user.copyWith(isPrivate: false)).isPrivate,
        isTrue,
      );
    });
  });

  group('Akun Privat UI: Pengaturan, Profile Sendiri, dan Profile Orang Lain', () {
    testWidgets(
        'switch Akun Privat di Pengaturan memunculkan dialog konfirmasi dan menampilkan badge di Profile',
        (tester) async {
      final apiClient = ApiClient();
      final loginVm = LoginViewModel(apiClient)
        ..updateUser(
          UserModel(
            id: 5,
            username: 'alya.rahma',
            email: 'alya@mail.com',
            name: 'Alya Rahma',
            avatar: '',
            bio: '',
          ),
        );
      final profileVm = ProfileViewModel(apiClient: apiClient);

      await tester.pumpWidget(
        _buildPrivateTestApp(profileVm: profileVm, loginVm: loginVm),
      );

      // Awalnya badge Akun Privat belum tampil
      expect(find.byKey(const Key('profile_private_badge')), findsNothing);

      // Buka Pengaturan dari AppBar Profil
      await tester.tap(find.byKey(const Key('profile_settings_button')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsView), findsOneWidget);

      // Ketuk switch Akun Privat -> dialog konfirmasi muncul
      await tester.tap(find.byKey(const Key('settings_private_account_switch')));
      await tester.pumpAndSettle();
      expect(find.text('Aktifkan Akun Privat?'), findsOneWidget);

      // Batal tidak mengaktifkan
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(loginVm.user!.isPrivate, isFalse);

      // Ketuk switch lagi lalu Aktifkan
      await tester.tap(find.byKey(const Key('settings_private_account_switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_private_account_button')));
      await tester.pumpAndSettle();

      expect(loginVm.user!.isPrivate, isTrue);

      // Kembali ke ProfileView -> label gembok "Akun Privat" tampil
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile_private_badge')), findsOneWidget);
      expect(find.text('Akun Privat'), findsOneWidget);
    });

    testWidgets(
        'profil akun privat orang lain menyembunyikan postingan, menampilkan "Akun ini privat", dan tombol "Minta Mengikuti" tanpa overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final searchVm = SearchViewModel();
      final privateAccount = searchVm.findAccountByUsername('siti.rahma')!;
      expect(privateAccount.isPrivate, isTrue);

      await tester.pumpWidget(
        _buildPrivateTestApp(
          profileVm: ProfileViewModel(),
          searchVm: searchVm,
          home: UserProfileView(account: privateAccount),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Grid postingan disembunyikan & diganti pesan "Akun ini privat"
      expect(find.byType(GridView), findsNothing);
      expect(find.byKey(const Key('user_profile_private_notice')), findsOneWidget);
      expect(find.text('Akun ini privat'), findsOneWidget);

      // Tombol Follow berubah menjadi "Minta Mengikuti"
      expect(find.text('Minta Mengikuti'), findsOneWidget);

      // Tap Minta Mengikuti -> berubah menjadi "Permintaan Terkirim"
      await tester.tap(find.byKey(const Key('user_profile_follow_button')));
      await tester.pumpAndSettle();
      expect(find.text('Permintaan Terkirim'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
