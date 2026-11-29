import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'repositories/firebase/firebase_auth_repository.dart';
import 'repositories/local/local_book_repository.dart';
import 'repositories/local/local_loan_repository.dart';

/// Titik awal aplikasi.
///
/// Di sini ditentukan sumber data yang dipakai:
/// - Login dan daftar memakai Firebase Authentication.
/// - Data buku dan peminjaman masih lokal (di memori) untuk sementara,
///   lalu dipindahkan ke Firestore di langkah berikutnya.
Future<void> main() async {
  // Wajib dipanggil sebelum kode async apa pun di main().
  WidgetsFlutterBinding.ensureInitialized();

  // Konfigurasi project (Android/Web) dibuat otomatis oleh `flutterfire configure`
  // dan disimpan di lib/firebase_options.dart.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Pulihkan sesi login sebelumnya supaya tidak perlu login ulang.
  final authRepository = FirebaseAuthRepository();
  await authRepository.restoreSession();

  // BookRepository dipakai bersama karena LoanRepository perlu mengubah stok buku.
  final bookRepository = LocalBookRepository();

  runApp(
    PerpustakaanApp(
      authRepository: authRepository,
      bookRepository: bookRepository,
      loanRepository: LocalLoanRepository(bookRepository: bookRepository),
    ),
  );
}
