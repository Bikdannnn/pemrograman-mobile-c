import 'package:flutter/material.dart';

import '../models/buku.dart';
import '../services/open_library_service.dart';

class PencarianBukuScreen extends StatefulWidget {
  const PencarianBukuScreen({super.key});

  @override
  State<PencarianBukuScreen> createState() => _PencarianBukuScreenState();
}

class _PencarianBukuScreenState extends State<PencarianBukuScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  final _service = const OpenLibraryService();
  Future<List<Buku>>? _hasil;
  String _judulTerakhir = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _mulaiPencarian(String judul) {
    setState(() {
      _judulTerakhir = judul;
      _hasil = _service.cariBuku(judul);
    });
  }

  void _kirimFormulir() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _mulaiPencarian(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Buku')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Form(
                    key: _formKey,
                    child: TextFormField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onFieldSubmitted: (_) => _kirimFormulir(),
                      validator: (nilai) => (nilai ?? '').trim().isEmpty
                          ? 'Masukkan judul buku.'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Judul buku',
                        hintText: 'Contoh: Laskar Pelangi',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _kirimFormulir,
                    child: const Text('Cari'),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FutureBuilder<List<Buku>>(
                      future: _hasil,
                      builder: (context, snapshot) => _buatHasil(snapshot),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buatHasil(AsyncSnapshot<List<Buku>> snapshot) {
    if (snapshot.connectionState == ConnectionState.none) {
      return const Center(child: Text('Cari buku berdasarkan judul.'));
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Mencari buku'),
      );
    }
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hasil pencarian gagal dimuat. Periksa koneksi dan coba lagi.',
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => _mulaiPencarian(_judulTerakhir),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final hasil = snapshot.data ?? const <Buku>[];
    if (hasil.isEmpty) {
      return Center(
        child: Text('Buku dengan judul “$_judulTerakhir” tidak ditemukan.'),
      );
    }
    return ListView.builder(
      itemCount: hasil.length,
      itemBuilder: (context, index) {
        final buku = hasil[index];
        final penulis = buku.penulis.isEmpty
            ? 'Penulis tidak tersedia'
            : buku.penulis.join(', ');
        final tahun = buku.tahunTerbit?.toString() ?? 'Tidak tersedia';

        return Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(buku.judul),
            subtitle: Text('$penulis\nTerbit pertama $tahun'),
          ),
        );
      },
    );
  }
}
