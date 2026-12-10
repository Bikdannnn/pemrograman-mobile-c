import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/buku.dart';

class OpenLibraryService {
  const OpenLibraryService();

  Future<List<Buku>> cariBuku(String judul) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'title': judul,
      'fields': 'title,author_name,first_publish_year',
      'limit': '20',
    });

    final respons = await http.get(uri).timeout(const Duration(seconds: 15));
    if (respons.statusCode != 200) {
      throw const FormatException('Open Library gagal memberikan hasil.');
    }

    final data = jsonDecode(utf8.decode(respons.bodyBytes));
    if (data is! Map<String, dynamic> || data['docs'] is! List) {
      throw const FormatException('Format data Open Library tidak dikenali.');
    }

    final daftarBuku = data['docs'] as List;
    return daftarBuku
        .whereType<Map<String, dynamic>>()
        .map(Buku.fromJson)
        .toList();
  }
}
