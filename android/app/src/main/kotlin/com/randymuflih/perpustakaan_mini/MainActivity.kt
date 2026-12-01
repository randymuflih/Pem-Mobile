package com.randymuflih.perpustakaan_mini

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    // Kanal notifikasi "Pengumuman" dengan prioritas tinggi, supaya push
    // notification dari FCM muncul sebagai pop-up (heads-up) di layar.
    // ID kanal ini dipakai di AndroidManifest.xml sebagai kanal default FCM.
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "pengumuman",
            "Pengumuman",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Pengumuman dari admin perpustakaan"
        }
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
}
