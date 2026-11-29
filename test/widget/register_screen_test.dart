// Widget test halaman daftar akun.
// Jalankan: flutter test test/widget/register_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('register akun baru langsung masuk sebagai anggota',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('register_name')), 'Budi');
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'budi@mail.com',
    );
    await tester.enterText(
      find.byKey(const Key('register_password')),
      'rahasia',
    );
    await tester.enterText(
        find.byKey(const Key('register_confirm')), 'rahasia');
    await tester.tap(find.byKey(const Key('register_button')));
    await tester.pumpAndSettle();

    // Pendaftar baru selalu anggota: ada menu Pinjaman Saya, tanpa menu admin.
    expect(navLabel('Pinjaman Saya'), findsOneWidget);
    expect(navLabel('Kelola Buku'), findsNothing);
  });

  testWidgets('konfirmasi password harus sama', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('register_password')),
      'rahasia',
    );
    await tester.enterText(
        find.byKey(const Key('register_confirm')), 'beda123');
    await tester.tap(find.byKey(const Key('register_button')));
    await tester.pump();

    expect(find.text('Password tidak sama'), findsOneWidget);
  });
}
