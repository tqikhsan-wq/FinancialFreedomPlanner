import 'package:flutter/material.dart';

import '../widgets/duolingo_widgets.dart';
import '../widgets/grafik_widgets.dart';
import '../widgets/logo_aset_widget.dart';

/// Halaman 3: Prediksi Machine Learning (GET /evaluasi) Full-Screen.
/// Semua 17 saham & instrumen asli (BBCA.JK, BBRI.JK, BMRI.JK, TLKM.JK, EMAS_IDR, BTC-USD, dll.)
/// ditampilkan utuh dengan Logo Khas Saham/Instrumennya masing-masing.
class TabPrediksiMl extends StatelessWidget {
  const TabPrediksiMl({
    super.key,
    required this.evaluasi,
    required this.sedangMemuat,
    required this.errorEvaluasi,
    required this.onMuatUlang,
  });

  final Map<String, dynamic>? evaluasi;
  final bool sedangMemuat;
  final String? errorEvaluasi;
  final Future<void> Function() onMuatUlang;

  static const Map<String, String> _labelFiturRamah = {
    'rasio_ma12': 'Harga vs rata-rata 1 tahun',
    'return_3m': 'Kenaikan harga 3 bulan terakhir',
    'return_12m': 'Kenaikan harga 1 tahun terakhir',
    'volatilitas_6m': 'Gejolak naik-turun 6 bulan',
    'yield_obligasi_as_10th': 'Bunga surat utang AS 10 th',
    'kurs_return_1m': 'Perubahan Dolar 1 bulan',
    'kurs_usdidr': 'Nilai tukar Dolar ke Rupiah',
    'rasio_ma3': 'Harga vs rata-rata 3 bulan',
    'return_1m': 'Kenaikan harga 1 bulan terakhir',
    'rsi_14': 'Indikator jenuh beli / jual (RSI)',
  };

  static const List<Color> _paletKartuPositif = [
    Colors.white,
    WarnaDuo.biruMuda,
    WarnaDuo.kuningMuda,
    WarnaDuo.hijauMuda,
    Colors.white,
    WarnaDuo.kuning,
  ];

  int _hitungKolomPoster(double lebar) {
    if (lebar >= 1020) return 5;
    if (lebar >= 680) return 4;
    if (lebar >= 340) return 3;
    return 2;
  }

  void _bukaDetailSinyal(
    BuildContext context,
    Map<String, dynamic> item,
    Color warna,
  ) {
    final kode = item['kode'].toString();
    final nama = namaResmiAset(kode);
    final persen = (item['prediksi_persen'] as num).toDouble();
    final positif = persen >= 0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: WarnaDuo.kanvasPutih,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: WarnaDuo.garisHitam.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              KartuDuo(
                warna: warna,
                padding: const EdgeInsets.all(18),
                anak: Row(
                  children: [
                    LogoSahamAset(
                      kode: kode,
                      kategori: item['kategori'].toString(),
                      ukuran: 74,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$kode • ${namaKategoriRamah(item['kategori'].toString())}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: WarnaDuo.abuGelap,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            nama,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: WarnaDuo.garisHitam,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Prediksi AI 1 Bulan ke Depan: ${positif ? '+' : ''}${persen.toStringAsFixed(2)}%\n'
                            'Data penutupan terakhir: ${item['tanggal_data']}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1.4,
                              color: WarnaDuo.garisHitam,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (sedangMemuat && evaluasi == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KarakterMonsterKoleksi(
              jenis: JenisMonster.cyclopsHorn,
              ukuran: 82,
            ),
            SizedBox(height: 12),
            CircularProgressIndicator(color: WarnaDuo.hijau),
            SizedBox(height: 10),
            Text(
              'Memuat prediksi saham & aset asli...',
              style: TextStyle(
                color: WarnaDuo.garisHitam,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    if (errorEvaluasi != null && evaluasi == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 96),
        children: [
          KartuDuo(
            warna: WarnaDuo.merahMuda,
            padding: const EdgeInsets.all(18),
            anak: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gagal Memuat Evaluasi AI',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  errorEvaluasi!,
                  style: const TextStyle(
                    color: WarnaDuo.garisHitam,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                TombolDuo(
                  teks: 'COBA MUAT ULANG',
                  ikon: Icons.refresh_rounded,
                  onTap: onMuatUlang,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (evaluasi == null) {
      return const SizedBox.shrink();
    }

    final waktu = evaluasi!['pembagian_waktu'] as Map<String, dynamic>;
    final uji = evaluasi!['evaluasi_uji'] as Map<String, dynamic>;
    final lr = uji['linear_regression'] as Map<String, dynamic>;
    final rf = uji['random_forest'] as Map<String, dynamic>;
    final terbaik = evaluasi!['model_terbaik'] as Map<String, dynamic>;
    final topFitur = (evaluasi!['top_10_fitur_random_forest'] as List)
        .cast<Map<String, dynamic>>();
    final prediksiTerbaru =
        (evaluasi!['prediksi_bulan_depan_data_terbaru'] as List)
            .cast<Map<String, dynamic>>()
          ..sort(
            (a, b) => (b['prediksi_persen'] as num).compareTo(
              a['prediksi_persen'] as num,
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final jmlKolom = _hitungKolomPoster(constraints.maxWidth);

        final barisSinyal = <Widget>[];
        for (var i = 0; i < prediksiTerbaru.length; i += jmlKolom) {
          final anakBaris = <Widget>[];
          for (var k = 0; k < jmlKolom; k++) {
            if (k > 0) anakBaris.add(const SizedBox(width: 8));
            final idx = i + k;
            if (idx < prediksiTerbaru.length) {
              anakBaris.add(
                Expanded(
                  child: _bangunKartuSinyal(context, prediksiTerbaru[idx], idx),
                ),
              );
            } else {
              anakBaris.add(const Expanded(child: SizedBox.shrink()));
            }
          }
          barisSinyal.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: anakBaris,
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: WarnaDuo.hijau,
          onRefresh: onMuatUlang,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 98),
            children: [
              MaskotBicaraDuo(
                monster: JenisMonster.cyclopsHorn,
                warnaBalon: WarnaDuo.biruMuda,
                pesan:
                    'AI Juara: ${terbaik['nama'] == 'random_forest' ? 'Random Forest' : terbaik['nama']}',
                subPesan:
                    'Belajar urut waktu dari data saham & pasar asli 2010–2026 tanpa diacak. Ketuk logo saham di bawah untuk rincian!',
              ),
              const SizedBox(height: 14),

              // 17 SAHAM & INSTRUMEN ASLI DENGAN LOGO RESMI/KHAS MASING-MASING
              Text(
                'PREDIKSI ${prediksiTerbaru.length} SAHAM & ASET BULAN DEPAN',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  letterSpacing: 0.3,
                  color: WarnaDuo.garisHitam,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Data penutupan asli terakhir: ${prediksiTerbaru.first['tanggal_data']}',
                style: const TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w600,
                  color: WarnaDuo.abuGelap,
                ),
              ),
              const SizedBox(height: 10),
              ...barisSinyal,
              const SizedBox(height: 6),

              KartuDuo(
                warna: Colors.white,
                padding: const EdgeInsets.all(14),
                anak: Row(
                  children: [
                    Expanded(
                      child: _KotakWaktuData(
                        judul: 'DATA BELAJAR',
                        bulan: '${waktu['jumlah_bulan_latih']} Bulan',
                        rentang:
                            '${waktu['latih_mulai']} s.d.\n${waktu['latih_akhir']}',
                        warna: WarnaDuo.kuningMuda,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _KotakWaktuData(
                        judul: 'DATA UJIAN BARU',
                        bulan: '${waktu['jumlah_bulan_uji']} Bulan',
                        rentang:
                            '${waktu['uji_mulai']} s.d.\n${waktu['uji_akhir']}',
                        warna: WarnaDuo.hijauMuda,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              KartuDuo(
                warna: Colors.white,
                anak: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Adu Akurasi 2 Model AI',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Makin kecil angka meleset (MAE & RMSE), makin tahan terhadap gejolak pasar:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: WarnaDuo.abuGelap,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _KartuMetodeAi(
                      judul: '1. Random Forest (Juara • Dipakai)',
                      mae: '${((rf['mae'] as num) * 100).toStringAsFixed(2)}%',
                      rmse:
                          '${((rf['rmse'] as num) * 100).toStringAsFixed(2)}%',
                      arah: '${rf['akurasi_arah_persen']}%',
                      warna: WarnaDuo.hijauMuda,
                      juara: true,
                    ),
                    const SizedBox(height: 10),
                    _KartuMetodeAi(
                      judul: '2. Regresi Linear (Pembanding)',
                      mae: '${((lr['mae'] as num) * 100).toStringAsFixed(2)}%',
                      rmse:
                          '${((lr['rmse'] as num) * 100).toStringAsFixed(2)}%',
                      arah: '${lr['akurasi_arah_persen']}%',
                      warna: WarnaDuo.latarLembut,
                      juara: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              KartuDuo(
                warna: Colors.white,
                anak: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '10 Hal yang Paling Dilihat AI',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...topFitur.map((f) {
                      final nama = f['fitur'].toString();
                      final nilai = (f['pengaruh'] as num).toDouble();
                      final rasio = (nilai / 0.18).clamp(0.08, 1.0);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _labelFiturRamah[nama] ?? nama,
                                    style: const TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w800,
                                      color: WarnaDuo.garisHitam,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${(nilai * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: WarnaDuo.hijauBawah,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: WarnaDuo.garisHitam,
                                  width: 1.6,
                                ),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: rasio,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: WarnaDuo.hijau,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bangunKartuSinyal(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) {
    final kode = item['kode'].toString();
    final nama = namaResmiAset(kode);
    final persen = (item['prediksi_persen'] as num).toDouble();
    final positif = persen >= 0;
    final warna = positif
        ? _paletKartuPositif[index % _paletKartuPositif.length]
        : WarnaDuo.merahMuda;

    return KartuSahamKoleksi(
      kodeAset: kode,
      namaAset: nama,
      kategoriLabel: item['kategori'].toString(),
      nilaiUtama: '${positif ? '+' : ''}${persen.toStringAsFixed(2)}%',
      subNilai: positif ? 'Sinyal Naik' : 'Waspada',
      labelBawah: namaKategoriRamah(item['kategori'].toString()),
      warnaKartu: warna,
      onTap: () => _bukaDetailSinyal(context, item, warna),
    );
  }
}

class _KotakWaktuData extends StatelessWidget {
  const _KotakWaktuData({
    required this.judul,
    required this.bulan,
    required this.rentang,
    required this.warna,
  });

  final String judul;
  final String bulan;
  final String rentang;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WarnaDuo.garisHitam, width: 2.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: WarnaDuo.abuGelap,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            bulan,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: WarnaDuo.garisHitam,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            rentang,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: WarnaDuo.garisHitam,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuMetodeAi extends StatelessWidget {
  const _KartuMetodeAi({
    required this.judul,
    required this.mae,
    required this.rmse,
    required this.arah,
    required this.warna,
    required this.juara,
  });

  final String judul;
  final String mae;
  final String rmse;
  final String arah;
  final Color warna;
  final bool juara;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: WarnaDuo.garisHitam,
          width: juara ? 2.4 : 1.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (juara) ...[
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 18,
                  color: WarnaDuo.garisHitam,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _StatKecil(label: 'Meleset (MAE)', nilai: mae)),
              Expanded(child: _StatKecil(label: 'RMSE', nilai: rmse)),
              Expanded(child: _StatKecil(label: 'Tebak Arah', nilai: arah)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatKecil extends StatelessWidget {
  const _StatKecil({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: WarnaDuo.abuGelap,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          nilai,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: WarnaDuo.garisHitam,
          ),
        ),
      ],
    );
  }
}
