import '../models/book.dart';

/// Ringkasan koleksi buku untuk admin.
///
/// Dihitung dari daftar buku yang sudah ada (tidak menambah field atau
/// koleksi baru di database). Selalu dihitung dari SEMUA buku, sehingga
/// angkanya tidak ikut berubah karena pencarian, filter, atau pagination.
class BookSummary {
  const BookSummary({
    required this.titles,
    required this.copies,
    required this.borrowed,
    required this.outOfStock,
  });

  /// Jumlah judul buku.
  final int titles;

  /// Total eksemplar: SUM(stock).
  final int copies;

  /// Eksemplar yang sedang dipinjam: SUM(stock - available).
  final int borrowed;

  /// Jumlah buku yang stoknya habis (available = 0).
  final int outOfStock;

  factory BookSummary.fromBooks(List<Book> books) {
    var copies = 0;
    var borrowed = 0;
    var outOfStock = 0;
    for (final book in books) {
      copies += book.stock;
      borrowed += book.stock - book.available;
      if (book.available == 0) outOfStock++;
    }
    return BookSummary(
      titles: books.length,
      copies: copies,
      borrowed: borrowed,
      outOfStock: outOfStock,
    );
  }
}
