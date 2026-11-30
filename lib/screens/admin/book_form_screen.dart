import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../services/open_library_service.dart';
import '../../utils/validators.dart';
import '../../widgets/book_cover.dart';
import 'open_library_search_sheet.dart';

/// Form tambah / ubah buku (khusus admin).
///
/// Jika [book] diisi, form berfungsi sebagai "Ubah Buku",
/// jika kosong sebagai "Tambah Buku".
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});

  final Book? book;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>(); // Untuk menjalankan validasi form.
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _stockController;
  bool _saving = false;

  /// Sampul buku. Terisi saat memilih buku dari Open Library.
  String? _coverUrl;

  bool get _isEdit => widget.book != null;

  /// Jumlah eksemplar yang sedang dipinjam. Stok baru tidak boleh di bawah ini.
  int get _borrowed {
    final book = widget.book;
    return book == null ? 0 : book.stock - book.available;
  }

  @override
  void initState() {
    super.initState();
    _coverUrl = widget.book?.coverUrl;
    _titleController = TextEditingController(text: widget.book?.title);
    _authorController = TextEditingController(text: widget.book?.author);
    _stockController = TextEditingController(
      text: widget.book?.stock.toString() ?? '1',
    );
  }

  @override
  void dispose() {
    // Controller wajib di-dispose agar tidak terjadi kebocoran memori.
    _titleController.dispose();
    _authorController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  /// Validasi stok: angka minimal 1 dan tidak kurang dari yang dipinjam.
  String? _validateStock(String? value) {
    final error = Validators.positiveNumber(value, 'Stok');
    if (error != null) return error;
    if (int.parse(value!.trim()) < _borrowed) {
      return 'Stok tidak boleh kurang dari jumlah yang dipinjam ($_borrowed)';
    }
    return null;
  }

  /// Membuka pencarian Open Library memakai judul yang sudah diketik.
  /// Buku yang dipilih langsung mengisi kolom judul, penulis, dan sampul.
  Future<void> _searchOpenLibrary() async {
    final picked = await showOpenLibrarySearch(
      context,
      initialQuery: _titleController.text,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _titleController.text = picked.title;
      _authorController.text = picked.author;
      _coverUrl = picked.coverUrl();
    });
  }

  /// Dipanggil saat tombol Simpan ditekan.
  /// Jika berhasil, kembali ke daftar buku. Jika gagal, tampilkan pesan error.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // Tutup keyboard.
    setState(() => _saving = true);

    final provider = context.read<BookProvider>();
    final title = _titleController.text.trim();
    final author = _authorController.text.trim();
    final stock = int.parse(_stockController.text.trim());

    final ok = _isEdit
        ? await provider.updateBook(
            widget.book!,
            title: title,
            author: author,
            stock: stock,
            coverUrl: _coverUrl,
          )
        : await provider.addBook(
            title: title,
            author: author,
            stock: stock,
            coverUrl: _coverUrl,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEdit ? 'Buku "$title" diperbarui' : 'Buku "$title" ditambahkan',
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      messenger.showSnackBar(
        SnackBar(
            content: Text(provider.errorMessage ?? 'Gagal menyimpan buku')),
      );
      provider.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Buku' : 'Tambah Buku')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_coverUrl != null) ...[
                      _CoverPreview(
                        url: _coverUrl!,
                        onRemove: () => setState(() => _coverUrl = null),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      key: const Key('book_title'),
                      controller: _titleController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Judul',
                        prefixIcon: const Icon(Icons.title),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          key: const Key('open_library_button'),
                          tooltip: 'Cari di Open Library',
                          icon: const Icon(Icons.travel_explore),
                          onPressed: _saving ? null : _searchOpenLibrary,
                        ),
                        helperText: _isEdit
                            ? null
                            : 'Ikon kanan: isi otomatis dari Open Library',
                      ),
                      validator: (v) => Validators.required(v, 'Judul'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('book_author'),
                      controller: _authorController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Penulis',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => Validators.required(v, 'Penulis'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('book_stock'),
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Stok',
                        prefixIcon: const Icon(Icons.inventory_2_outlined),
                        border: const OutlineInputBorder(),
                        helperText: _borrowed > 0
                            ? 'Sedang dipinjam: $_borrowed eksemplar'
                            : null,
                      ),
                      validator: _validateStock,
                      onFieldSubmitted: (_) => _saving ? null : _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('book_save'),
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEdit ? 'Simpan perubahan' : 'Tambah buku'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pratinjau sampul di atas form, dengan tombol untuk menghapusnya.
class _CoverPreview extends StatelessWidget {
  const _CoverPreview({required this.url, required this.onRemove});

  final String url;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BookCover(url: url, width: 64),
        const SizedBox(width: 16),
        const Expanded(child: Text('Sampul dari Open Library')),
        TextButton.icon(
          key: const Key('remove_cover'),
          onPressed: onRemove,
          icon: const Icon(Icons.close),
          label: const Text('Hapus'),
        ),
      ],
    );
  }
}
