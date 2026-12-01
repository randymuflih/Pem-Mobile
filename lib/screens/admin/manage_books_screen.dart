import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../utils/book_summary.dart';
import '../../widgets/book_cover.dart';
import 'book_form_screen.dart';

/// Kelola buku (khusus admin): kartu ringkasan koleksi, tabel buku dengan
/// pencarian, filter stok habis, dan pagination, serta tombol tambah, ubah,
/// dan hapus.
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
  bool _onlyOutOfStock = false; // Toggle "Hanya stok habis".
  int _rowsPerPage = 5;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Buku yang tampil di tabel setelah difilter.
  List<Book> _filter(List<Book> books) {
    final q = _query.toLowerCase();
    return books
        .where((b) => !_onlyOutOfStock || b.available == 0)
        .where(
          (b) =>
              q.isEmpty ||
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
    // Ringkasan dari SEMUA buku: tidak ikut berubah karena filter/pagination.
    final summary = BookSummary.fromBooks(provider.allBooks);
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
            _SummaryCards(summary: summary),
            SwitchListTile(
              key: const Key('only_out_of_stock'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Hanya stok habis'),
              value: _onlyOutOfStock,
              onChanged: (v) => setState(() => _onlyOutOfStock = v),
            ),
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
                          : _onlyOutOfStock && _query.isEmpty
                              ? 'Tidak ada buku yang stoknya habis.'
                              : 'Tidak ada buku yang cocok.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              PaginatedDataTable(
                // key berubah saat filter berubah -> kembali ke halaman 1.
                key: ValueKey('$_query|$_onlyOutOfStock'),
                rowsPerPage: _rowsPerPage,
                availableRowsPerPage: const [5, 10, 20],
                onRowsPerPageChanged: (v) =>
                    setState(() => _rowsPerPage = v ?? _rowsPerPage),
                showFirstLastButtons: true,
                columnSpacing: 24,
                // Baris sedikit lebih tinggi supaya sampul buku muat.
                dataRowMinHeight: 56,
                dataRowMaxHeight: 56,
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

/// 4 kartu ringkasan koleksi di atas tabel.
/// Layar sempit (HP): 2 kolom. Layar lebar: 4 kartu sebaris.
class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.summary});

  final BookSummary summary;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryCard(
        key: const Key('summary_titles'),
        icon: Icons.menu_book_outlined,
        label: 'Judul buku',
        value: summary.titles,
      ),
      _SummaryCard(
        key: const Key('summary_copies'),
        icon: Icons.inventory_2_outlined,
        label: 'Eksemplar',
        value: summary.copies,
      ),
      _SummaryCard(
        key: const Key('summary_borrowed'),
        icon: Icons.outbox_outlined,
        label: 'Sedang dipinjam',
        value: summary.borrowed,
      ),
      _SummaryCard(
        key: const Key('summary_out_of_stock'),
        icon: Icons.warning_amber_rounded,
        label: 'Stok habis',
        value: summary.outOfStock,
        highlight: summary.outOfStock > 0,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final perRow = constraints.maxWidth >= 600 ? 4 : 2;
        final width = (constraints.maxWidth - spacing * (perRow - 1)) / perRow;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final int value;

  /// true = diberi warna peringatan (dipakai untuk "Stok habis" > 0).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = highlight ? scheme.onErrorContainer : scheme.onSurface;

    return Card(
      color: highlight ? scheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ikon di dalam kotak berwarna lembut.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: highlight
                    ? scheme.onErrorContainer.withValues(alpha: 0.12)
                    : scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 20,
                color: highlight
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: textTheme.headlineSmall?.copyWith(color: color),
            ),
            Text(label, style: textTheme.bodySmall?.copyWith(color: color)),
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
        // Sampul kecil di samping judul (ikon buku jika tidak ada sampul).
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BookCover(url: book.coverUrl, width: 30),
              const SizedBox(width: 12),
              Flexible(child: Text(book.title)),
            ],
          ),
        ),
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
