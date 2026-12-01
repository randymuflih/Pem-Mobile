import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../widgets/book_cover.dart';
import '../widgets/borrow_button.dart';
import 'book_detail_screen.dart';

/// Katalog buku: daftar semua buku beserta stok yang tersedia.
/// Bisa dibuka oleh admin maupun anggota. Tombol Pinjam hanya untuk anggota.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Muat data setelah frame pertama, karena notifyListeners() tidak boleh
    // dipanggil saat widget sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final books = context.read<BookProvider>();
      _searchController.text = books.query;
      books.loadBooks();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final books = provider.books;

    final name = context.select<AuthProvider, String>(
      (a) => a.user?.name.trim().split(' ').first ?? '',
    );
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: sapaan dan judul halaman.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name.isNotEmpty)
                    Text(
                      'Halo, $name',
                      style: textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  Text('Katalog Buku', style: textTheme.headlineMedium),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: provider.search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari judul atau penulis',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: provider.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            provider.search('');
                          },
                        ),
                  // Kolom cari berbentuk pil.
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(999)),
                    borderSide: BorderSide(color: scheme.primary, width: 1.6),
                  ),
                ),
              ),
            ),
            if (provider.isLoading) const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: provider.loadBooks,
                child: _buildList(provider, books),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BookProvider provider, List<Book> books) {
    if (provider.errorMessage != null && books.isEmpty) {
      return _Message(
        icon: Icons.error_outline,
        text: provider.errorMessage!,
        action: TextButton(
          onPressed: provider.loadBooks,
          child: const Text('Coba lagi'),
        ),
      );
    }
    if (books.isEmpty) {
      if (provider.isLoading) return const SizedBox.shrink();
      return _Message(
        icon: Icons.search_off,
        text: provider.query.isEmpty
            ? 'Belum ada buku.'
            : 'Tidak ada buku yang cocok dengan "${provider.query}".',
      );
    }
    // Authorization di UI: hanya anggota yang melihat tombol Pinjam.
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);

    return ListView.separated(
      // Agar tetap bisa ditarik untuk refresh walau daftar pendek.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _BookTile(
        book: books[i],
        action: isAdmin ? null : BorrowButton(book: books[i]),
      ),
    );
  }
}

/// Satu buku di katalog berupa kartu. Diketuk untuk membuka halaman Detail.
class _BookTile extends StatelessWidget {
  const _BookTile({required this.book, this.action});

  final Book book;

  /// Tombol di sisi kanan (tombol Pinjam untuk anggota).
  /// Jika kosong (admin), sisi kanan menampilkan chip stok.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final available = book.isAvailable;
    final stockText =
        available ? 'Tersedia ${book.available}/${book.stock}' : 'Habis';

    return Card(
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              BookCover(
                url: book.coverUrl,
                width: 56,
                heroTag: coverHeroTag(book),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.author,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Anggota: stok tampil di bawah penulis,
                    // karena sisi kanan dipakai tombol Pinjam.
                    if (action != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        stockText,
                        style: textTheme.labelLarge?.copyWith(
                          color: available ? scheme.primary : scheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              action ??
                  Chip(
                    label: Text(stockText),
                    backgroundColor: available
                        ? scheme.primaryContainer
                        : scheme.errorContainer,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: available
                          ? scheme.onPrimaryContainer
                          : scheme.onErrorContainer,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pesan di tengah layar (kosong / error). Dibungkus ListView agar
/// RefreshIndicator tetap bisa dipakai.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center),
        if (action != null) Center(child: action),
      ],
    );
  }
}
