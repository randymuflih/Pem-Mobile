// Widget test untuk Kelola Buku (khusus admin): tabel, pencarian,
// pagination, tambah, ubah, hapus, dan validasi form.
// Jalankan: flutter test test/widget/manage_books_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/models/app_user.dart';
import 'package:perpustakaan_mini/models/book.dart';
import 'package:perpustakaan_mini/providers/book_provider.dart';
import 'package:perpustakaan_mini/repositories/local/local_book_repository.dart';
import 'package:perpustakaan_mini/screens/admin/manage_books_screen.dart';
import 'package:perpustakaan_mini/widgets/book_cover.dart';
import 'package:provider/provider.dart';

const admin = AppUser(
  id: 'a',
  name: 'Admin',
  email: 'admin@perpus.com',
  role: UserRole.admin,
);
const member = AppUser(id: 'm', name: 'Member', email: 'm@perpus.com');

// Urutan di tabel mengikuti judul: "Buku Bebas" lalu "Buku Dipinjam".
const freeBook = Book(
  id: 'b-y',
  title: 'Buku Bebas',
  author: 'Penulis Y',
  stock: 1,
  available: 1,
);
const borrowedBook = Book(
  id: 'b-x',
  title: 'Buku Dipinjam',
  author: 'Penulis X',
  stock: 2,
  available: 1, // 1 eksemplar sedang dipinjam.
);

Future<BookProvider> pumpManage(
  WidgetTester tester, {
  AppUser user = admin,
  List<Book> books = const [borrowedBook, freeBook],
}) async {
  // Layar lebar agar semua kolom tabel terlihat tanpa digeser.
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final provider = BookProvider(
    LocalBookRepository(latency: Duration.zero, initialBooks: books),
  )..updateUser(user);
  // runAsync: loadBooks memakai Future.delayed (lihat home_screen_test).
  await tester.runAsync(provider.loadBooks);

  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: ManageBooksScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return provider;
}

Future<void> confirmDelete(WidgetTester tester, int row) async {
  await tester.tap(find.byTooltip('Hapus').at(row));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tabel menampilkan semua buku', (tester) async {
    await pumpManage(tester);

    expect(find.byType(PaginatedDataTable), findsOneWidget);
    expect(find.text('Buku Bebas'), findsOneWidget);
    expect(find.text('Buku Dipinjam'), findsOneWidget);
  });

  testWidgets('tabel menampilkan sampul di samping judul', (tester) async {
    const cover = 'https://covers.openlibrary.org/b/id/7079796-S.jpg';
    await pumpManage(
      tester,
      books: [freeBook.copyWith(coverUrl: cover), borrowedBook],
    );

    // Satu sampul per baris; buku tanpa sampul memakai ikon buku.
    expect(find.byType(BookCover), findsNWidgets(2));
    expect(
      find.byWidgetPredicate((w) => w is BookCover && w.url == cover),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((w) => w is BookCover && w.url == null),
      findsOneWidget,
    );
  });

  testWidgets('pencarian memfilter tabel', (tester) async {
    await pumpManage(tester);

    await tester.enterText(find.byType(TextField), 'penulis x');
    await tester.pumpAndSettle();
    expect(find.text('Buku Dipinjam'), findsOneWidget);
    expect(find.text('Buku Bebas'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada buku yang cocok.'), findsOneWidget);
  });

  testWidgets('tabel dibagi per halaman (5 baris)', (tester) async {
    final books = [
      for (var i = 1; i <= 7; i++)
        Book(id: 'b$i', title: 'Buku $i', author: 'P', stock: 1, available: 1),
    ];
    await pumpManage(tester, books: books);

    expect(find.text('Buku 1'), findsOneWidget);
    expect(find.text('Buku 6'), findsNothing);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();

    expect(find.text('Buku 6'), findsOneWidget);
    expect(find.text('Buku 1'), findsNothing);
  });

  testWidgets('admin dapat menambah buku', (tester) async {
    final provider = await pumpManage(tester);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('book_title')), 'Buku Baru');
    await tester.enterText(find.byKey(const Key('book_author')), 'Penulis');
    await tester.enterText(find.byKey(const Key('book_stock')), '4');
    await tester.tap(find.byKey(const Key('book_save')));
    await tester.pumpAndSettle();

    expect(provider.allBooks.map((b) => b.title), contains('Buku Baru'));
    expect(find.text('Buku Baru'), findsOneWidget); // kembali ke tabel
  });

  testWidgets('form menolak data kosong', (tester) async {
    final provider = await pumpManage(tester);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('book_stock')), '0');
    await tester.tap(find.byKey(const Key('book_save')));
    await tester.pumpAndSettle();

    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Penulis wajib diisi'), findsOneWidget);
    expect(find.text('Stok minimal 1'), findsOneWidget);
    expect(provider.allBooks, hasLength(2));
  });

  testWidgets('admin dapat mengubah buku', (tester) async {
    final provider = await pumpManage(tester);

    await tester.tap(find.byTooltip('Ubah').at(1)); // Buku Dipinjam
    await tester.pumpAndSettle();
    expect(find.text('Sedang dipinjam: 1 eksemplar'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('book_title')), 'Judul Baru');
    await tester.enterText(find.byKey(const Key('book_stock')), '3');
    await tester.tap(find.byKey(const Key('book_save')));
    await tester.pumpAndSettle();

    final book = provider.allBooks.firstWhere((b) => b.id == 'b-x');
    expect(book.title, 'Judul Baru');
    expect(book.stock, 3);
    expect(book.available, 2); // 3 stok - 1 dipinjam
  });

  testWidgets('admin dapat menghapus buku yang tidak dipinjam', (tester) async {
    final provider = await pumpManage(tester);

    await confirmDelete(tester, 0); // Buku Bebas

    expect(provider.allBooks.map((b) => b.id), isNot(contains('b-y')));
    expect(find.text('Buku "Buku Bebas" dihapus'), findsOneWidget);
  });

  testWidgets('buku yang sedang dipinjam tidak bisa dihapus', (tester) async {
    final provider = await pumpManage(tester);

    await confirmDelete(tester, 1); // Buku Dipinjam

    expect(provider.allBooks, hasLength(2));
    expect(
      find.text('Buku masih dipinjam, tidak bisa dihapus.'),
      findsOneWidget,
    );
  });

  testWidgets('anggota ditolak walau halaman terbuka', (tester) async {
    final provider = await pumpManage(tester, user: member);

    await confirmDelete(tester, 0);

    expect(provider.allBooks, hasLength(2));
    expect(
      find.text('Akses ditolak. Hanya admin yang dapat mengelola buku.'),
      findsOneWidget,
    );
  });

  summaryTests();
}

// ---------------------------------------------------------------------------
// Ringkasan koleksi dan toggle "Hanya stok habis"
// ---------------------------------------------------------------------------

/// 7 buku: 2 stok habis. Total eksemplar 3+1+1*5 = 9, dipinjam 3+1 = 4.
final summaryBooks = [
  const Book(id: 's1', title: 'Habis A', author: 'P', stock: 3, available: 0),
  const Book(id: 's2', title: 'Habis B', author: 'P', stock: 1, available: 0),
  for (var i = 3; i <= 7; i++)
    Book(id: 's$i', title: 'Ada $i', author: 'Q', stock: 1, available: 1),
];

Finder cardValue(String key, String value) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.text(value),
    );

void expectSummary(int titles, int copies, int borrowed, int outOfStock) {
  expect(cardValue('summary_titles', '$titles'), findsOneWidget);
  expect(cardValue('summary_copies', '$copies'), findsOneWidget);
  expect(cardValue('summary_borrowed', '$borrowed'), findsOneWidget);
  expect(cardValue('summary_out_of_stock', '$outOfStock'), findsOneWidget);
}

void summaryTests() {
  testWidgets('4 kartu ringkasan menghitung dari semua buku', (tester) async {
    await pumpManage(tester, books: summaryBooks);

    expect(find.text('Judul buku'), findsOneWidget);
    expect(find.text('Eksemplar'), findsOneWidget);
    expect(find.text('Sedang dipinjam'), findsOneWidget);
    expect(find.text('Stok habis'), findsOneWidget);
    expectSummary(7, 9, 4, 2);
  });

  testWidgets('angka ringkasan tidak berubah karena filter atau pagination',
      (tester) async {
    await pumpManage(tester, books: summaryBooks);

    await tester.enterText(find.byType(TextField), 'Ada 3');
    await tester.pumpAndSettle();
    expectSummary(7, 9, 4, 2);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expectSummary(7, 9, 4, 2);

    await tester.tap(find.byKey(const Key('only_out_of_stock')));
    await tester.pumpAndSettle();
    expectSummary(7, 9, 4, 2);
  });

  testWidgets('toggle "Hanya stok habis" hanya menampilkan available = 0',
      (tester) async {
    await pumpManage(tester, books: summaryBooks);

    await tester.tap(find.byKey(const Key('only_out_of_stock')));
    await tester.pumpAndSettle();

    expect(find.text('Habis A'), findsOneWidget);
    expect(find.text('Habis B'), findsOneWidget);
    expect(find.text('Ada 3'), findsNothing);

    // Dimatikan lagi: semua buku kembali tampil.
    await tester.tap(find.byKey(const Key('only_out_of_stock')));
    await tester.pumpAndSettle();
    expect(find.text('Ada 3'), findsOneWidget);
  });

  testWidgets('pesan jika tidak ada buku yang stoknya habis', (tester) async {
    await pumpManage(tester); // freeBook & borrowedBook, keduanya masih ada

    await tester.tap(find.byKey(const Key('only_out_of_stock')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada buku yang stoknya habis.'), findsOneWidget);
  });
}
