// Unit test fungsi validasi form (lib/utils/validators.dart).
// Jalankan: flutter test test/unit/validators_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_mini/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('menolak email kosong', () {
      expect(Validators.email(''), 'Email wajib diisi');
    });

    test('menolak format email salah', () {
      expect(Validators.email('bukan-email'), 'Format email tidak valid');
    });

    test('menerima email valid', () {
      expect(Validators.email('user@perpus.com'), isNull);
    });
  });

  group('Validators.name', () {
    test('menolak nama kurang dari 3 karakter', () {
      expect(Validators.name('Bu'), 'Nama minimal 3 karakter');
    });

    test('menerima nama valid', () {
      expect(Validators.name('Budi'), isNull);
    });
  });

  group('Validators.password', () {
    test('menolak password kurang dari 6 karakter', () {
      expect(Validators.password('123'), 'Password minimal 6 karakter');
    });

    test('menerima password valid', () {
      expect(Validators.password('rahasia'), isNull);
    });
  });

  group('Validators.positiveNumber', () {
    test('menolak bukan angka', () {
      expect(
          Validators.positiveNumber('abc', 'Stok'), 'Stok harus berupa angka');
    });

    test('menolak angka nol', () {
      expect(Validators.positiveNumber('0', 'Stok'), 'Stok minimal 1');
    });

    test('menerima angka positif', () {
      expect(Validators.positiveNumber('5', 'Stok'), isNull);
    });
  });
}
