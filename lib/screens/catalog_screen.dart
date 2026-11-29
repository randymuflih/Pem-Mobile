import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../providers/loan_provider.dart';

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

    return Scaffold(
      appBar: AppBar(title: const Text('Katalog Buku')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                border: const OutlineInputBorder(),
                isDense: true,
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
      itemCount: books.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) => _BookTile(
        book: books[i],
        action: isAdmin ? null : _BorrowButton(book: books[i]),
      ),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book, this.action});

  final Book book;

  /// Tombol di sisi kanan (tombol Pinjam untuk anggota).
  /// Jika kosong (admin), sisi kanan menampilkan chip stok.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final available = book.isAvailable;
    final leading = CircleAvatar(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: const Icon(Icons.book),
    );

    if (action != null) {
      // Anggota: stok pindah ke baris kedua supaya ada tempat untuk tombol.
      return ListTile(
        leading: leading,
        title: Text(book.title),
        subtitle: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${book.author} · '),
              TextSpan(
                text: available
                    ? 'Tersedia ${book.available}/${book.stock}'
                    : 'Habis',
                style: TextStyle(
                  color: available ? scheme.primary : scheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        trailing: action,
      );
    }

    return ListTile(
      leading: leading,
      title: Text(book.title),
      subtitle: Text(book.author),
      trailing: Chip(
        label: Text(
          available ? 'Tersedia ${book.available}/${book.stock}' : 'Habis',
        ),
        backgroundColor:
            available ? scheme.secondaryContainer : scheme.errorContainer,
        labelStyle: TextStyle(
          color:
              available ? scheme.onSecondaryContainer : scheme.onErrorContainer,
        ),
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// Tombol pinjam untuk anggota. Ada tiga keadaan:
/// - buku sedang dipinjam user ini : chip "Dipinjam" (tidak bisa pinjam dua kali)
/// - stok tersedia                 : tombol "Pinjam" aktif
/// - stok habis                    : tombol "Pinjam" nonaktif
class _BorrowButton extends StatelessWidget {
  const _BorrowButton({required this.book});

  final Book book;

  /// Meminjam buku, lalu memuat ulang daftar buku
  /// agar jumlah "tersedia" langsung berkurang di layar.
  Future<void> _borrow(BuildContext context) async {
    // Ambil semua yang butuh context sebelum `await`.
    final loanProvider = context.read<LoanProvider>();
    final bookProvider = context.read<BookProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final success = await loanProvider.borrow(book);
    // Dimuat ulang juga saat gagal, misalnya stok baru saja habis
    // karena dipinjam anggota lain.
    await bookProvider.loadBooks();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Berhasil meminjam "${book.title}".'
              : loanProvider.errorMessage ?? 'Gagal meminjam buku.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // watch: tombol ikut berubah setelah pinjam/kembali.
    final loans = context.watch<LoanProvider>();

    if (loans.isBorrowing(book.id)) {
      return const Chip(
        label: Text('Dipinjam'),
        visualDensity: VisualDensity.compact,
      );
    }
    return FilledButton.tonal(
      key: Key('borrow_${book.id}'),
      onPressed:
          book.isAvailable && !loans.isLoading ? () => _borrow(context) : null,
      child: const Text('Pinjam'),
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
