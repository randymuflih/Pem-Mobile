# Perpustakaan Mini

Aplikasi peminjaman buku untuk perpustakaan kecil, dibuat dengan **Flutter**
dan **Firebase**. Tugas akhir mata kuliah Pemrograman Mobile (kelompok 4 orang).

**Coba langsung (versi web):** https://perpustakaan-mini-b1533.web.app

## Fitur

| Fitur | Anggota | Admin |
|---|:---:|:---:|
| Daftar akun dan login (Firebase Authentication) | ✓ | ✓ |
| Katalog buku dengan pencarian judul atau penulis | ✓ | ✓ |
| Halaman detail buku (sampul besar, stok, tombol pinjam) | ✓ | ✓ |
| Profil: nama, email, role, dan logout | ✓ | ✓ |
| Kelola buku: tambah, ubah, hapus | | ✓ |
| Ringkasan koleksi dan filter "Hanya stok habis" | | ✓ |
| Isi otomatis judul, penulis, dan sampul dari API Open Library | | ✓ |
| Sampul buku di katalog dan tabel Kelola Buku | ✓ | ✓ |
| Notifikasi pengumuman dari admin (Android) | ✓ | ✓ |
| Pinjam dan kembalikan buku | dalam pengerjaan | |

Aturan yang dijaga aplikasi:

- Stok buku tidak boleh lebih kecil dari jumlah yang sedang dipinjam.
- Buku yang masih dipinjam tidak bisa dihapus.
- Hanya admin yang boleh mengubah data buku.

## Role dan hak akses

Setiap pengguna punya role `member` (Anggota) atau `admin`. Akun baru selalu
terdaftar sebagai `member`. Role disimpan di Firestore pada dokumen
`users/{uid}`, field `role`.

Hak akses dicek di tiga lapis:

1. **Tampilan (UI).** Menu Kelola Buku hanya muncul untuk admin
   (`lib/screens/home_screen.dart`).
2. **Provider.** `BookProvider` menolak tambah, ubah, dan hapus dari akun
   yang bukan admin, walaupun halaman admin terbuka.
3. **Firestore Security Rules.** Database menolak perubahan dari akun yang
   bukan admin (dalam pengerjaan).

### Membuat akun admin

1. Daftar akun biasa lewat aplikasi.
2. Buka Firebase Console, lalu Firestore Database, koleksi `users`.
3. Cari dokumen akun tersebut dan ubah field `role` dari `member` menjadi
   `admin`.
4. Logout, lalu login lagi.

## Ringkasan koleksi (admin)

Di halaman Kelola Buku, admin melihat 4 kartu di atas tabel:

| Kartu | Cara menghitung |
|---|---|
| Judul buku | jumlah buku |
| Eksemplar | jumlah semua `stock` |
| Sedang dipinjam | jumlah semua `stock - available` |
| Stok habis | jumlah buku dengan `available = 0` |

Angka dihitung dari semua buku, jadi tidak berubah karena pencarian, filter,
atau pagination. Toggle **Hanya stok habis** membuat tabel hanya menampilkan
buku dengan `available = 0`.

## Teknologi

- Flutter (Dart), Material 3 dengan tema sendiri: warna teal, font
  [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans) (lisensi
  OFL, dibundel di `assets/fonts`), dan mode gelap mengikuti setelan HP
- [Provider](https://pub.dev/packages/provider) untuk state management
- Firebase Authentication untuk login dan daftar
- Cloud Firestore untuk data pengguna (data buku dan peminjaman menyusul)
- [Open Library API](https://openlibrary.org/developers/api) (open source,
  gratis, tanpa API key) lewat package [http](https://pub.dev/packages/http)
  untuk mencari data buku
- Firebase Cloud Messaging untuk push notification pengumuman (topik
  `pengumuman`, dikirim dari Firebase Console, tetap paket gratis Spark)

## Struktur folder

```
lib/
├── main.dart               # Titik awal: inisialisasi Firebase, pilih repository
├── app.dart                # MultiProvider, tema, AuthGate (login atau halaman utama)
├── models/                 # AppUser, Book, Loan
├── providers/              # AuthProvider, BookProvider, LoanProvider
├── repositories/           # Kontrak akses data
│   ├── firebase/           # Implementasi Firebase
│   └── local/              # Implementasi di memori (untuk testing)
├── screens/
│   ├── auth/               # Login dan daftar
│   ├── admin/              # Kelola buku, form buku, pencarian Open Library
│   ├── home_screen.dart    # Menu bawah per role
│   ├── catalog_screen.dart
│   ├── book_detail_screen.dart  # Detail buku dan tombol pinjam
│   └── profile_screen.dart
├── services/               # Akses API luar (Open Library) dan notifikasi
├── theme/                  # AppTheme: warna, font, bentuk komponen
├── widgets/                # Widget yang dipakai ulang (sampul, tombol pinjam, notifikasi)
└── utils/                  # Validasi form, perhitungan ringkasan koleksi
test/
├── unit/                   # Test model, provider, dan ringkasan koleksi
└── widget/                 # Test halaman: menu per role, kelola buku
```

UI hanya berhubungan dengan provider, dan provider hanya mengenal kontrak
repository. Karena itu sumber data (lokal atau Firebase) bisa diganti di
`lib/main.dart` tanpa mengubah halaman.

## Menjalankan aplikasi

Prasyarat: Flutter SDK dan Chrome (untuk versi web) atau emulator/HP Android.

```bash
flutter pub get
flutter run -d chrome     # versi web
flutter run               # Android (emulator atau HP)
```

Konfigurasi Firebase sudah ada di `lib/firebase_options.dart` dan
`android/app/google-services.json`, jadi tidak perlu menjalankan
`flutterfire configure` lagi.

## Testing

```bash
flutter test              # semua test
flutter test test/unit    # unit test saja
flutter test test/widget  # widget test saja
```

Test memakai repository lokal (data di memori), sehingga tidak butuh koneksi
ke Firebase.

## Deployment

- **Android:** setiap push ke `main`, GitHub Actions menjalankan analyze dan
  test, lalu membuat APK rilis (unduh dari tab Actions, bagian Artifacts).
  Push tag `v*` (misalnya `v1.0.0`) juga menerbitkan APK di halaman Releases.
- **Web:** di-hosting di Firebase Hosting (paket gratis Spark).

```bash
flutter build web --release
firebase deploy --only hosting           # unggah build/web
firebase deploy --only firestore:rules   # unggah Security Rules
```

## Tim

| Nama | GitHub | Bagian |
|---|---|---|
| Randy | [@randymuflih](https://github.com/randymuflih) | Authentication, setup, dan database |
| Amar | [@jerukkk](https://github.com/jerukkk) | Authorization dan fitur admin |
| Winny | [@tandipadagraciawinny-byte](https://github.com/tandipadagraciawinny-byte) | State management dan peminjaman |
| Tiara | [@tiaraauy](https://github.com/tiaraauy) | Testing dan deployment |
