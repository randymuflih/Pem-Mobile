// Widget test untuk tampilan baru: halaman Detail buku dan tema aplikasi.
// Jalankan: flutter test test/widget/book_detail_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/theme/app_theme.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('anggota membuka detail buku lalu meminjam dari sana',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'anggota@perpus.com', 'anggota123');

    await tester.tap(find.text('Laskar Pelangi'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Buku'), findsOneWidget);
    expect(find.text('Stok'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);

    await tester.tap(find.text('Pinjam buku ini'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Berhasil meminjam'), findsOneWidget);
    // Setelah dipinjam, tombol berganti menjadi chip "Dipinjam".
    expect(find.text('Pinjam buku ini'), findsNothing);
    expect(find.text('Dipinjam'), findsWidgets);
  });

  testWidgets('admin melihat detail buku tanpa tombol pinjam', (tester) async {
    await tester.pumpWidget(buildApp());
    await login(tester, 'admin@perpus.com', 'admin123');

    await tester.tap(find.text('Laskar Pelangi'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Buku'), findsOneWidget);
    expect(find.text('Pinjam buku ini'), findsNothing);
  });

  testWidgets(
      'aplikasi memakai tema teal, font Plus Jakarta Sans, '
      'dan mendukung mode gelap', (tester) async {
    await tester.pumpWidget(buildApp());
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.theme!.textTheme.bodyMedium!.fontFamily, AppTheme.fontFamily);
    expect(app.darkTheme!.brightness, Brightness.dark);
    expect(app.themeMode, ThemeMode.system);
  });
}
