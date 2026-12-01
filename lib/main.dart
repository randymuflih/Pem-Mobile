import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'repositories/firebase/firebase_auth_repository.dart';
import 'repositories/firebase/firestore_book_repository.dart';
import 'repositories/firebase/firestore_loan_repository.dart';
import 'services/notification_service.dart';

/// Titik awal aplikasi.
///
/// Di sini ditentukan sumber data yang dipakai:
/// - Login dan daftar memakai Firebase Authentication.
/// - Data pengguna, buku, dan peminjaman disimpan di Cloud Firestore.
/// - Push notification memakai Firebase Cloud Messaging (khusus Android).
///
/// Versi lokal (di memori) tetap ada di `repositories/local/` dan dipakai
/// oleh test, jadi test tidak butuh internet.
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

  final notificationService =
      NotificationService.isSupported ? NotificationService() : null;

  runApp(
    PerpustakaanApp(
      authRepository: authRepository,
      bookRepository: FirestoreBookRepository(),
      loanRepository: FirestoreLoanRepository(),
      notifications: notificationService?.foregroundMessages,
    ),
  );

  // Minta izin notifikasi dan berlangganan topik setelah aplikasi tampil.
  // Tidak di-await supaya aplikasi tidak tertahan menunggu jaringan.
  if (notificationService != null) unawaited(notificationService.init());
}
