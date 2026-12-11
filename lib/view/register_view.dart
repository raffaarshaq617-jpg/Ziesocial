import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../viewmodel/register_viewmodel.dart';
import '../widget/app_button.dart';
import '../widget/app_card.dart';
import '../widget/app_text_field.dart';
import 'home_view.dart';
import 'login_view.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if ([name, username, email, password].any((value) => value.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua field wajib diisi.')),
      );
      return;
    }

    final success = await context.read<RegisterViewModel>().register(
          name: name,
          username: username,
          email: email,
          password: password,
        );

    if (!mounted) return;

    if (success) {
      final message = context.read<RegisterViewModel>().successMessage ??
          'Registrasi berhasil.';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginView()),
      );
    } else {
      final errorMessage = context.read<RegisterViewModel>().errorMessage ??
          'Registrasi gagal.';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<RegisterViewModel>().isLoading;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Buat Akun',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const Gap(6),
                  Text(
                    'Daftar untuk mulai menggunakan ZieSocial',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const Gap(24),
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _nameController,
                          labelText: 'Nama Lengkap',
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        const Gap(14),
                        AppTextField(
                          controller: _usernameController,
                          labelText: 'Username',
                          prefixIcon: const Icon(Icons.alternate_email_rounded),
                        ),
                        const Gap(14),
                        AppTextField(
                          controller: _emailController,
                          labelText: 'Email',
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const Gap(14),
                        AppTextField(
                          controller: _passwordController,
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          obscureText: true,
                        ),
                        const Gap(20),
                        AppButton(
                          text: 'Daftar',
                          isLoading: isLoading,
                          onPressed: _register,
                        ),
                      ],
                    ),
                  ),
                  const Gap(16),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginView(),
                        ),
                      );
                    },
                    child: const Text('Sudah punya akun? Login'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeView(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Lihat Postingan Langsung (Home)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
