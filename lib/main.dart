import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_theme.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/splash_view.dart';
import 'package:ziesocial/viewmodel/archive_viewmodel.dart';
import 'package:ziesocial/viewmodel/block_viewmodel.dart';
import 'package:ziesocial/viewmodel/bookmark_viewmodel.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/create_post_viewmodel.dart';
import 'package:ziesocial/viewmodel/explore_viewmodel.dart';
import 'package:ziesocial/viewmodel/follow_viewmodel.dart';
import 'package:ziesocial/viewmodel/hapus_postingan_viewmodel.dart';
import 'package:ziesocial/viewmodel/home_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/notification_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/reels_viewmodel.dart';
import 'package:ziesocial/viewmodel/register_viewmodel.dart';
import 'package:ziesocial/viewmodel/repost_viewmodel.dart';
import 'package:ziesocial/viewmodel/search_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/viewmodel/theme_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MyApp.initTheme();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  static final ApiClient _apiClient = ApiClient();
  static final ThemeViewModel _themeViewModel = ThemeViewModel();

  static Future<void> initTheme() => _themeViewModel.loadSavedTheme();

  final ThemeViewModel? themeViewModel;

  const MyApp({super.key, this.themeViewModel});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ApiClient tersedia global (dipakai CommentSheet, dsb.)
        Provider<ApiClient>.value(value: _apiClient),
        // RegisterViewModel nganggo apiClient
        ChangeNotifierProvider(create: (_) => RegisterViewModel(_apiClient)),
        // LoginViewModel nganggo apiClient (Sanes LoginView!)
        ChangeNotifierProvider(create: (_) => LoginViewModel(_apiClient)),
        // CreatePostViewModel nganggo apiClient (Sanes CreatePostView!)
        ChangeNotifierProvider(
          create: (_) => CreatePostViewModel(_apiClient),
        ),
        // HomeViewModel nganggo apiClient
        ChangeNotifierProvider(create: (_) => HomeViewModel(_apiClient)),
        // HapusPostinganViewModel nganggo apiClient
        ChangeNotifierProvider(
          create: (_) => HapusPostinganViewModel(_apiClient),
        ),
        // FollowViewModel nganggo apiClient
        ChangeNotifierProvider(create: (_) => FollowViewModel(_apiClient)),
        // ProfileViewModel untuk halaman Profil & Edit Profil
        ChangeNotifierProvider(
          create: (_) =>
              ProfileViewModel(apiClient: _apiClient)..loadPrivateStatus(),
        ),
        // ChatViewModel untuk daftar chat & percakapan (data mock lokal)
        ChangeNotifierProvider(create: (_) => ChatViewModel()),
        // NotificationViewModel untuk daftar notifikasi (data mock lokal)
        ChangeNotifierProvider(create: (_) => NotificationViewModel()),
        // SearchViewModel untuk pencarian akun & postingan (data mock lokal)
        ChangeNotifierProvider(create: (_) => SearchViewModel()),
        // StoryViewModel untuk baris story & status sudah dilihat (data mock lokal)
        ChangeNotifierProvider(create: (_) => StoryViewModel()),
        // ReelsViewModel untuk feed vertikal Reels (data mock lokal)
        ChangeNotifierProvider(create: (_) => ReelsViewModel()),
        // RepostViewModel untuk repost & kutip dengan komentar (data mock lokal)
        ChangeNotifierProvider(create: (_) => RepostViewModel()),
        // ExploreViewModel untuk halaman Explore masonry & filter kategori (data mock lokal)
        ChangeNotifierProvider(create: (_) => ExploreViewModel()),
        // BookmarkViewModel untuk postingan tersimpan (data mock lokal)
        ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
        // ArchiveViewModel untuk arsip & pemulihan postingan (data mock lokal)
        ChangeNotifierProvider(create: (_) => ArchiveViewModel()),
        // BlockViewModel untuk blokir & buka blokir akun (data mock lokal)
        ChangeNotifierProvider(create: (_) => BlockViewModel()),
        // ThemeViewModel untuk mode terang / gelap / sistem (persisten via shared_preferences)
        ChangeNotifierProvider<ThemeViewModel>.value(
          value: themeViewModel ?? _themeViewModel,
        ),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, themeVm, _) {
          return MaterialApp(
            title: 'ZieSocial',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeVm.themeMode,
            home: const SplashView(),
          );
        },
      ),
    );
  }
}