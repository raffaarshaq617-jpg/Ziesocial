import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import 'home_view.dart';
import 'login_view.dart';

/// Halaman Splash untuk memeriksa sesi login tersimpan sebelum masuk aplikasi.
class SplashView extends StatefulWidget {
  final Duration delay;

  const SplashView({
    super.key,
    this.delay = const Duration(milliseconds: 500),
  });

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSession();
    });
  }

  Future<void> _checkSession() async {
    final loginVm = context.read<LoginViewModel>();
    final profileVm = context.read<ProfileViewModel>();

    final results = await Future.wait([
      loginVm.loadSession(),
      Future<void>.delayed(widget.delay),
    ]);

    if (!mounted) return;
    final hasSession = results.first as bool;
    final userId = loginVm.user?.id ?? 0;
    await profileVm.loadPrivateStatus(userId);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => hasSession ? const HomeView() : const LoginView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 42,
                  color: Colors.white,
                ),
              ),
              const Gap(18),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ZieSocial',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                  ),
                  const Gap(4),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colorScheme.secondary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
              const Gap(6),
              Text(
                'Berbagi cerita dengan ruang yang lebih tenang',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const Gap(28),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
