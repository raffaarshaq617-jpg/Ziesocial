import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/main.dart';
import 'package:ziesocial/view/login_view.dart';
import 'package:ziesocial/view/splash_view.dart';

void main() {
  testWidgets(
      'App renders SplashView then routes to LoginView when no session and formats ClientException cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());

    expect(find.byType(SplashView), findsOneWidget);
    expect(find.text('ZieSocial'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    expect(
      ApiClient.formatError(
        Exception('Email tidak ditemukan.'),
      ),
      'Email tidak ditemukan.',
    );
    expect(
      ApiClient.formatError(
        'ClientException: Failed to fetch, uri=http://localhost/ziesocial/api/auth/login.php',
      ),
      'Tidak dapat terhubung ke server. Pastikan server lokal (Apache/XAMPP) aktif.',
    );
  });
}
