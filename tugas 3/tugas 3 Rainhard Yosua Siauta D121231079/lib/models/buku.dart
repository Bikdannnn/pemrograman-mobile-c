class Buku {
  const Buku({
    required this.judul,
    required this.penulis,
    required this.tahunTerbit,
  });

  final String judul;
  final List<String> penulis;
  final int? tahunTerbit;

  factory Buku.fromJson(Map<String, dynamic> json) {
    final judul = json['title'];
    final penulis = json['author_name'];
    final tahun = json['first_publish_year'];

    return Buku(
      judul: judul is String && judul.trim().isNotEmpty
          ? judul
          : 'Judul tidak tersedia',
      penulis: penulis is List ? penulis.whereType<String>().toList() : [],
      tahunTerbit: tahun is int ? tahun : null,
    );
  }
}
