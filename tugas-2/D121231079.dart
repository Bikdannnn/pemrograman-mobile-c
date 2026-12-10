// Tugas 2 Pemrograman Mobile - D121231079
void main() {
  const daftarHarga = <String, int>{
    'Beras': 65000,
    'Minyak Goreng': 18000,
    'Gula': 16000,
    'Telur': 28000,
  };

  const daftarBelanja = <String, int>{
    'Beras': 1,
    'Minyak Goreng': 2,
    'Telur': 1,
  };

  print('=== Struk Belanja ===');
  var subtotal = 0;

  for (final barang in daftarBelanja.entries) {
    final hargaSatuan = daftarHarga[barang.key];
    if (hargaSatuan == null) {
      print('${barang.key} tidak tersedia di daftar harga.');
      continue;
    }

    final totalBarang = hargaSatuan * barang.value;
    subtotal += totalBarang;
    print('${barang.key} (x${barang.value}): Rp$totalBarang');
  }

  final persentaseDiskon = hitungPersentaseDiskon(subtotal);
  final potongan = (subtotal * persentaseDiskon / 100).round();
  final totalBayar = subtotal - potongan;

  print('---------------------');
  print('Subtotal: Rp$subtotal');
  print('Diskon ($persentaseDiskon%): Rp$potongan');
  print('Total bayar: Rp$totalBayar');
}

int hitungPersentaseDiskon(int subtotal) {
  if (subtotal >= 200000) {
    return 20;
  } else if (subtotal >= 100000) {
    return 10;
  } else if (subtotal >= 50000) {
    return 5;
  }
  return 0;
}
