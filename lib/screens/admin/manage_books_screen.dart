import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../providers/book_provider.dart';
import 'book_form_screen.dart';

/// Kelola buku (khusus admin): tabel buku dengan pencarian dan pagination,
/// serta tombol tambah, ubah, dan hapus.
///
/// Halaman ini hanya muncul di menu admin, tetapi aturan aksesnya tetap
/// dicek lagi di `BookProvider` sehingga anggota tidak bisa mengubah data
/// walaupun halaman ini terbuka.
///
/// Data buku dimuat oleh halaman Katalog (menu pertama), jadi halaman ini
/// tidak memuat ulang sendiri saat dibuka. Tarik ke bawah untuk refresh.
class ManageBooksScreen extends StatefulWidget {
  const ManageBooksScreen({super.key});

  @override
  State<ManageBooksScreen> createState() => _ManageBooksScreenState();
}

class _ManageBooksScreenState extends State<ManageBooksScreen> {
  final _searchController = TextEditingController();
  String _query = ''; // Pencarian khusus tabel ini, terpisah dari Katalog.
  int _rowsPerPage = 5;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Buku yang tampil di tabel setelah difilter.
  List<Book> _filter(List<Book> books) {
    if (_query.isEmpty) return books;
    final q = _query.toLowerCase();
    return books
        .where(
          (b) =>
              b.title.toLowerCase().contains(q) ||
              b.author.toLowerCase().contains(q),
        )
        .toList();
  }

  void _openForm([Book? book]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookFormScreen(book: book)),
    );
  }

  Future<void> _confirmDelete(Book book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus buku'),
        content: Text('Hapus "${book.title}" dari katalog?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final provider = context.read<BookProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await provider.deleteBook(book);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Buku "${book.title}" dihapus'
              : provider.errorMessage ?? 'Gagal menghapus buku',
        ),
      ),
    );
    if (!deleted) provider.clearError();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final books = _filter(provider.allBooks);

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Buku')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: provider.loadBooks,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Ruang di bawah agar tabel tidak tertutup tombol Tambah.
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          children: [
            if (provider.isLoading) const LinearProgressIndicator(),
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Cari judul atau penulis',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            if (books.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  provider.isLoading
                      ? ''
                      : provider.allBooks.isEmpty
                          ? 'Belum ada buku. Tekan "Tambah" untuk menambah buku.'
                          : 'Tidak ada buku yang cocok.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              PaginatedDataTable(
                // key berubah saat filter berubah -> kembali ke halaman 1.
                key: ValueKey(_query),
                rowsPerPage: _rowsPerPage,
                availableRowsPerPage: const [5, 10, 20],
                onRowsPerPageChanged: (v) =>
                    setState(() => _rowsPerPage = v ?? _rowsPerPage),
                showFirstLastButtons: true,
                columnSpacing: 24,
                columns: const [
                  DataColumn(label: Text('Judul')),
                  DataColumn(label: Text('Penulis')),
                  DataColumn(label: Text('Stok'), numeric: true),
                  DataColumn(label: Text('Tersedia'), numeric: true),
                  DataColumn(label: Text('Aksi')),
                ],
                source: _BookTableSource(
                  books: books,
                  onEdit: _openForm,
                  onDelete: _confirmDelete,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sumber data untuk PaginatedDataTable: membuat baris tabel sesuai halaman.
class _BookTableSource extends DataTableSource {
  _BookTableSource({
    required this.books,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Book> books;
  final void Function(Book) onEdit;
  final void Function(Book) onDelete;

  @override
  DataRow? getRow(int index) {
    if (index >= books.length) return null;
    final book = books[index];
    return DataRow(
      cells: [
        DataCell(Text(book.title)),
        DataCell(Text(book.author)),
        DataCell(Text('${book.stock}')),
        DataCell(Text('${book.available}')),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Ubah',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => onEdit(book),
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete(book),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  int get rowCount => books.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => 0;
}
