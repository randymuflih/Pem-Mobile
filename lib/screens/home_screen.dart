import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'catalog_screen.dart';
import 'profile_screen.dart';

/// Satu menu di navigasi bawah: ikon, label, dan halaman yang ditampilkan.
class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.page,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Widget page;
}

/// Halaman utama setelah login.
///
/// Authorization di sisi UI: daftar menu dibedakan berdasarkan role.
/// - Anggota : Katalog, Profil
/// - Admin   : Katalog, Kelola Buku, Profil
///
/// Menyembunyikan menu saja tidak cukup untuk keamanan. Aturan akses tetap
/// dicek lagi di provider (`BookProvider._ensureAdmin`) dan di Firestore
/// Security Rules.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0; // Menu yang sedang dibuka.

  List<_MenuItem> _menusFor({required bool isAdmin}) {
    return [
      const _MenuItem(
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book,
        label: 'Katalog',
        page: CatalogScreen(),
      ),
      if (isAdmin)
        const _MenuItem(
          icon: Icons.edit_note_outlined,
          selectedIcon: Icons.edit_note,
          label: 'Kelola Buku',
          page: _ComingSoon(title: 'Kelola Buku'),
        ),
      const _MenuItem(
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        label: 'Profil',
        page: ProfileScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // select: hanya rebuild jika role berubah, bukan setiap AuthProvider berubah.
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    final menus = _menusFor(isAdmin: isAdmin);

    // Jaga-jaga jika jumlah menu berkurang (misalnya role berganti).
    final index = _index.clamp(0, menus.length - 1);

    return Scaffold(
      // IndexedStack menjaga state tiap halaman (posisi scroll, pencarian)
      // saat berpindah menu.
      body: IndexedStack(
        index: index,
        children: [for (final m in menus) m.page],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final m in menus)
            NavigationDestination(
              icon: Icon(m.icon),
              selectedIcon: Icon(m.selectedIcon),
              label: m.label,
            ),
        ],
      ),
    );
  }
}

/// Halaman sementara untuk menu admin yang belum dibuat.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('Segera hadir')),
    );
  }
}
