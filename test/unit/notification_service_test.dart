// Unit test pengolahan pesan push notification (FCM).
// Jalankan: flutter test test/unit/notification_service_test.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/services/notification_service.dart';

void main() {
  test('mengambil judul dan isi dari pesan FCM', () {
    const message = RemoteMessage(
      notification: RemoteNotification(
        title: ' Buku baru ',
        body: 'Laskar Pelangi sudah tersedia.',
      ),
    );

    final result = AppNotification.fromRemoteMessage(message)!;
    expect(result.title, 'Buku baru');
    expect(result.body, 'Laskar Pelangi sudah tersedia.');
  });

  test('judul kosong diganti nama aplikasi', () {
    const message = RemoteMessage(
      notification: RemoteNotification(body: 'Perpustakaan libur besok.'),
    );

    expect(
      AppNotification.fromRemoteMessage(message)!.title,
      'Perpustakaan Mini',
    );
  });

  test('pesan tanpa notifikasi (data saja) dilewati', () {
    const message = RemoteMessage(data: {'kunci': 'nilai'});
    expect(AppNotification.fromRemoteMessage(message), isNull);
  });

  test('topik pengumuman', () {
    expect(NotificationService.topic, 'pengumuman');
  });
}
