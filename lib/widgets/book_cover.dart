import 'package:flutter/material.dart';

/// Gambar sampul buku berukuran kecil (rasio 2:3).
///
/// Jika [url] kosong, gambar gagal dimuat, atau sedang dimuat,
/// yang tampil adalah kotak berwarna dengan ikon buku.
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.url, this.width = 40});

  final String? url;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.primaryContainer,
      child: Center(
        child: Icon(
          Icons.book,
          size: width * 0.5,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: width,
        height: width * 1.5,
        child: url == null
            ? placeholder
            : Image.network(
                url!,
                fit: BoxFit.cover,
                // Tampilkan kotak biasa selama gambar belum selesai dimuat.
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : placeholder,
                // Offline atau gambar tidak ada: jangan tampilkan error.
                errorBuilder: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}
