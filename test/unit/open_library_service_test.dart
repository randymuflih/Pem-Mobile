// Unit test layanan API Open Library memakai MockClient (tanpa internet).
// Jalankan: flutter test test/unit/open_library_service_test.dart

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:perpustakaan_mini/services/open_library_service.dart';

/// Contoh respons asli dari /search.json (dipersingkat).
final sampleBody = jsonEncode({
  'numFound': 3,
  'docs': [
    {
      'title': 'Laskar Pelangi',
      'author_name': ['Andrea Hirata'],
      'first_publish_year': 2005,
      'cover_i': 7079796,
    },
    {
      'title': 'Buku Tanpa Penulis',
    },
    {
      // Tanpa judul: harus dilewati.
      'author_name': ['Siapa Saja'],
    },
  ],
});

void main() {
  test('mengirim kata kunci dan field yang benar', () async {
    late Uri requested;
    final service = OpenLibraryService(
      client: MockClient((request) async {
        requested = request.url;
        return http.Response(sampleBody, 200);
      }),
    );

    await service.search('  laskar pelangi  ', limit: 5);

    expect(requested.host, 'openlibrary.org');
    expect(requested.path, '/search.json');
    expect(requested.queryParameters['q'], 'laskar pelangi');
    expect(requested.queryParameters['limit'], '5');
    expect(requested.queryParameters['fields'], contains('author_name'));
  });

  test('mengubah JSON menjadi daftar buku', () async {
    final service = OpenLibraryService(
      client: MockClient((_) async => http.Response(sampleBody, 200)),
    );

    final result = await service.search('laskar');

    expect(result, isA<OpenLibraryFound>());
    final books = (result as OpenLibraryFound).books;
    expect(books, hasLength(2)); // Item tanpa judul dilewati.
    expect(books.first, (
      title: 'Laskar Pelangi',
      author: 'Andrea Hirata',
      year: 2005,
      coverId: 7079796,
    ));
    expect(books.last.author, 'Tidak diketahui');
    expect(books.last.year, isNull);
  });

  test('extension coverUrl membentuk alamat sampul per ukuran', () {
    const withCover = (title: 'A', author: 'B', year: null, coverId: 42);
    const noCover = (title: 'A', author: 'B', year: null, coverId: null);

    expect(
      withCover.coverUrl(),
      'https://covers.openlibrary.org/b/id/42-M.jpg',
    );
    expect(
      withCover.coverUrl(CoverSize.small),
      'https://covers.openlibrary.org/b/id/42-S.jpg',
    );
    expect(noCover.coverUrl(), isNull);
  });

  test('kata kunci kosong tidak memanggil API', () async {
    var called = false;
    final service = OpenLibraryService(
      client: MockClient((_) async {
        called = true;
        return http.Response(sampleBody, 200);
      }),
    );

    expect(await service.search('   '), isA<OpenLibraryEmpty>());
    expect(called, isFalse);
  });

  test('hasil kosong menjadi OpenLibraryEmpty', () async {
    final service = OpenLibraryService(
      client: MockClient(
        (_) async => http.Response(jsonEncode({'docs': []}), 200),
      ),
    );

    expect(await service.search('zzzz'), isA<OpenLibraryEmpty>());
  });

  test('status selain 200 menjadi OpenLibraryError', () async {
    final service = OpenLibraryService(
      client: MockClient((_) async => http.Response('down', 503)),
    );

    final result = await service.search('laskar');
    expect(result, isA<OpenLibraryError>());
    expect((result as OpenLibraryError).message, contains('503'));
  });

  test('tidak ada koneksi menjadi OpenLibraryError', () async {
    final service = OpenLibraryService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    final result = await service.search('laskar');
    expect((result as OpenLibraryError).message, contains('koneksi'));
  });

  test('respons bukan JSON menjadi OpenLibraryError', () async {
    final service = OpenLibraryService(
      client: MockClient((_) async => http.Response('<html>', 200)),
    );

    final result = await service.search('laskar');
    expect((result as OpenLibraryError).message, contains('tidak valid'));
  });

  test('server terlalu lama menjadi OpenLibraryError', () async {
    final service = OpenLibraryService(
      // Server tidak pernah menjawab.
      client: MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 20),
    );

    final result = await service.search('laskar');
    expect((result as OpenLibraryError).message, contains('terlalu lama'));
  });
}
