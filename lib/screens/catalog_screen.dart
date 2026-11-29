import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/book_provider.dart';

/// Katalog buku: daftar semua buku beserta stok yang tersedia.
/// Bisa dibuka oleh admin maupun anggota.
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
    return ListView.separated(
      // Agar tetap bisa ditarik untuk refresh walau daftar pendek.
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: books.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) => _BookTile(book: books[i]),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final available = book.isAvailable;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        child: const Icon(Icons.book),
      ),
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
