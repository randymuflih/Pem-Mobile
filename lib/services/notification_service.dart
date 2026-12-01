import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Isi notifikasi yang ditampilkan di dalam aplikasi.
@immutable
class AppNotification {
  const AppNotification({required this.title, required this.body});

  final String title;
  final String body;

  /// Mengambil judul dan isi dari pesan FCM.
  /// Mengembalikan `null` jika pesan tidak berisi notifikasi
  /// (misalnya pesan data saja).
  static AppNotification? fromRemoteMessage(RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title?.trim() ?? '';
    final body = notification?.body?.trim() ?? '';
    if (title.isEmpty && body.isEmpty) return null;
    return AppNotification(
      title: title.isEmpty ? 'Perpustakaan Mini' : title,
      body: body,
    );
  }
}

/// Push notification dengan Firebase Cloud Messaging (FCM).
///
/// Cara kerja:
/// 1. Saat aplikasi dibuka, izin notifikasi diminta (wajib di Android 13+).
/// 2. Perangkat berlangganan topik [topic].
/// 3. Admin mengirim pesan ke topik itu dari Firebase Console → Messaging.
///    Fitur ini gratis di paket Spark, tanpa Cloud Functions.
///
/// Jika aplikasi tertutup atau di background, Android menampilkan notifikasi
/// di status bar secara otomatis. Jika aplikasi sedang dibuka, FCM tidak
/// menampilkan apa pun, jadi pesannya diteruskan lewat [foregroundMessages]
/// untuk ditampilkan di dalam aplikasi.
class NotificationService {
  NotificationService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  /// Topik yang dipakai untuk pengumuman ke semua pengguna.
  static const topic = 'pengumuman';

  /// Push notification hanya diaktifkan di Android. Versi web butuh
  /// service worker dan VAPID key tambahan, jadi tidak dipakai di sini.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Meminta izin lalu berlangganan topik pengumuman.
  /// Mengembalikan `true` jika notifikasi aktif.
  Future<bool> init() async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM: izin notifikasi ditolak pengguna.');
        return false;
      }
      await _messaging.subscribeToTopic(topic);
      debugPrint('FCM: berlangganan topik "$topic".');
      return true;
    } catch (e) {
      // Misalnya tidak ada internet atau Google Play Services.
      // Aplikasi tetap berjalan normal tanpa notifikasi.
      debugPrint('FCM: gagal mengaktifkan notifikasi: $e');
      return false;
    }
  }

  /// Notifikasi yang masuk saat aplikasi sedang dibuka.
  ///
  /// Memakai *async generator* (`async*` dan `yield`): setiap pesan FCM
  /// diubah menjadi [AppNotification], dan pesan tanpa isi dilewati.
  Stream<AppNotification> get foregroundMessages async* {
    await for (final message in FirebaseMessaging.onMessage) {
      final notification = AppNotification.fromRemoteMessage(message);
      if (notification != null) yield notification;
    }
  }
}
