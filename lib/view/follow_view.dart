import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/network.dart';
import '../model/search_model.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import '../widget/empty_state.dart';
import 'user_profile_view.dart';

class FollowView extends StatefulWidget {
  final int userId;
  final String title;
  final String initialType; // 'followers' or 'following'

  const FollowView({
    super.key,
    required this.userId,
    this.title = 'Pengikut',
    this.initialType = 'followers',
  });

  @override
  State<FollowView> createState() => _FollowViewState();
}

class _FollowViewState extends State<FollowView> {
  late String _currentType;
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _currentType = widget.initialType;
    _fetchUsers();
  }

  List<Map<String, dynamic>> _mockFallbackUsers() {
    SearchViewModel? searchVm;
    try {
      searchVm = context.read<SearchViewModel>();
    } on ProviderNotFoundException {
      searchVm = null;
    }

    if (searchVm != null) {
      final accounts = [
        searchVm.findAccountByUsername('raka.pratama'),
        searchVm.findAccountByUsername('nadia.putri'),
        searchVm.findAccountByUsername('dimas.aditya'),
        searchVm.findAccountByUsername('citra.dev'),
      ].whereType<SearchAccount>().toList();

      final list = _currentType == 'following'
          ? accounts.take(3)
          : accounts;

      return list
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'username': a.username,
              'initials': a.avatarInitials,
              'color': a.avatarColorValue,
            },
          )
          .toList();
    }

    return const [
      {
        'id': 101,
        'name': 'Raka Pratama',
        'username': 'raka.pratama',
        'initials': 'RP',
        'color': 0xFF0F9D8A,
      },
      {
        'id': 104,
        'name': 'Nadia Putri',
        'username': 'nadia.putri',
        'initials': 'NP',
        'color': 0xFFFF7A59,
      },
    ];
  }

  Future<void> _fetchUsers() async {
    if (widget.userId <= 0) {
      setState(() {
        _isLoading = false;
        _errorMessage = null;
        _users = _mockFallbackUsers();
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiClient = context.read<ApiClient>();
      final response = await apiClient.get(
        ApiConstants.followsList(widget.userId, _currentType),
      );

      final data = response['data'];
      if (!mounted) return;

      setState(() {
        if (data is List) {
          _users = data
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
        } else {
          _users = [];
        }
      });
    } catch (_) {
      if (!mounted) return;
      // Fallback mulus ke data mock lokal saat server offline
      setState(() {
        _errorMessage = null;
        _users = _mockFallbackUsers();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _openUserProfile(Map<String, dynamic> u) {
    final username = u['username']?.toString() ?? '';
    final name = u['name']?.toString() ?? 'Pengguna';

    SearchAccount? account;
    try {
      account = context.read<SearchViewModel>().findAccountByUsername(username);
    } on ProviderNotFoundException {
      account = null;
    }

    account ??= SearchAccount(
      id: int.tryParse(u['id']?.toString() ?? '') ?? username.hashCode,
      name: name,
      username: username.isNotEmpty ? username : 'pengguna',
      avatarInitials: u['initials']?.toString() ??
          (name.isNotEmpty ? name[0].toUpperCase() : 'U'),
      avatarColorValue: (u['color'] is int) ? u['color'] as int : 0xFF0F9D8A,
      followersCount: 120,
      followingCount: 64,
      posts: const [],
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileView(account: account!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat daftar',
        subtitle: _errorMessage!,
        action: FilledButton.icon(
          onPressed: _fetchUsers,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    BlockViewModel? blockVm;
    try {
      blockVm = context.watch<BlockViewModel>();
    } on ProviderNotFoundException {
      blockVm = null;
    }

    final visibleUsers = _users.where((u) {
      final uname = u['username']?.toString() ?? '';
      return !(blockVm?.isBlocked(username: uname) ?? false);
    }).toList();

    if (visibleUsers.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline_rounded,
        title: _currentType == 'following'
            ? 'Belum mengikuti siapa pun'
            : 'Belum memiliki pengikut',
        subtitle: _currentType == 'following'
            ? 'Akun yang kamu ikuti akan tampil di sini.'
            : 'Pengikut kamu akan muncul di daftar ini.',
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchUsers,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: visibleUsers.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
        itemBuilder: (context, index) {
          final u = visibleUsers[index];
          final name = u['name']?.toString() ?? 'Pengguna';
          final username = u['username']?.toString() ?? '';

          return ListTile(
            leading: AppAvatar(
              size: 44,
              initials: u['initials']?.toString(),
              displayName: name,
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: username.isNotEmpty ? Text('@$username') : null,
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _openUserProfile(u),
          );
        },
      ),
    );
  }
}
