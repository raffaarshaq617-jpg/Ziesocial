import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ziesocial/core/app_theme.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/main.dart';
import 'package:ziesocial/view/explore_view.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/view/settings_view.dart';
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

Widget _buildThemeTestApp({
  required ThemeViewModel themeVm,
  Widget? home,
}) {
  final apiClient = ApiClient();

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
      ChangeNotifierProvider(create: (_) => RepostViewModel()),
      ChangeNotifierProvider(create: (_) => ExploreViewModel()),
      ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
      ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
      ChangeNotifierProvider(create: (_) => BlockViewModel()),
      ChangeNotifierProvider<ThemeViewModel>.value(value: themeVm),
    ],
    child: Consumer<ThemeViewModel>(
      builder: (context, vm, _) {
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: vm.themeMode,
          home: home ?? const SettingsView(),
        );
      },
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ThemeViewModel & Persistensi SharedPreferences', () {
    test('menyimpan pilihan tema dan memuatnya kembali saat dibuka ulang', () async {
      final vm = ThemeViewModel();
      await vm.loadSavedTheme();
      expect(vm.themeMode, ThemeMode.system);

      await vm.setThemeMode(ThemeMode.dark);
      expect(vm.themeMode, ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeViewModel.storageKey), 'dark');

      // Simulasi aplikasi dibuka ulang
      final reopenedVm = ThemeViewModel();
      await reopenedVm.loadSavedTheme();
      expect(reopenedVm.themeMode, ThemeMode.dark);

      await reopenedVm.setThemeMode(ThemeMode.light);
      final reopenedAgain = ThemeViewModel();
      await reopenedAgain.loadSavedTheme();
      expect(reopenedAgain.themeMode, ThemeMode.light);
    });

    test('palet AppTheme menggunakan warna utama teal dan latar gelap #12161C', () {
      expect(AppTheme.dark.scaffoldBackgroundColor, const Color(0xFF12161C));
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.light.colorScheme.primary, const Color(0xFF0F9D8A));
      expect(AppTheme.light.colorScheme.secondary, const Color(0xFFFF7A59));
      expect(AppTheme.light.scaffoldBackgroundColor, const Color(0xFFF7F8FA));
    });
  });

  group('SettingsView Mode Gelap UI & Kontras Layar', () {
    testWidgets(
        'switch Terang / Gelap / Ikuti Sistem berfungsi dan tidak overflow di 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final themeVm = ThemeViewModel();
      await tester.pumpWidget(_buildThemeTestApp(themeVm: themeVm));
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Pilih Gelap
      await tester.tap(find.byKey(const Key('theme_mode_dark')));
      await tester.pumpAndSettle();
      expect(themeVm.themeMode, ThemeMode.dark);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(
        Theme.of(tester.element(find.byType(SettingsView))).scaffoldBackgroundColor,
        const Color(0xFF12161C),
      );
      expect(scaffold, isNotNull);
      expect(tester.takeException(), isNull);

      // Pilih Terang
      await tester.tap(find.byKey(const Key('theme_mode_light')));
      await tester.pumpAndSettle();
      expect(themeVm.themeMode, ThemeMode.light);
      expect(
        Theme.of(tester.element(find.byType(SettingsView))).brightness,
        Brightness.light,
      );

      // Pilih Ikuti Sistem
      await tester.tap(find.byKey(const Key('theme_mode_system')));
      await tester.pumpAndSettle();
      expect(themeVm.themeMode, ThemeMode.system);
    });

    testWidgets(
        'MyApp memuat tema gelap tersimpan saat start dan semua layar utama terbaca tanpa overflow',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        ThemeViewModel.storageKey: 'dark',
      });

      final themeVm = ThemeViewModel();
      await themeVm.loadSavedTheme();

      await tester.pumpWidget(MyApp(themeViewModel: themeVm));
      await tester.pump();
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      // Selesaikan timer splash sebelum test berakhir
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    });

    testWidgets('HomeView, ProfileView, dan ExploreView rapi di mode gelap',
        (tester) async {
      final themeVm = ThemeViewModel();
      await themeVm.setThemeMode(ThemeMode.dark);

      await tester.pumpWidget(
        _buildThemeTestApp(themeVm: themeVm, home: const HomeView()),
      );
      await tester.pump();
      expect(
        Theme.of(tester.element(find.byType(HomeView))).scaffoldBackgroundColor,
        const Color(0xFF12161C),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileView), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(ProfileView))).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Jelajahi'));
      await tester.pumpAndSettle();
      expect(find.byType(ExploreView), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(ExploreView))).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
