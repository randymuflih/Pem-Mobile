// Unit test untuk perhitungan ringkasan koleksi admin.
// Jalankan: flutter test test/unit/book_summary_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/models/book.dart';
import 'package:perpustakaan_mini/utils/book_summary.dart';

void main() {
  test('koleksi kosong menghasilkan semua angka 0', () {
    final s = BookSummary.fromBooks(const []);

    expect(s.titles, 0);
    expect(s.copies, 0);
    expect(s.borrowed, 0);
    expect(s.outOfStock, 0);
  });

  test('menghitung judul, eksemplar, dipinjam, dan stok habis', () {
    final s = BookSummary.fromBooks(const [
      Book(id: '1', title: 'A', author: 'X', stock: 3, available: 0),
      Book(id: '2', title: 'B', author: 'X', stock: 2, available: 1),
      Book(id: '3', title: 'C', author: 'X', stock: 1, available: 1),
    ]);

    expect(s.titles, 3); // jumlah buku
    expect(s.copies, 6); // 3 + 2 + 1
    expect(s.borrowed, 4); // (3-0) + (2-1) + (1-1)
    expect(s.outOfStock, 1); // hanya A yang available = 0
  });
}
