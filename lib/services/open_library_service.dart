import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Satu buku hasil pencarian Open Library.
///
/// Memakai *record* (fitur Dart 3): tipe data ringkas tanpa perlu membuat
/// class baru, cocok untuk data sementara hasil API.
typedef OpenLibraryBook = ({
  String title,
  String author,
  int? year,
  int? coverId,
});

/// Ukuran gambar sampul yang disediakan Open Library.
///
/// *Enhanced enum*: setiap nilai enum membawa data (kode huruf di URL).
enum CoverSize {
  small('S'),
  medium('M'),
  large('L');

  const CoverSize(this.code);

  /// Huruf ukuran di alamat gambar, misalnya `...-M.jpg`.
  final String code;
}

/// *Extension method* pada record [OpenLibraryBook]: menambah fungsi baru
/// tanpa mengubah tipe aslinya.
extension OpenLibraryBookCover on OpenLibraryBook {
  /// Alamat gambar sampul, atau `null` jika buku tidak punya sampul.
  String? coverUrl([CoverSize size = CoverSize.medium]) => coverId == null
      ? null
      : 'https://covers.openlibrary.org/b/id/$coverId-${size.code}.jpg';
}

/// Hasil pencarian ke Open Library.
///
/// Memakai *sealed class* (fitur Dart 3): kemungkinan hasilnya hanya tiga
/// subclass di bawah ini, sehingga `switch` di UI wajib menangani semuanya
/// (dicek oleh compiler).
sealed class OpenLibraryResult {
  const OpenLibraryResult();
}

/// Pencarian berhasil dan ada buku yang ditemukan.
final class OpenLibraryFound extends OpenLibraryResult {
  const OpenLibraryFound(this.books);
  final List<OpenLibraryBook> books;
}

/// Pencarian berhasil, tetapi tidak ada buku yang cocok.
final class OpenLibraryEmpty extends OpenLibraryResult {
  const OpenLibraryEmpty();
}

/// Pencarian gagal (tidak ada internet, server error, atau terlalu lama).
final class OpenLibraryError extends OpenLibraryResult {
  const OpenLibraryError(this.message);
  final String message;
}

/// Mengambil data buku dari Open Library (https://openlibrary.org),
/// katalog buku terbuka dan open source milik Internet Archive.
/// API-nya gratis dan tidak membutuhkan API key.
///
/// Dipakai admin untuk mengisi judul dan penulis secara otomatis
/// saat menambah buku.
class OpenLibraryService {
  OpenLibraryService({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// Batas waktu menunggu jawaban server.
  final Duration timeout;

  static const _host = 'openlibrary.org';

  /// Mencari buku berdasarkan kata kunci (judul, penulis, atau ISBN).
  Future<OpenLibraryResult> search(String query, {int limit = 10}) async {
    final keyword = query.trim();
    if (keyword.isEmpty) return const OpenLibraryEmpty();

    // Hanya meminta field yang dipakai agar respons lebih kecil.
    final uri = Uri.https(_host, '/search.json', {
      'q': keyword,
      'limit': '$limit',
      'fields': 'title,author_name,first_publish_year,cover_i',
    });

    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        return OpenLibraryError(
          'Server Open Library error (${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final docs =
          (json['docs'] as List? ?? const []).cast<Map<String, dynamic>>();
      final books = docs.map(_parseBook).whereType<OpenLibraryBook>().toList();

      return books.isEmpty ? const OpenLibraryEmpty() : OpenLibraryFound(books);
    } on TimeoutException {
      return const OpenLibraryError('Open Library terlalu lama merespons.');
    } on FormatException {
      return const OpenLibraryError('Data dari Open Library tidak valid.');
    } catch (_) {
      // Misalnya tidak ada koneksi internet.
      return const OpenLibraryError(
        'Tidak dapat terhubung ke Open Library. Periksa koneksi internet.',
      );
    }
  }

  /// Mengubah satu item JSON menjadi [OpenLibraryBook].
  /// Item tanpa judul dilewati (mengembalikan `null`).
  static OpenLibraryBook? _parseBook(Map<String, dynamic> doc) {
    final title = (doc['title'] as String? ?? '').trim();
    if (title.isEmpty) return null;

    final authors = (doc['author_name'] as List?)?.cast<String>() ?? const [];
    return (
      title: title,
      // Maksimal dua penulis digabung dengan koma.
      author: authors.isEmpty ? 'Tidak diketahui' : authors.take(2).join(', '),
      year: doc['first_publish_year'] as int?,
      coverId: doc['cover_i'] as int?,
    );
  }
}
