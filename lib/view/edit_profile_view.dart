import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../widget/profile_avatar_picker.dart';

class EditProfileView extends StatefulWidget {
  final ImagePicker? imagePicker;

  const EditProfileView({
    super.key,
    this.imagePicker,
  });

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final String _initialUsername;

  Uint8List? _selectedAvatarBytes;
  String? _selectedAvatarFilename;
  bool _hasNewSelectedAvatar = false;
  String? _existingAvatarUrl;
  String? _photoError;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();

    final loggedInUser = context.read<LoginViewModel>().user;
    final profileVm = context.read<ProfileViewModel>();
    final profile = profileVm.currentProfile(loggedInUser);

    _initialUsername = profile.username;
    _nameController = TextEditingController(text: profile.name);
    _usernameController = TextEditingController(text: profile.username);
    _selectedAvatarBytes = profileVm.avatarBytesFor(loggedInUser);
    _existingAvatarUrl = profileVm.avatarNetworkUrl(
      profile,
      loggedInUser: loggedInUser,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isPickingPhoto) return;
    setState(() {
      _isPickingPhoto = true;
    });

    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      // User membatalkan pemilihan gambar
      if (pickedFile == null) {
        return;
      }

      final bytes = await pickedFile.readAsBytes();
      final fileName =
          pickedFile.name.isNotEmpty ? pickedFile.name : pickedFile.path;
      final validationError = ProfileViewModel.validateAvatarFile(
        fileName: fileName,
        mimeType: pickedFile.mimeType,
        sizeInBytes: bytes.length,
        bytes: bytes,
      );

      if (!mounted) return;

      if (validationError != null) {
        setState(() {
          _photoError = validationError;
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(validationError)),
        );
        return;
      }

      setState(() {
        _selectedAvatarBytes = bytes;
        _selectedAvatarFilename = ProfileViewModel.resolveUploadFilename(
          fileName: fileName,
          mimeType: pickedFile.mimeType,
          bytes: bytes,
        );
        _hasNewSelectedAvatar = true;
        _photoError = null;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code.toLowerCase();
      final msg = e.message?.toLowerCase() ?? '';
      final isPermissionDenied = code.contains('denied') ||
          code.contains('permission') ||
          msg.contains('denied') ||
          msg.contains('permission');

      final errorMessage = isPermissionDenied
          ? 'Izin akses galeri ditolak. Silakan aktifkan izin di pengaturan.'
          : 'Gagal mengakses galeri. Silakan coba lagi.';

      setState(() {
        _photoError = errorMessage;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    } catch (_) {
      if (!mounted) return;
      const errorMessage = 'Terjadi kesalahan saat memilih foto.';
      setState(() {
        _photoError = errorMessage;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(errorMessage)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingPhoto = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final loginVm = context.read<LoginViewModel>();
    final homeVm = context.read<HomeViewModel>();
    final profileVm = context.read<ProfileViewModel>();

    if (profileVm.isSaving) return;

    final success = await profileVm.saveProfile(
      name: _nameController.text,
      username: _usernameController.text,
      newAvatarBytes: _hasNewSelectedAvatar ? _selectedAvatarBytes : null,
      avatarFilename: _selectedAvatarFilename,
      loginViewModel: loginVm,
      homeViewModel: homeVm,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.pop(context);
    } else {
      final error = profileVm.errorMessage ?? 'Gagal memperbarui profil.';
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedInUser = context.watch<LoginViewModel>().user;
    final allPosts = context.watch<HomeViewModel>().posts;
    final profileVm = context.watch<ProfileViewModel>();
    final currentProfile = profileVm.currentProfile(loggedInUser);
    final otherUsernames = profileVm.otherUsernames(currentProfile, allPosts);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ProfileAvatarPicker(
                    previewBytes: _selectedAvatarBytes,
                    existingAvatarUrl: _existingAvatarUrl,
                    errorText: _photoError,
                    onPickPhoto: profileVm.isSaving ? null : _pickPhoto,
                  ),
                ),
                const Gap(24),
                TextFormField(
                  controller: _nameController,
                  enabled: !profileVm.isSaving,
                  maxLength: ProfileViewModel.maxNameLength,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    hintText: 'Masukkan nama lengkap',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: ProfileViewModel.validateName,
                ),
                const Gap(16),
                TextFormField(
                  controller: _usernameController,
                  enabled: !profileVm.isSaving,
                  maxLength: ProfileViewModel.maxUsernameLength,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    hintText: 'contoh: budi.santoso_1',
                    prefixText: '@',
                    helperText:
                        'Kosongkan perubahan jika tidak ingin mengganti username (jika diubah: 3-20 karakter huruf kecil, angka, titik, underscore)',
                    helperMaxLines: 2,
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (value) => ProfileViewModel.validateUsername(
                    value,
                    initialUsername: _initialUsername,
                    otherUsernames: otherUsernames,
                  ),
                ),
                const Gap(28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            profileVm.isSaving ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: FilledButton(
                        onPressed: profileVm.isSaving ? null : _saveProfile,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: profileVm.isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
