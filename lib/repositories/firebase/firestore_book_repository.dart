import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/book.dart';
import '../book_repository.dart';

/// Implementasi [BookRepository] memakai **Cloud Firestore**.
///
/// Setiap buku disimpan sebagai satu dokumen di koleksi `books`:
/// ```
/// books/{id}: { title, author, stock, available, cover_url? }
/// ```
/// ID dokumen dibuat otomatis oleh Firestore.
class FirestoreBookRepository implements BookRepository {
  FirestoreBookRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _books =>
      _firestore.collection('books');

  @override
  Future<List<Book>> fetchBooks() async {
    final snapshot = await _books.get();
    // Diurutkan di aplikasi (bukan orderBy) supaya tidak membedakan
    // huruf besar dan kecil.
    return snapshot.docs.map(_fromDoc).toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  @override
  Future<Book?> getBook(String id) async {
    final doc = await _books.doc(id).get();
    return doc.exists ? _fromDoc(doc) : null;
  }

  @override
  Future<Book> addBook({
    required String title,
    required String author,
    required int stock,
    String? coverUrl,
  }) async {
    final data = <String, dynamic>{
      'title': title.trim(),
      'author': author.trim(),
      'stock': stock,
      'available': stock, // Buku baru: semua eksemplar tersedia.
      if (coverUrl != null) 'cover_url': coverUrl,
    };
    final ref = await _books.add(data);
    return Book.fromMap({'id': ref.id, ...data});
  }

  /// Menyimpan perubahan judul, penulis, stok, dan sampul.
  ///
  /// Memakai transaction: jumlah yang sedang dipinjam dihitung ulang dari
  /// data terbaru di server, karena bisa saja ada anggota yang meminjam
  /// saat admin sedang mengisi form.
  @override
  Future<Book> updateBook(Book book) {
    final ref = _books.doc(book.id);
    return _firestore.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      if (!doc.exists) throw StateError('Buku tidak ditemukan.');
      final latest = _fromDoc(doc);

      final borrowed = latest.stock - latest.available;
      final stock = book.stock < borrowed ? borrowed : book.stock;
      final updated = latest.copyWith(
        title: book.title,
        author: book.author,
        stock: stock,
        available: stock - borrowed,
        coverUrl: book.coverUrl,
        removeCover: book.coverUrl == null,
      );
      transaction.update(ref, {
        ..._toData(updated),
        // `update` hanya mengganti field yang dikirim, jadi sampul yang
        // dihapus harus dihapus juga dari dokumen secara eksplisit.
        if (updated.coverUrl == null) 'cover_url': FieldValue.delete(),
      });
      return updated;
    });
  }

  @override
  Future<void> deleteBook(String id) => _books.doc(id).delete();

  Book _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Book.fromMap({'id': doc.id, ...doc.data()!});

  /// Data yang disimpan ke Firestore. `id` tidak ikut disimpan karena
  /// sudah menjadi ID dokumen.
  Map<String, dynamic> _toData(Book book) => book.toMap()..remove('id');
}
