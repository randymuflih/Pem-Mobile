// Widget test: notifikasi yang masuk saat aplikasi dibuka tampil sebagai
// SnackBar, baik di halaman login maupun setelah masuk.
// Aliran FCM diganti StreamController sehingga tidak butuh Firebase.
// Jalankan: flutter test test/widget/push_notification_test.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/services/notification_service.dart';

import '../helpers/test_app.dart';

void main() {
  late StreamController<AppNotification> controller;

  setUp(() => controller = StreamController<AppNotification>());
  tearDown(() => controller.close());

  testWidgets('notifikasi tampil di halaman login', (tester) async {
    await tester.pumpWidget(buildApp(notifications: controller.stream));

    controller.add(
      const AppNotification(
        title: 'Buku baru',
        body: 'Laskar Pelangi sudah tersedia.',
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Buku baru'), findsOneWidget);
    expect(find.text('Laskar Pelangi sudah tersedia.'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active), findsOneWidget);
  });

  testWidgets('notifikasi tetap tampil setelah login', (tester) async {
    await tester.pumpWidget(buildApp(notifications: controller.stream));
    await login(tester, 'anggota@perpus.com', 'anggota123');

    controller.add(
      const AppNotification(title: 'Pengumuman', body: 'Libur besok.'),
    );
    // Beri waktu animasi SnackBar muncul.
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Pengumuman'), findsOneWidget);
    expect(find.text('Libur besok.'), findsOneWidget);
  });
}
