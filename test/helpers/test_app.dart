import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/app.dart';
import 'package:perpustakaan_mini/repositories/local/local_auth_repository.dart';
import 'package:perpustakaan_mini/repositories/local/local_book_repository.dart';
import 'package:perpustakaan_mini/repositories/local/local_loan_repository.dart';

/// Membangun aplikasi dengan repository lokal tanpa delay untuk testing.
Widget buildApp() {
  final bookRepository = LocalBookRepository(latency: Duration.zero);
  return PerpustakaanApp(
    authRepository: LocalAuthRepository(latency: Duration.zero),
    bookRepository: bookRepository,
    loanRepository: LocalLoanRepository(
      bookRepository: bookRepository,
      latency: Duration.zero,
    ),
  );
}

/// Mengisi form login lalu menekan tombol Masuk.
Future<void> login(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login_email')), email);
  await tester.enterText(find.byKey(const Key('login_password')), password);
  await tester.tap(find.byKey(const Key('login_button')));
  await tester.pumpAndSettle();
}

/// Mencari label menu di navigasi bawah (bukan judul halaman).
Finder navLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
