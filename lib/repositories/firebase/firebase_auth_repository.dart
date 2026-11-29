import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/app_user.dart';
import '../auth_repository.dart';

/// Implementasi [AuthRepository] memakai Firebase.
///
/// - Email dan password disimpan serta dicek oleh **Firebase Authentication**.
/// - Nama dan role disimpan di **Firestore**, koleksi `users`, dengan ID
///   dokumen sama dengan UID dari Firebase Authentication.
///
/// Provider dan UI tidak tahu bahwa yang dipakai adalah Firebase, karena
/// keduanya hanya mengenal kontrak [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Data pengguna yang sedang login (termasuk role dari Firestore).
  AppUser? _currentUser;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  AppUser? get currentUser => _currentUser;

  /// Memulihkan sesi login sebelumnya saat aplikasi dibuka.
  ///
  /// Firebase menyimpan sesi login, jadi pengguna tidak perlu login ulang.
  /// Dipanggil sekali di `main()` sebelum aplikasi tampil.
  Future<void> restoreSession() async {
    // Menunggu Firebase selesai membaca sesi yang tersimpan
    // (di versi web proses ini tidak langsung selesai).
    final user = await _auth.authStateChanges().first;
    if (user == null) return;
    try {
      _currentUser = await _loadProfile(user);
    } catch (_) {
      // Profil gagal dibaca, misalnya tidak ada internet: minta login ulang.
      await _auth.signOut();
      _currentUser = null;
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _currentUser = await _loadProfile(credential.user!);
      return _currentUser!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e));
    } on FirebaseException {
      // Login berhasil tetapi profil gagal dibaca dari Firestore.
      await _auth.signOut();
      throw const AuthException('Gagal memuat data akun. Coba lagi.');
    }
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Authorization: pendaftar baru selalu menjadi anggota, bukan admin.
      // Role admin hanya bisa diberikan lewat Firebase Console.
      final user = AppUser(
        id: credential.user!.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
      );
      await _users.doc(user.id).set({
        'name': user.name,
        'email': user.email,
        'role': user.role.name,
      });

      _currentUser = user; // Langsung login setelah daftar.
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e));
    } on FirebaseException {
      throw const AuthException('Gagal menyimpan data akun. Coba lagi.');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
  }

  /// Membaca nama dan role pengguna dari Firestore (`users/{uid}`).
  Future<AppUser> _loadProfile(User user) async {
    final snapshot = await _users.doc(user.uid).get();
    final data = snapshot.data();
    if (data == null) {
      // Akun ada di Authentication tetapi belum punya profil
      // (misalnya dibuat manual di Console): dianggap anggota.
      return AppUser(
        id: user.uid,
        name: user.displayName ?? user.email ?? 'Pengguna',
        email: user.email ?? '',
      );
    }
    return AppUser.fromMap({'id': user.uid, ...data});
  }

  /// Mengubah kode error Firebase menjadi pesan berbahasa Indonesia.
  String _messageFor(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'invalid-email' =>
        'Email atau password salah.',
      'email-already-in-use' => 'Email sudah terdaftar.',
      'weak-password' => 'Password terlalu lemah, minimal 6 karakter.',
      'too-many-requests' =>
        'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.',
      'network-request-failed' => 'Tidak ada koneksi internet.',
      _ => 'Terjadi kesalahan (${e.code}). Coba lagi.',
    };
  }
}
