// Widget test pencarian Open Library di form Tambah Buku.
// API diganti MockClient sehingga test tidak butuh internet.
// Jalankan: flutter test test/widget/open_library_search_test.dart

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:perpustakaan_mini/models/app_user.dart';
import 'package:perpustakaan_mini/providers/book_provider.dart';
import 'package:perpustakaan_mini/repositories/local/local_book_repository.dart';
import 'package:perpustakaan_mini/screens/admin/book_form_screen.dart';
import 'package:perpustakaan_mini/services/open_library_service.dart';
import 'package:provider/provider.dart';

const admin = AppUser(
  id: 'a',
  name: 'Admin',
  email: 'admin@perpus.com',
  role: UserRole.admin,
);

final laskarBody = jsonEncode({
  'docs': [
    {
      'title': 'Laskar Pelangi',
      'author_name': ['Andrea Hirata'],
      'first_publish_year': 2005,
      'cover_i': 7079796,
    },
  ],
});

/// Menampilkan form Tambah Buku dengan Open Library palsu ([handler]).
Future<BookProvider> pumpForm(
  WidgetTester tester, {
  required MockClientHandler handler,
}) async {
  final books = BookProvider(LocalBookRepository(latency: Duration.zero))
    ..updateUser(admin);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: books),
        Provider(
          create: (_) => OpenLibraryService(client: MockClient(handler)),
        ),
      ],
      child: const MaterialApp(home: BookFormScreen()),
    ),
  );
  return books;
}

TextField field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(TextField),
    ));

void main() {
  testWidgets('memilih hasil Open Library mengisi judul dan penulis',
      (tester) async {
    final queries = <String?>[];
    await pumpForm(tester, handler: (request) async {
      queries.add(request.url.queryParameters['q']);
      return http.Response(laskarBody, 200);
    });

    await tester.enterText(find.byKey(const Key('book_title')), 'laskar');
    await tester.tap(find.byKey(const Key('open_library_button')));
    await tester.pumpAndSettle();

    // Judul yang sudah diketik langsung dipakai untuk mencari.
    expect(queries, ['laskar']);
    expect(find.text('Andrea Hirata · 2005'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Laskar Pelangi'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(field(tester, 'book_title').controller!.text, 'Laskar Pelangi');
    expect(field(tester, 'book_author').controller!.text, 'Andrea Hirata');
  });

  testWidgets('sampul dari Open Library ikut tersimpan dan bisa dihapus',
      (tester) async {
    final books = await pumpForm(
      tester,
      handler: (_) async => http.Response(laskarBody, 200),
    );
    expect(find.byKey(const Key('remove_cover')), findsNothing);

    await tester.enterText(find.byKey(const Key('book_title')), 'laskar');
    await tester.tap(find.byKey(const Key('open_library_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Laskar Pelangi'));
    await tester.pumpAndSettle();

    // Pratinjau sampul muncul di atas form.
    expect(find.text('Sampul dari Open Library'), findsOneWidget);

    // Hapus sampul, lalu pilih lagi dan simpan.
    await tester.tap(find.byKey(const Key('remove_cover')));
    await tester.pump();
    expect(find.text('Sampul dari Open Library'), findsNothing);

    await tester.tap(find.byKey(const Key('open_library_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Laskar Pelangi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_save')));
    await tester.pumpAndSettle();

    // Data contoh juga punya "Laskar Pelangi"; buku baru ber-ID b-new-*.
    final saved = books.allBooks.singleWhere((b) => b.id.startsWith('b-new'));
    expect(saved.title, 'Laskar Pelangi');
    expect(
      saved.coverUrl,
      'https://covers.openlibrary.org/b/id/7079796-M.jpg',
    );
  });

  testWidgets('menampilkan pesan jika buku tidak ditemukan', (tester) async {
    await pumpForm(
      tester,
      handler: (_) async => http.Response(jsonEncode({'docs': []}), 200),
    );

    await tester.tap(find.byKey(const Key('open_library_button')));
    await tester.pumpAndSettle();
    // Judul kosong: belum mencari, tunggu kata kunci.
    expect(find.text('Ketik kata kunci lalu tekan cari.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('open_library_query')),
      'zzzz',
    );
    await tester.tap(find.byKey(const Key('open_library_search')));
    await tester.pumpAndSettle();

    expect(find.text('Buku tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('menampilkan pesan error saat offline', (tester) async {
    await pumpForm(
      tester,
      handler: (_) async => throw http.ClientException('offline'),
    );

    await tester.enterText(find.byKey(const Key('book_title')), 'laskar');
    await tester.tap(find.byKey(const Key('open_library_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Periksa koneksi internet'), findsOneWidget);

    // Menutup lembar tanpa memilih: isi form tidak berubah.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(field(tester, 'book_title').controller!.text, 'laskar');
    expect(field(tester, 'book_author').controller!.text, isEmpty);
  });
}
