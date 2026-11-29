import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// Profil pengguna yang sedang login: nama, email, role, dan tombol logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      // Setelah logout, AuthProvider memberi tahu UI sehingga aplikasi
      // otomatis kembali ke halaman login.
      await context.read<AuthProvider>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final initial = user.name.trim().isEmpty ? '?' : user.name.trim()[0];

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text(
                initial.toUpperCase(),
                style: textTheme.headlineMedium,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            user.name,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Center(
            child: Chip(
              avatar: Icon(
                user.isAdmin ? Icons.admin_panel_settings : Icons.person,
                size: 18,
              ),
              label: Text(user.roleLabel),
              side: BorderSide.none,
              backgroundColor: user.isAdmin
                  ? scheme.tertiaryContainer
                  : scheme.secondaryContainer,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email'),
                  subtitle: Text(user.email),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('Hak akses'),
                  subtitle: Text(
                    user.isAdmin
                        ? 'Mengelola data buku, melihat ringkasan koleksi, '
                            'dan memproses pengembalian semua anggota'
                        : 'Melihat katalog, meminjam, dan mengembalikan buku',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: auth.isLoading ? null : () => _confirmSignOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
