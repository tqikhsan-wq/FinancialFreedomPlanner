/// Utilitas format angka Rupiah dan pembersih input teks pengguna.
library;

/// Mengubah angka menjadi format Rupiah penuh, contoh: Rp1.000.000.000.
String formatRupiah(num? nilai) {
  if (nilai == null || nilai.isNaN || nilai.isInfinite) {
    return 'Rp0';
  }
  final bulat = nilai.round();
  final negatif = bulat < 0;
  final teks = bulat.abs().toString();

  final buffer = StringBuffer();
  for (var i = 0; i < teks.length; i++) {
    final sisa = teks.length - i;
    if (i > 0 && sisa % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(teks[i]);
  }
  return '${negatif ? '-' : ''}Rp${buffer.toString()}';
}

/// Mengubah angka besar menjadi ringkas untuk label sumbu grafik (M / jt / rb).
String formatSingkat(num? nilai) {
  if (nilai == null || nilai.isNaN || nilai.isInfinite) {
    return 'Rp0';
  }
  final absNilai = nilai.abs().toDouble();
  final tanda = nilai < 0 ? '-' : '';

  if (absNilai >= 1e9) {
    return '${tanda}Rp${(absNilai / 1e9).toStringAsFixed(1).replaceAll('.', ',')} M';
  }
  if (absNilai >= 1e6) {
    return '${tanda}Rp${(absNilai / 1e6).toStringAsFixed(0)} jt';
  }
  if (absNilai >= 1e3) {
    return '${tanda}Rp${(absNilai / 1e3).toStringAsFixed(0)} rb';
  }
  return '${tanda}Rp${absNilai.round()}';
}

/// Membersihkan teks angka bertitik/spasi dari form menjadi double yang aman.
double parseAngka(String teks, {double bawaan = 0}) {
  final bersih = teks.replaceAll(RegExp(r'[^0-9]'), '');
  if (bersih.isEmpty) {
    return bawaan;
  }
  return double.tryParse(bersih) ?? bawaan;
}

/// Membaca input bilangan bulat (contoh: umur) dengan aman.
int parseBulat(String teks, {int bawaan = 0}) {
  final bersih = teks.replaceAll(RegExp(r'[^0-9]'), '');
  if (bersih.isEmpty) {
    return bawaan;
  }
  return int.tryParse(bersih) ?? bawaan;
}
