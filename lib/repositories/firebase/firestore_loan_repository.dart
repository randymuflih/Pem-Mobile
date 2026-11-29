import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../models/loan.dart';
import '../loan_repository.dart';

/// Implementasi [LoanRepository] memakai **Cloud Firestore**.
///
/// Setiap peminjaman disimpan sebagai satu dokumen di koleksi `loans`:
/// ```
/// loans/{id}: { book_id, book_title, user_id, user_name,
///               borrowed_at, returned_at }
/// ```
/// Pinjam dan kembali memakai **transaction**, jadi perubahan stok buku dan
/// data peminjaman selalu tersimpan bersamaan (tidak mungkin hanya salah satu).
class FirestoreLoanRepository implements LoanRepository {
  FirestoreLoanRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _loans =>
      _firestore.collection('loans');

  CollectionReference<Map<String, dynamic>> get _books =>
      _firestore.collection('books');

  @override
  Future<List<Loan>> fetchLoans({String? userId}) async {
    // Anggota hanya mengambil miliknya sendiri. Filter ini wajib, karena
    // Security Rules menolak query yang bisa membaca data orang lain.
    final query =
        userId == null ? _loans : _loans.where('user_id', isEqualTo: userId);
    final snapshot = await query.get();
    // Diurutkan di aplikasi supaya tidak perlu membuat composite index.
    return snapshot.docs.map(_fromDoc).toList()
      ..sort((a, b) => b.borrowedAt.compareTo(a.borrowedAt));
  }

  @override
  Future<Loan> borrowBook({required Book book, required AppUser user}) async {
    try {
      // Satu anggota tidak boleh meminjam buku yang sama dua kali.
      final active = await _loans
          .where('user_id', isEqualTo: user.id)
          .where('book_id', isEqualTo: book.id)
          .where('returned_at', isNull: true)
          .limit(1)
          .get();
      if (active.docs.isNotEmpty) {
        throw const LoanException('Kamu masih meminjam buku ini.');
      }

      final bookRef = _books.doc(book.id);
      final loanRef = _loans.doc(); // ID dibuat otomatis.

      final result = await _firestore.runTransaction((transaction) async {
        // Stok dibaca ulang di dalam transaction agar akurat walaupun
        // banyak anggota meminjam di waktu yang sama.
        final bookDoc = await transaction.get(bookRef);
        if (!bookDoc.exists) return 'Buku tidak ditemukan.';
        final available = bookDoc.data()!['available'] as int;
        if (available <= 0) return 'Stok buku sedang habis.';

        final loan = Loan(
          id: loanRef.id,
          bookId: book.id,
          bookTitle: bookDoc.data()!['title'] as String,
          userId: user.id,
          userName: user.name,
          borrowedAt: DateTime.now(),
        );
        transaction.update(bookRef, {'available': available - 1});
        transaction.set(loanRef, _toData(loan));
        return loan;
      });

      // Pesan error dikembalikan sebagai String, lalu dilempar di sini.
      if (result is String) throw LoanException(result);
      return result as Loan;
    } on FirebaseException {
      throw const LoanException('Gagal meminjam buku. Coba lagi.');
    }
  }

  @override
  Future<Loan> returnBook(String loanId) async {
    try {
      final loanRef = _loans.doc(loanId);

      final result = await _firestore.runTransaction((transaction) async {
        final loanDoc = await transaction.get(loanRef);
        if (!loanDoc.exists) return 'Data peminjaman tidak ditemukan.';
        final loan = _fromDoc(loanDoc);
        if (loan.isReturned) return 'Buku sudah dikembalikan.';

        // Semua get harus dilakukan sebelum update di dalam transaction.
        final bookRef = _books.doc(loan.bookId);
        final bookDoc = await transaction.get(bookRef);

        final returned = loan.copyWith(returnedAt: DateTime.now());
        transaction.update(loanRef, {
          'returned_at': returned.returnedAt!.toIso8601String(),
        });
        // Jika buku sudah dihapus admin, cukup tandai peminjaman selesai.
        if (bookDoc.exists) {
          final available = bookDoc.data()!['available'] as int;
          transaction.update(bookRef, {'available': available + 1});
        }
        return returned;
      });

      if (result is String) throw LoanException(result);
      return result as Loan;
    } on FirebaseException {
      throw const LoanException('Gagal mengembalikan buku. Coba lagi.');
    }
  }

  Loan _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Loan.fromMap({'id': doc.id, ...doc.data()!});

  Map<String, dynamic> _toData(Loan loan) => loan.toMap()..remove('id');
}
