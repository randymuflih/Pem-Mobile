// Widget test untuk menu per role (Authorization di sisi UI),
// katalog, dan profil.
// Jalankan: flutter test test/widget/home_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/providers/auth_provider.dart';
import 'package:perpustakaan_mini/providers/book_provider.dart';
import 'package:perpustakaan_mini/providers/loan_provider.dart';
import 'package:perpustakaan_mini/repositories/local/local_auth_repository.dart';
import 'package:perpustakaan_mini/repositories/local/local_book_repository.dart';
import 'package:perpustakaan_mini/repositories/local/local_loan_repository.dart';
import 'package:perpustakaan_mini/screens/home_screen.dart';
import 'package:provider/provider.dart';

/// Login dengan akun demo LocalAuthRepository, lalu tampilkan HomeScreen.
Future<void> pumpHome(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  final auth = AuthProvider(LocalAuthRepository(latency: Duration.zero));
  // runAsync: signIn memakai Future.delayed, yang tidak akan selesai di
  // "waktu palsu" widget test kecuali dijalankan dengan waktu sungguhan.
  await tester.runAsync(() => auth.signIn(email, password));
  final bookRepository = LocalBookRepository(latency: Duration.zero);
  final books = BookProvider(bookRepository)..updateUser(auth.user);
  final loans = LoanProvider(
    LocalLoanRepository(bookRepository: bookRepository, latency: Duration.zero),
  )..updateUser(auth.user);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: books),
        ChangeNotifierProvider.value(value: loans),
      ],
      child: const MaterialApp(home: HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Finder navLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

void main() {
  testWidgets('anggota melihat menu Katalog, Pinjaman Saya, dan Profil',
      (tester) async {
    await pumpHome(
      tester,
      email: 'anggota@perpus.com',
      password: 'anggota123',
    );

    expect(navLabel('Katalog'), findsOneWidget);
    expect(navLabel('Pinjaman Saya'), findsOneWidget);
    expect(navLabel('Profil'), findsOneWidget);
    expect(navLabel('Kelola Buku'), findsNothing);
    expect(navLabel('Peminjaman'), findsNothing);
  });

  testWidgets('admin melihat menu tambahan Kelola Buku dan Peminjaman',
      (tester) async {
    await pumpHome(tester, email: 'admin@perpus.com', password: 'admin123');

    expect(navLabel('Katalog'), findsOneWidget);
    expect(navLabel('Kelola Buku'), findsOneWidget);
    expect(navLabel('Peminjaman'), findsOneWidget);
    expect(navLabel('Profil'), findsOneWidget);
    expect(navLabel('Pinjaman Saya'), findsNothing);
  });

  testWidgets('katalog menampilkan buku dan bisa dicari', (tester) async {
    await pumpHome(
      tester,
      email: 'anggota@perpus.com',
      password: 'anggota123',
    );

    expect(find.text('Laskar Pelangi'), findsOneWidget);
    expect(find.text('Clean Code'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'andrea');
    await tester.pumpAndSettle();

    expect(find.text('Laskar Pelangi'), findsOneWidget);
    expect(find.text('Clean Code'), findsNothing);
  });

  testWidgets('profil menampilkan nama dan role', (tester) async {
    await pumpHome(tester, email: 'admin@perpus.com', password: 'admin123');

    await tester.tap(navLabel('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Admin Perpustakaan'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('admin@perpus.com'), findsOneWidget);
  });
}
