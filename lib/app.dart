import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/book_provider.dart';
import 'providers/loan_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/book_repository.dart';
import 'repositories/loan_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/open_library_service.dart';
import 'theme/app_theme.dart';
import 'widgets/push_notification_listener.dart';

/// Kunci ScaffoldMessenger agar notifikasi bisa ditampilkan di halaman mana pun.
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Widget utama aplikasi.
///
/// Repository diterima dari luar (dependency injection), sehingga saat testing
/// kita bisa memasukkan repository lokal tanpa jeda.
class PerpustakaanApp extends StatelessWidget {
  const PerpustakaanApp({
    super.key,
    required this.authRepository,
    required this.bookRepository,
    required this.loanRepository,
    this.openLibraryService,
    this.notifications,
  });

  final AuthRepository authRepository;
  final BookRepository bookRepository;
  final LoanRepository loanRepository;

  /// Layanan API Open Library. Jika kosong, dibuat otomatis.
  /// Test bisa memasukkan versi palsu agar tidak butuh internet.
  final OpenLibraryService? openLibraryService;

  /// Push notification yang masuk saat aplikasi dibuka.
  /// `null` jika tidak didukung (web) atau saat testing.
  final Stream<AppNotification>? notifications;

  @override
  Widget build(BuildContext context) {
    // MultiProvider mendaftarkan semua state agar bisa diakses dari widget
    // mana pun di bawahnya dengan context.watch / context.read.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(authRepository)),

        // ProxyProvider: setiap kali AuthProvider berubah (login/logout),
        // user terbaru dikirim ke BookProvider dan LoanProvider lewat updateUser.
        ChangeNotifierProxyProvider<AuthProvider, BookProvider>(
          create: (_) => BookProvider(bookRepository),
          update: (_, auth, books) => books!..updateUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, LoanProvider>(
          create: (_) => LoanProvider(loanRepository),
          update: (_, auth, loans) => loans!..updateUser(auth.user),
        ),

        // Layanan tanpa state: cukup Provider biasa.
        Provider<OpenLibraryService>(
          create: (_) => openLibraryService ?? OpenLibraryService(),
        ),
      ],
      child: MaterialApp(
        title: 'Perpustakaan Mini',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messengerKey,
        // Tema terang dan gelap; mana yang dipakai mengikuti setelan HP.
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const AuthGate(),
        builder: (context, child) => PushNotificationListener(
          notifications: notifications,
          messengerKey: _messengerKey,
          child: child!,
        ),
      ),
    );
  }
}

/// "Gerbang" autentikasi: menampilkan halaman utama jika sudah login,
/// atau halaman login jika belum. Berpindah otomatis saat status login berubah.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // context.select hanya rebuild jika nilai isLoggedIn berubah.
    final isLoggedIn = context.select<AuthProvider, bool>((a) => a.isLoggedIn);
    return isLoggedIn ? const HomeScreen() : const LoginScreen();
  }
}
