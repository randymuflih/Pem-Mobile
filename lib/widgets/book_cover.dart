import 'package:flutter/material.dart';

/// Gambar sampul buku berukuran kecil (rasio 2:3).
///
/// Jika [url] kosong, gambar gagal dimuat, atau sedang dimuat,
/// yang tampil adalah kotak berwarna dengan ikon buku.
///
/// Jika [heroTag] diisi, sampul "terbang" dengan animasi Hero saat
/// berpindah ke halaman lain yang memakai tag yang sama (halaman Detail).
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.url,
    this.width = 40,
    this.heroTag,
  });

  final String? url;
  final double width;
  final Object? heroTag;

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

    final cover = ClipRRect(
      // Sudut ikut membesar sesuai ukuran sampul.
      borderRadius: BorderRadius.circular(width * 0.14),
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
    return heroTag == null ? cover : Hero(tag: heroTag!, child: cover);
  }
}
