import 'package:flutter/material.dart';

import '../utils/format_rupiah.dart';
import '../widgets/duolingo_widgets.dart';
import '../widgets/grafik_widgets.dart';
import '../widgets/logo_aset_widget.dart';

/// Halaman 2: Dinding Full-Screen Hasil & Koleksi Kartu Saham/Instrumen Asli.
/// Setiap kartu menampilkan Kode & Nama Saham Asli (BBCA.JK, BBRI.JK, EMAS_IDR, dll.)
/// lengkap dengan Logo Khas Saham/Instrumen tersebut (tidak diganti gambar monster).
class TabHasil extends StatelessWidget {
  const TabHasil({
    super.key,
    required this.hasil,
    required this.sedangMemuat,
    required this.onKeRencana,
    required this.onTerapkanSaranSetoran,
  });

  final Map<String, dynamic>? hasil;
  final bool sedangMemuat;
  final VoidCallback onKeRencana;
  final Future<void> Function(num setoranBaru) onTerapkanSaranSetoran;

  JenisMonster _monsterProfil(String kode) {
    switch (kode) {
      case 'aman':
        return JenisMonster.frogFiveEyes;
      case 'berani':
        return JenisMonster.blueFourHands;
      default:
        return JenisMonster.crimsonGhost;
    }
  }

  String _namaGayaRamah(String kode) {
    switch (kode) {
      case 'aman':
        return 'SI AMAN';
      case 'sedang':
        return 'SI SEIMBANG';
      case 'berani':
        return 'SI BERANI';
      default:
        return kode.toUpperCase();
    }
  }

  String _teksTargetRamah(Map<String, dynamic> input) {
    final targetDana = input['target_dana_dihitung'] as num;
    if (input['jenis_target'] == 'penghasilan_pasif') {
      final nilai = (input['nilai_target'] as num) > 0
          ? input['nilai_target'] as num
          : input['pengeluaran_per_bulan'] as num;
      return 'Impian gaji pasif ${formatSingkat(nilai)}/bln butuh modal terkumpul ${formatSingkat(targetDana)} (aturan 25×).';
    }
    return 'Impian punya tabungan: ${formatRupiah(targetDana)}.';
  }

  String _teksSaranRamah(Map<String, dynamic> saran, num kemampuanMenabung) {
    if (saran['perlu_penyesuaian'] != true) {
      return 'Peluang kamu sudah ${saran['peluang_setelah_penyesuaian_persen']}% (di atas batas aman 70%). Pertahankan kebiasaan nabung rutin tiap bulan ya!';
    }
    final saatIni = saran['setoran_saat_ini'] as num;
    final disarankan = saran['setoran_disarankan'] as num;
    final peluangBaru = saran['peluang_setelah_penyesuaian_persen'];

    var teks =
        'Supaya peluang sukses naik ke $peluangBaru%, coba tambah tabungan bulanan dari ${formatSingkat(saatIni)} menjadi ${formatRupiah(disarankan)}/bulan.';

    if (saran['melebihi_kemampuan_menabung'] == true) {
      final sisa = kemampuanMenabung > 0 ? kemampuanMenabung : 0;
      teks +=
          '\n\nCatatan realistis: angka itu masih di atas sisa gajimu sekarang (${formatSingkat(sisa)}/bln). Fokus utama naikkan penghasilan atau mundurkan sedikit umur target ya!';
    }
    return teks;
  }

  static const List<Color> _paletKartuSaham = [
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

  void _bukaDetailKartuAset(
    BuildContext context,
    Map<String, dynamic> aset,
    Color warna,
  ) {
    final kode = aset['kode'].toString();
    final nama = namaResmiAset(kode, namaDariApi: aset['nama']?.toString());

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
                      kategori: aset['kategori'].toString(),
                      ukuran: 74,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$kode • ${namaKategoriRamah(aset['kategori'].toString())}',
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
                            'Porsi Alokasi: ${(aset['persen'] as num).toStringAsFixed(1)}%\n'
                            'Belanja Rutin: ${formatRupiah(aset['setoran_bulanan_rp'] as num)} / bulan\n'
                            'Estimasi Dividen: ${aset['yield_dividen_persen']}% / tahun',
                            style: const TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w800,
                              height: 1.42,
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
    if (hasil == null) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 110).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const MaskotBicaraDuo(
                  monster: JenisMonster.crimsonGhost,
                  ukuranMonster: 92,
                  pesan: 'Halaman Hasil belum ada hitungan nih!',
                  subPesan:
                      'Yuk jawab 4 langkah gampang di menu Rencana dulu supaya rekomendasi saham & asetmu muncul!',
                ),
                const SizedBox(height: 16),
                KartuDuo(
                  warna: Colors.white,
                  padding: const EdgeInsets.all(20),
                  anak: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Yang akan muncul di halaman ini:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: WarnaDuo.garisHitam,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _BarisInfoKosong(
                        ikon: Icons.track_changes_rounded,
                        warna: WarnaDuo.hijauMuda,
                        teks: 'Skor peluang sukses dari 5.000× uji Monte Carlo',
                      ),
                      const SizedBox(height: 9),
                      const _BarisInfoKosong(
                        ikon: Icons.candlestick_chart_rounded,
                        warna: WarnaDuo.kuning,
                        teks:
                            'Kartu Saham Indonesia (BCA, BRI, Mandiri, Telkom, dll.), Emas, & instrumen lain beserta logonya',
                      ),
                      const SizedBox(height: 9),
                      const _BarisInfoKosong(
                        ikon: Icons.lightbulb_rounded,
                        warna: WarnaDuo.biruMuda,
                        teks:
                            'Misi keuangan nyata sesuai kondisi gajimu sekarang',
                      ),
                      const SizedBox(height: 18),
                      TombolDuo(
                        teks: 'MULAI BUAT RENCANA',
                        ikon: Icons.play_arrow_rounded,
                        onTap: onKeRencana,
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

    final input = hasil!['input'] as Map<String, dynamic>;
    final peringatan = hasil!['peringatan_setoran'] as Map<String, dynamic>;
    final panduan = hasil!['panduan_keuangan_nyata'] as Map<String, dynamic>?;
    final profil = hasil!['profil'] as Map<String, dynamic>;
    final metrik = profil['metrik'] as Map<String, dynamic>;
    final peluang = hasil!['peluang_sukses'] as Map<String, dynamic>;
    final saran = hasil!['saran_perubahan_setoran'] as Map<String, dynamic>;
    final pembagian = hasil!['pembagian_aset'] as Map<String, dynamic>;
    final ringkasan = hasil!['ringkasan_simulasi'] as Map<String, dynamic>;
    final proyeksi = (hasil!['proyeksi_per_tahun'] as List)
        .cast<Map<String, dynamic>>();
    final dividenInfo =
        hasil!['estimasi_dividen_per_bulan'] as Map<String, dynamic>;
    final dividenPerTahun = (dividenInfo['per_tahun'] as List)
        .cast<Map<String, dynamic>>();

    final perJenis = (pembagian['per_jenis'] as List)
        .cast<Map<String, dynamic>>();
    final detailAset = (pembagian['detail_aset'] as List)
        .cast<Map<String, dynamic>>();

    final kodeProfil = profil['kode'].toString();
    final persenSukses = (peluang['persen'] as num).toDouble();
    final labelPeluang = persenSukses >= 70
        ? 'SANGAT BAIK'
        : (persenSukses >= 50 ? 'LUMAYAN' : 'PERLU DITAMBAH');
    final warnaBadgePeluang = persenSukses >= 70
        ? WarnaDuo.hijauMuda
        : (persenSukses >= 50 ? WarnaDuo.kuning : WarnaDuo.merahMuda);

    final inflasiPersen =
        (ringkasan['inflasi_tahunan_persen'] as num?)?.toDouble() ?? 3.5;
    final nilaiAkhirNominal = ringkasan['nilai_akhir'] as num;
    final nilaiAkhirRiil =
        (ringkasan['nilai_akhir_daya_beli_hari_ini'] as num?) ??
        nilaiAkhirNominal;

    final langkahNyata =
        (panduan?['langkah_praktis'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        final jmlKolom = _hitungKolomPoster(constraints.maxWidth);
        final layarLebar = constraints.maxWidth >= 760;

        // Grid 3 kolom kartu saham & instrumen asli berlogo khas
        final barisKartuAset = <Widget>[];
        for (var i = 0; i < detailAset.length; i += jmlKolom) {
          final anakBaris = <Widget>[];
          for (var k = 0; k < jmlKolom; k++) {
            if (k > 0) anakBaris.add(const SizedBox(width: 8));
            final idx = i + k;
            if (idx < detailAset.length) {
              anakBaris.add(
                Expanded(child: _bangunKartuAset(context, detailAset[idx], idx)),
              );
            } else {
              anakBaris.add(const Expanded(child: SizedBox.shrink()));
            }
          }
          barisKartuAset.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: anakBaris,
              ),
            ),
          );
        }

        final kartuSkor = KartuDuo(
          warna: Colors.white,
          anak: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _BadgeKecilDuo(
                    teks: 'SKOR PELUANG',
                    warna: WarnaDuo.biruMuda,
                  ),
                  _BadgeKecilDuo(
                    teks: labelPeluang,
                    warna: warnaBadgePeluang,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  GaugePeluangWidget(persen: persenSukses, ukuran: 104),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _teksTargetRamah(input),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: WarnaDuo.garisHitam,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Diuji 5.000× simulasi naik-turun pasar nyata.',
                          style: TextStyle(
                            fontSize: 11.8,
                            fontWeight: FontWeight.w600,
                            color: WarnaDuo.abuGelap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _KotakRingkasNilai(
                      judul: 'UANG NANTI',
                      nilai: formatSingkat(nilaiAkhirNominal),
                      sub: 'Umur ${input['umur_target']} tahun',
                      warna: WarnaDuo.hijauMuda,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _KotakRingkasNilai(
                      judul: 'NILAI HARI INI',
                      nilai: formatSingkat(nilaiAkhirRiil),
                      sub: 'Inflasi ${inflasiPersen.toStringAsFixed(1)}%/th',
                      warna: WarnaDuo.biruMuda,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: WarnaDuo.latarLembut,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WarnaDuo.garisHitam, width: 1.8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _KolomSkenario(
                        label: 'Pasar Sepi',
                        nilai: formatSingkat(
                          peluang['skenario_pesimis_p10'] as num,
                        ),
                      ),
                    ),
                    Container(width: 1.5, height: 28, color: WarnaDuo.abuGaris),
                    Expanded(
                      child: _KolomSkenario(
                        label: 'Normal',
                        nilai: formatSingkat(
                          peluang['skenario_normal_p50'] as num,
                        ),
                        utama: true,
                      ),
                    ),
                    Container(width: 1.5, height: 28, color: WarnaDuo.abuGaris),
                    Expanded(
                      child: _KolomSkenario(
                        label: 'Pasar Bagus',
                        nilai: formatSingkat(
                          peluang['skenario_optimis_p90'] as num,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        final kartuSaran = KartuDuo(
          warna: saran['perlu_penyesuaian'] == true
              ? WarnaDuo.kuning
              : WarnaDuo.hijauMuda,
          anak: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    saran['perlu_penyesuaian'] == true
                        ? Icons.trending_up_rounded
                        : Icons.verified_rounded,
                    color: WarnaDuo.garisHitam,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      saran['perlu_penyesuaian'] == true
                          ? 'Saran Supaya Peluang Tembus 70%+'
                          : 'Rencana Tabungan Sudah Aman!',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _teksSaranRamah(saran, input['kemampuan_menabung'] as num),
                style: const TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                  color: WarnaDuo.garisHitam,
                ),
              ),
              if (saran['perlu_penyesuaian'] == true) ...[
                const SizedBox(height: 12),
                TombolDuo(
                  teks:
                      'COBA NABUNG ${formatSingkat(saran['setoran_disarankan'] as num).toUpperCase()}/BLN',
                  ikon: Icons.bolt_rounded,
                  warna: Colors.white,
                  warnaBawah: WarnaDuo.garisHitam,
                  warnaTeks: WarnaDuo.garisHitam,
                  padat: true,
                  memuat: sedangMemuat,
                  onTap: () => onTerapkanSaranSetoran(
                    saran['setoran_disarankan'] as num,
                  ),
                ),
              ],
            ],
          ),
        );

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 98),
          children: [
            MaskotBicaraDuo(
              monster: _monsterProfil(kodeProfil),
              warnaBalon: persenSukses >= 70
                  ? WarnaDuo.hijauMuda
                  : Colors.white,
              pesan: persenSukses >= 70
                  ? 'Mantap! Peluang rencanamu sangat kuat!'
                  : (persenSukses >= 50
                        ? 'Hampir sampai! Sedikit tambahan bikin makin aman.'
                        : 'Ini hitungan jujur! Cek saran di bawah biar targetmu tembus.'),
              subPesan:
                  'Gaya ${_namaGayaRamah(kodeProfil)} • ${input['jangka_waktu_tahun']} tahun (umur ${input['umur']} → ${input['umur_target']} th).',
            ),
            const SizedBox(height: 12),

            if (peringatan['ada_peringatan'] == true) ...[
              KartuDuo(
                warna: WarnaDuo.kuningMuda,
                warnaBayangan: WarnaDuo.kuningBawah,
                padding: const EdgeInsets.all(13),
                anak: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: WarnaDuo.garisHitam,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (peringatan['selisih_lebih'] as num) > 0 &&
                                (peringatan['kemampuan_menabung'] as num) > 0
                            ? 'Perhatian: rencana tabungan (${formatRupiah(peringatan['setoran_bulanan'] as num)}) melebihi sisa gajimu sebesar ${formatRupiah(peringatan['selisih_lebih'] as num)}/bulan.'
                            : 'Perhatian: pengeluaran rutin sudah sama atau lebih besar dari penghasilanmu saat ini.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: WarnaDuo.garisHitam,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // PEMBAGIAN SAHAM & INSTRUMEN ASLI DENGAN LOGO RESMI/KHAS MASING-MASING!
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'PEMBAGIAN SAHAM & ASET (KETUK KARTU)',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      letterSpacing: 0.3,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
                _BadgeKecilDuo(
                  teks: '~${metrik['expected_return_persen']}%/th',
                  warna: WarnaDuo.kuning,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...barisKartuAset,
            const SizedBox(height: 6),

            if (layarLebar)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: kartuSkor),
                  const SizedBox(width: 12),
                  Expanded(child: kartuSaran),
                ],
              )
            else ...[
              kartuSkor,
              const SizedBox(height: 12),
              kartuSaran,
            ],
            const SizedBox(height: 12),

            if (panduan != null) ...[
              KartuDuo(
                warna: Colors.white,
                anak: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _BadgeKecilDuo(
                      teks: 'MISI KEUANGAN NYATA',
                      warna: WarnaDuo.kuning,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      panduan['judul_tahap']?.toString() ??
                          'Langkah Praktis Keuangan Kamu',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: WarnaDuo.garisHitam,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: WarnaDuo.biruMuda,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: WarnaDuo.garisHitam,
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        'Target Dana Darurat (3–6× pengeluaran): ${formatSingkat(panduan['dana_darurat_min'] as num)} – ${formatSingkat(panduan['dana_darurat_ideal'] as num)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: WarnaDuo.garisHitam,
                        ),
                      ),
                    ),
                    if ((panduan['cara_beli_praktis']?.toString() ?? '')
                        .isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        panduan['cara_beli_praktis'].toString(),
                        style: const TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w800,
                          color: WarnaDuo.hijauBawah,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ...langkahNyata.asMap().entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: WarnaDuo.hijau,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: WarnaDuo.garisHitam,
                                  width: 1.8,
                                ),
                              ),
                              child: Text(
                                '${e.key + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                e.value,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.38,
                                  color: WarnaDuo.garisHitam,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            KartuDuo(
              warna: Colors.white,
              anak: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Porsi (${_namaGayaRamah(kodeProfil)})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      DonutAlokasiChart(perJenis: perJenis, ukuran: 122),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          children: perJenis.map((jenis) {
                            final kat = jenis['kategori'].toString();
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: warnaKategori(kat),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: WarnaDuo.garisHitam,
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      namaKategoriRamah(kat),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: WarnaDuo.garisHitam,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(jenis['persen'] as num).toStringAsFixed(1)}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: WarnaDuo.garisHitam,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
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
                    'Grafik Pertumbuhan Uang per Tahun',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total disetor: ${formatSingkat(ringkasan['total_setoran'] as num)} → '
                    'Tumbuh jadi: ${formatSingkat(nilaiAkhirNominal)}',
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: WarnaDuo.abuGelap,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GrafikProyeksiChart(
                    proyeksiPerTahun: proyeksi,
                    targetDana:
                        (input['target_dana_dihitung'] as num).toDouble(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: WarnaDuo.hijauMuda,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: WarnaDuo.garisHitam,
                        width: 1.8,
                      ),
                    ),
                    child: Text(
                      'Bonus gulung dividen (compounding): +${formatRupiah(ringkasan['tambahan_dari_compounding_rp'] as num)} (+${ringkasan['persen_tambahan_compounding']}%)!',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowHeight: 34,
                      dataRowMinHeight: 32,
                      dataRowMaxHeight: 36,
                      columnSpacing: 16,
                      columns: const [
                        DataColumn(label: Text('Umur')),
                        DataColumn(label: Text('Total Setor')),
                        DataColumn(label: Text('Uang Nanti')),
                        DataColumn(label: Text('Nilai Hari Ini')),
                      ],
                      rows: proyeksi.where((r) {
                        final th = r['tahun'] as int;
                        final akhir = proyeksi.last['tahun'] as int;
                        return th == 0 ||
                            th == akhir ||
                            (akhir <= 10 && th % 2 == 0) ||
                            th % 5 == 0;
                      }).map((r) {
                        final riil =
                            (r['daya_beli_hari_ini'] as num?) ??
                            (r['kekayaan_proyeksi'] as num);
                        return DataRow(
                          cells: [
                            DataCell(Text('${r['umur']} th')),
                            DataCell(
                              Text(formatSingkat(r['total_setoran'] as num)),
                            ),
                            DataCell(
                              Text(
                                formatSingkat(r['kekayaan_proyeksi'] as num),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatSingkat(riil),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: WarnaDuo.biruBawah,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            KartuDuo(
              warna: WarnaDuo.biruMuda,
              anak: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perkiraan Uang Bagi Hasil (Dividen) / Bulan',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatRupiah(dividenInfo['dividen_bulanan_tahun_terakhir'] as num)} / bulan',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                  if (dividenInfo['dividen_bulanan_daya_beli_hari_ini'] != null)
                    Text(
                      'Setara ${formatRupiah(dividenInfo['dividen_bulanan_daya_beli_hari_ini'] as num)}/bulan daya beli uang hari ini',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: WarnaDuo.abuGelap,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: WarnaDuo.garisHitam,
                        width: 1.8,
                      ),
                    ),
                    child: GrafikDividenChart(perTahun: dividenPerTahun),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _bangunKartuAset(
    BuildContext context,
    Map<String, dynamic> aset,
    int index,
  ) {
    final warna = _paletKartuSaham[index % _paletKartuSaham.length];
    final kode = aset['kode'].toString();
    final nama = namaResmiAset(kode, namaDariApi: aset['nama']?.toString());
    final persen = (aset['persen'] as num).toStringAsFixed(1);
    final setoranRp = formatSingkat(aset['setoran_bulanan_rp'] as num);
    final dividen = aset['yield_dividen_persen'];

    return KartuSahamKoleksi(
      kodeAset: kode,
      namaAset: nama,
      kategoriLabel: aset['kategori'].toString(),
      nilaiUtama: '$persen%',
      subNilai: '$setoranRp/bln',
      labelBawah: 'Div $dividen%',
      warnaKartu: warna,
      onTap: () => _bukaDetailKartuAset(context, aset, warna),
    );
  }
}

class _BadgeKecilDuo extends StatelessWidget {
  const _BadgeKecilDuo({required this.teks, required this.warna});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WarnaDuo.garisHitam, width: 1.8),
      ),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: WarnaDuo.garisHitam,
        ),
      ),
    );
  }
}

class _KotakRingkasNilai extends StatelessWidget {
  const _KotakRingkasNilai({
    required this.judul,
    required this.nilai,
    required this.sub,
    required this.warna,
  });

  final String judul;
  final String nilai;
  final String sub;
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w900,
              color: WarnaDuo.abuGelap,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nilai,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: WarnaDuo.garisHitam,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: WarnaDuo.abuGelap,
            ),
          ),
        ],
      ),
    );
  }
}

class _KolomSkenario extends StatelessWidget {
  const _KolomSkenario({
    required this.label,
    required this.nilai,
    this.utama = false,
  });

  final String label;
  final String nilai;
  final bool utama;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.8,
            fontWeight: FontWeight.w700,
            color: WarnaDuo.abuGelap,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          nilai,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: utama ? WarnaDuo.hijauBawah : WarnaDuo.garisHitam,
          ),
        ),
      ],
    );
  }
}

class _BarisInfoKosong extends StatelessWidget {
  const _BarisInfoKosong({
    required this.ikon,
    required this.warna,
    required this.teks,
  });

  final IconData ikon;
  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: WarnaDuo.garisHitam, width: 1.8),
          ),
          child: Icon(ikon, size: 19, color: WarnaDuo.garisHitam),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            teks,
            style: const TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w700,
              color: WarnaDuo.garisHitam,
            ),
          ),
        ),
      ],
    );
  }
}
