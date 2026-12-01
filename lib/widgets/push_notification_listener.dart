import 'dart:async';

import 'package:flutter/material.dart';

import '../services/notification_service.dart';

/// Mendengarkan [notifications] dan menampilkan setiap notifikasi yang masuk
/// sebagai SnackBar, di halaman mana pun pengguna berada.
class PushNotificationListener extends StatefulWidget {
  const PushNotificationListener({
    super.key,
    required this.notifications,
    required this.messengerKey,
    required this.child,
  });

  /// Aliran notifikasi. `null` jika push notification tidak aktif (web/test).
  final Stream<AppNotification>? notifications;

  /// Kunci ScaffoldMessenger milik MaterialApp, untuk menampilkan SnackBar
  /// dari luar halaman.
  final GlobalKey<ScaffoldMessengerState> messengerKey;

  final Widget child;

  @override
  State<PushNotificationListener> createState() =>
      _PushNotificationListenerState();
}

class _PushNotificationListenerState extends State<PushNotificationListener> {
  StreamSubscription<AppNotification>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.notifications?.listen(_show);
  }

  @override
  void dispose() {
    // Berhenti mendengarkan agar tidak terjadi kebocoran memori.
    _subscription?.cancel();
    super.dispose();
  }

  void _show(AppNotification notification) {
    final color = Theme.of(context).colorScheme.onInverseSurface;
    widget.messengerKey.currentState?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        content: Row(
          children: [
            Icon(Icons.notifications_active, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (notification.body.isNotEmpty) Text(notification.body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
