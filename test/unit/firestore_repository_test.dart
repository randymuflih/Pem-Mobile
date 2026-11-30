import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/models/app_user.dart';
import 'package:perpustakaan_mini/repositories/firebase/firestore_book_repository.dart';
import 'package:perpustakaan_mini/repositories/firebase/firestore_loan_repository.dart';
import 'package:perpustakaan_mini/repositories/loan_repository.dart';

/// Test repository Firestore memakai `FakeFirebaseFirestore`, yaitu
/// Firestore tiruan di memori. Test berjalan tanpa internet dan tanpa
/// menyentuh database asli.
void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreBookRepository books;
  late FirestoreLoanRepository loans;

  const budi = AppUser(id: 'u-budi', name: 'Budi', email: 'budi@mail.com');
  const sari = AppUser(id: 'u-sari', name: 'Sari', email: 'sari@mail.com');

  setUp(() {
    firestore = FakeFirebaseFirestore();
    books = FirestoreBookRepository(firestore: firestore);
    loans = FirestoreLoanRepository(firestore: firestore);
  });

  group('FirestoreBookRepository', () {
    test('addBook menyimpan buku dengan available = stock', () async {
      final book = await books.addBook(
        title: ' Laskar Pelangi ',
        author: 'Andrea Hirata',
        stock: 3,
      );

      final doc = await firestore.collection('books').doc(book.id).get();
      expect(doc.data(), {
        'title': 'Laskar Pelangi',
        'author': 'Andrea Hirata',
        'stock': 3,
        'available': 3,
      });
    });

    test('fetchBooks mengurutkan judul tanpa membedakan huruf besar', () async {
      await books.addBook(title: 'clean Code', author: 'A', stock: 1);
      await books.addBook(title: 'Bumi Manusia', author: 'B', stock: 1);

      final result = await books.fetchBooks();
      expect(result.map((b) => b.title), ['Bumi Manusia', 'clean Code']);
    });

    test('updateBook menghitung ulang available dari jumlah yang dipinjam',
        () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 3);
      await loans.borrowBook(book: book, user: budi);

      // Form admin masih memakai data lama (available 3), stok diubah ke 5.
      final updated = await books.updateBook(book.copyWith(stock: 5));

      expect(updated.stock, 5);
      expect(updated.available, 4); // 5 - 1 yang sedang dipinjam
    });

    test('sampul disimpan, lalu dihapus dari dokumen', () async {
      const cover = 'https://covers.openlibrary.org/b/id/7079796-M.jpg';
      final book = await books.addBook(
        title: 'Laskar Pelangi',
        author: 'Andrea Hirata',
        stock: 1,
        coverUrl: cover,
      );
      final ref = firestore.collection('books').doc(book.id);
      expect((await ref.get()).data()!['cover_url'], cover);
      expect((await books.getBook(book.id))!.coverUrl, cover);

      await books.updateBook(book.copyWith(removeCover: true));

      // Field benar-benar hilang, bukan berisi null.
      expect((await ref.get()).data()!.containsKey('cover_url'), isFalse);
      expect((await books.getBook(book.id))!.coverUrl, isNull);
    });

    test('deleteBook menghapus dokumen', () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 1);
      await books.deleteBook(book.id);
      expect(await books.getBook(book.id), isNull);
    });
  });

  group('FirestoreLoanRepository', () {
    test('borrowBook mengurangi stok dan mencatat peminjaman', () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 2);

      final loan = await loans.borrowBook(book: book, user: budi);

      expect((await books.getBook(book.id))!.available, 1);
      expect(loan.userId, budi.id);
      expect(loan.bookTitle, 'A');
      expect(loan.isReturned, isFalse);
    });

    test('borrowBook gagal jika stok habis', () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 1);
      await loans.borrowBook(book: book, user: budi);

      expect(
        () => loans.borrowBook(book: book, user: sari),
        throwsA(isA<LoanException>().having(
          (e) => e.message,
          'message',
          'Stok buku sedang habis.',
        )),
      );
    });

    test('borrowBook gagal jika buku yang sama masih dipinjam', () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 2);
      await loans.borrowBook(book: book, user: budi);

      expect(
        () => loans.borrowBook(book: book, user: budi),
        throwsA(isA<LoanException>()),
      );
    });

    test('returnBook menambah stok dan mengisi returned_at', () async {
      final book = await books.addBook(title: 'A', author: 'B', stock: 1);
      final loan = await loans.borrowBook(book: book, user: budi);

      final returned = await loans.returnBook(loan.id);

      expect(returned.isReturned, isTrue);
      expect((await books.getBook(book.id))!.available, 1);
      expect(
        () => loans.returnBook(loan.id),
        throwsA(isA<LoanException>()),
      );
    });

    test('fetchLoans: anggota hanya melihat miliknya, admin melihat semua',
        () async {
      final a = await books.addBook(title: 'A', author: 'B', stock: 2);
      await loans.borrowBook(book: a, user: budi);
      await loans.borrowBook(book: a, user: sari);

      final milikBudi = await loans.fetchLoans(userId: budi.id);
      expect(milikBudi.map((l) => l.userId), [budi.id]);

      final semua = await loans.fetchLoans();
      expect(semua, hasLength(2));
    });
  });
}
