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
    // Inisial dari maksimal dua kata pertama nama, misalnya "Budi Santoso" -> BS.
    final words =
        user.name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words.isEmpty
        ? '?'
        : words.take(2).map((w) => w[0].toUpperCase()).join();
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header bergradasi: foto inisial, nama, email, dan role.
          Container(
            padding: EdgeInsets.fromLTRB(24, top + 32, 24, 32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, Colors.black, 0.35)!,
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white,
                  foregroundColor: scheme.primary,
                  child: Text(
                    initials,
                    style: textTheme.headlineMedium
                        ?.copyWith(color: scheme.primary),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user.name,
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Label role berbentuk pil transparan di atas gradasi.
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        user.isAdmin
                            ? Icons.admin_panel_settings
                            : Icons.person,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        user.roleLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.verified_user_outlined,
                        title: 'Hak akses',
                        subtitle: user.isAdmin
                            ? 'Mengelola data buku, melihat ringkasan koleksi, '
                                'dan memproses pengembalian semua anggota'
                            : 'Melihat katalog, meminjam, dan mengembalikan buku',
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      const _InfoRow(
                        icon: Icons.notifications_active_outlined,
                        title: 'Notifikasi pengumuman',
                        subtitle: 'Info dari admin muncul otomatis (Android)',
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      const _InfoRow(
                        icon: Icons.info_outline,
                        title: 'Tentang aplikasi',
                        subtitle: 'Versi 1.0.0',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed:
                      auth.isLoading ? null : () => _confirmSignOut(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    iconColor: scheme.error,
                    minimumSize: const Size.fromHeight(52),
                    side: BorderSide(
                      color: scheme.error.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris info di kartu profil: ikon dalam kotak berwarna, judul, keterangan.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: scheme.onPrimaryContainer),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
    );
  }
}
