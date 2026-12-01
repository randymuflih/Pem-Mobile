import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/book_provider.dart';
import '../providers/loan_provider.dart';

/// Tombol pinjam untuk anggota. Ada tiga keadaan:
/// - buku sedang dipinjam user ini : chip "Dipinjam" (tidak bisa pinjam dua kali)
/// - stok tersedia                 : tombol "Pinjam" aktif
/// - stok habis                    : tombol "Pinjam" nonaktif
///
/// Dipakai di daftar Katalog (kecil) dan di halaman Detail ([large] = true,
/// tombol selebar layar).
class BorrowButton extends StatelessWidget {
  const BorrowButton({super.key, required this.book, this.large = false});

  final Book book;
  final bool large;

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
    final scheme = Theme.of(context).colorScheme;

    if (loans.isBorrowing(book.id)) {
      final chip = Chip(
        avatar: Icon(Icons.check_circle, size: 18, color: scheme.primary),
        label: const Text('Dipinjam'),
        backgroundColor: scheme.primaryContainer,
        visualDensity: VisualDensity.compact,
      );
      return large ? Center(child: chip) : chip;
    }

    final onPressed =
        book.isAvailable && !loans.isLoading ? () => _borrow(context) : null;

    if (large) {
      return FilledButton.icon(
        key: Key('borrow_large_${book.id}'),
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
        icon: const Icon(Icons.bookmark_add_outlined),
        label: Text(book.isAvailable ? 'Pinjam buku ini' : 'Stok sedang habis'),
      );
    }
    return FilledButton(
      key: Key('borrow_${book.id}'),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
      child: const Text('Pinjam'),
    );
  }
}
