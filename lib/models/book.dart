/// Model data buku di perpustakaan.
class Book {
  final String id;
  final String title;
  final String author;

  /// Jumlah total eksemplar buku yang dimiliki perpustakaan.
  final int stock;

  /// Jumlah eksemplar yang sedang tersedia (belum dipinjam).
  final int available;

  /// Alamat gambar sampul (dari Open Library). `null` jika tidak ada sampul.
  final String? coverUrl;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.stock,
    required this.available,
    this.coverUrl,
  });

  /// `true` jika masih ada eksemplar yang bisa dipinjam.
  bool get isAvailable => available > 0;

  /// Membuat salinan buku dengan beberapa nilai yang diubah.
  /// Objek [Book] bersifat immutable (tidak bisa diubah langsung),
  /// jadi perubahan data selalu dilakukan dengan membuat objek baru.
  ///
  /// [removeCover] menghapus sampul, karena `coverUrl: null` berarti
  /// "tidak diubah", bukan "dikosongkan".
  Book copyWith({
    String? title,
    String? author,
    int? stock,
    int? available,
    String? coverUrl,
    bool removeCover = false,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      stock: stock ?? this.stock,
      available: available ?? this.available,
      coverUrl: removeCover ? null : coverUrl ?? this.coverUrl,
    );
  }

  /// Membuat [Book] dari Map (misalnya data JSON dari database).
  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as String,
      title: map['title'] as String,
      author: map['author'] as String,
      stock: map['stock'] as int,
      available: map['available'] as int,
      coverUrl: map['cover_url'] as String?,
    );
  }

  /// Mengubah [Book] menjadi Map agar bisa disimpan ke database.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'stock': stock,
      'available': available,
      // Field sampul hanya disimpan jika ada.
      if (coverUrl != null) 'cover_url': coverUrl,
    };
  }
}
