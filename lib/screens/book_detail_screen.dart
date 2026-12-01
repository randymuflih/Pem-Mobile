import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../widgets/book_cover.dart';
import '../widgets/borrow_button.dart';

/// Tag Hero sampul buku. Dipakai di Katalog dan di halaman Detail supaya
/// sampul beranimasi saat berpindah halaman.
String coverHeroTag(Book book) => 'cover_${book.id}';

/// Halaman detail satu buku: sampul besar, judul, penulis, dan stok.
/// Anggota bisa langsung meminjam dari sini.
class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.book});

  /// Buku yang diketuk di Katalog.
  final Book book;

  @override
  Widget build(BuildContext context) {
    // Ambil data terbaru dari provider, supaya angka stok langsung berubah
    // setelah meminjam. Jika buku sudah dihapus, pakai data awal.
    final current = context.select<BookProvider, Book>(
      (p) => p.allBooks.firstWhere((b) => b.id == book.id, orElse: () => book),
    );
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final borrowed = current.stock - current.available;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Buku')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          // Sampul besar di atas latar lembut berwarna utama.
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.25),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: BookCover(
                  url: current.coverUrl,
                  width: 150,
                  heroTag: coverHeroTag(current),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(current.title, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            current.author,
            style: textTheme.titleMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _InfoTile(label: 'Stok', value: '${current.stock}'),
              const SizedBox(width: 12),
              _InfoTile(
                label: 'Tersedia',
                value: '${current.available}',
                color: current.isAvailable ? scheme.primary : scheme.error,
              ),
              const SizedBox(width: 12),
              _InfoTile(label: 'Dipinjam', value: '$borrowed'),
            ],
          ),
          if (current.coverUrl != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.public, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  'Sampul dari openlibrary.org',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
          // Authorization di UI: hanya anggota yang bisa meminjam.
          if (!isAdmin) ...[
            const SizedBox(height: 28),
            BorrowButton(book: current, large: true),
          ],
        ],
      ),
    );
  }
}

/// Kotak kecil berisi angka dan keterangan (Stok, Tersedia, Dipinjam).
class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(
            children: [
              Text(
                value,
                style: textTheme.headlineSmall?.copyWith(color: color),
              ),
              Text(label, style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
