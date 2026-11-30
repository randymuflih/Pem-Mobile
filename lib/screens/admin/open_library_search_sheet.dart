import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/open_library_service.dart';
import '../../widgets/book_cover.dart';

/// Membuka lembar pencarian Open Library dari bawah layar.
///
/// Mengembalikan buku yang dipilih admin, atau `null` jika ditutup.
Future<OpenLibraryBook?> showOpenLibrarySearch(
  BuildContext context, {
  String initialQuery = '',
}) {
  return showModalBottomSheet<OpenLibraryBook>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => OpenLibrarySearchSheet(initialQuery: initialQuery),
  );
}

/// Isi lembar pencarian: kolom kata kunci dan daftar hasil.
class OpenLibrarySearchSheet extends StatefulWidget {
  const OpenLibrarySearchSheet({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<OpenLibrarySearchSheet> createState() => _OpenLibrarySearchSheetState();
}

class _OpenLibrarySearchSheetState extends State<OpenLibrarySearchSheet> {
  late final TextEditingController _queryController;

  /// Hasil terakhir; `null` berarti belum pernah mencari.
  OpenLibraryResult? _result;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.initialQuery);
    // Jika judul sudah diketik di form, langsung cari.
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_queryController.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    final result =
        await context.read<OpenLibraryService>().search(_queryController.text);

    if (!mounted) return;
    setState(() {
      _result = result;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Padding bawah mengikuti tinggi keyboard agar kolom tidak tertutup.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + keyboard),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cari di Open Library',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('open_library_query'),
              controller: _queryController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Judul, penulis, atau ISBN',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: const Key('open_library_search'),
                  tooltip: 'Cari',
                  icon: const Icon(Icons.search),
                  onPressed: _loading ? null : _search,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildBody()),
            Text(
              'Data dari openlibrary.org',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    // Pattern matching pada sealed class: setiap jenis hasil punya tampilan
    // sendiri, dan compiler memastikan tidak ada yang terlewat.
    return switch (_result) {
      null => const _Message(
          icon: Icons.travel_explore,
          text: 'Ketik kata kunci lalu tekan cari.',
        ),
      OpenLibraryEmpty() => const _Message(
          icon: Icons.search_off,
          text: 'Buku tidak ditemukan.',
        ),
      OpenLibraryError(:final message) => _Message(
          icon: Icons.wifi_off,
          text: message,
        ),
      OpenLibraryFound(:final books) => ListView.separated(
          itemCount: books.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final book = books[index];
            return ListTile(
              leading: BookCover(url: book.coverUrl(CoverSize.small)),
              title: Text(book.title),
              subtitle: Text(
                book.year == null
                    ? book.author
                    : '${book.author} · ${book.year}',
              ),
              onTap: () => Navigator.of(context).pop(book),
            );
          },
        ),
    };
  }
}

/// Ikon dan teks di tengah lembar (belum mencari, kosong, atau error).
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
