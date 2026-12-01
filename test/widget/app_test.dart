// Widget test alur aplikasi dari awal: login, menu per role, pinjam,
// kembalikan, dan logout. Memakai repository lokal (tanpa Firebase).
// Jalankan: flutter test test/widget/app_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('menampilkan halaman login saat belum masuk', (tester) async {
    await tester.pumpWidget(buildApp());

    expect(find.text('Perpustakaan Mini'), findsOneWidget);
    expect(find.byKey(const Key('login_button')), findsOneWidget);
  });

  testWidgets('validasi form login saat field kosong', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('validasi format email dan panjang password', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.enterText(find.byKey(const Key('login_email')), 'bukan-email');
    await tester.enterText(find.byKey(const Key('login_password')), '123');
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
  });

  testWidgets('menampilkan pesan error jika password salah', (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'admin@perpus.com', 'salah123');

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.byKey(const Key('login_button')), findsOneWidget);
  });

  testWidgets('admin melihat menu admin dan tidak bisa meminjam',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'admin@perpus.com', 'admin123');

    expect(navLabel('Kelola Buku'), findsOneWidget);
    expect(navLabel('Peminjaman'), findsOneWidget);
    expect(navLabel('Pinjaman Saya'), findsNothing);
    expect(find.text('Pinjam'), findsNothing);
  });

  testWidgets('anggota melihat tombol Pinjam tanpa menu admin', (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'anggota@perpus.com', 'anggota123');

    expect(navLabel('Pinjaman Saya'), findsOneWidget);
    expect(navLabel('Kelola Buku'), findsNothing);
    expect(find.text('Pinjam'), findsNWidgets(3)); // 3 buku contoh
  });

  testWidgets('anggota meminjam lalu mengembalikan buku', (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'anggota@perpus.com', 'anggota123');

    // Pinjam buku pertama.
    await tester.tap(find.text('Pinjam').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Berhasil meminjam'), findsOneWidget);
    expect(find.text('Dipinjam'), findsOneWidget);
    expect(find.text('Pinjam'), findsNWidgets(2));

    // Buku muncul di Pinjaman Saya, tab Dipinjam.
    await tester.tap(navLabel('Pinjaman Saya'));
    await tester.pumpAndSettle();
    expect(find.text('Dipinjam (1)'), findsOneWidget);

    // Kembalikan: pindah ke tab Riwayat.
    await tester.tap(find.text('Kembalikan'));
    await tester.pumpAndSettle();
    expect(find.text('Dipinjam (0)'), findsOneWidget);
    expect(find.text('Riwayat (1)'), findsOneWidget);

    // Di katalog, buku bisa dipinjam lagi.
    await tester.tap(navLabel('Katalog'));
    await tester.pumpAndSettle();
    expect(find.text('Pinjam'), findsNWidgets(3));
  });

  testWidgets('logout kembali ke halaman login', (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'anggota@perpus.com', 'anggota123');

    await tester.tap(navLabel('Profil'));
    await tester.pumpAndSettle();
    // Tombol Keluar ada di bawah header profil; gulir dulu sampai terlihat.
    await tester.ensureVisible(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    // Konfirmasi di dialog.
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_button')), findsOneWidget);
  });
}
