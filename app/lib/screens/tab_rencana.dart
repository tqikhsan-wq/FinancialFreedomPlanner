import 'package:flutter/material.dart';

import '../utils/format_rupiah.dart';
import '../widgets/duolingo_widgets.dart';

/// Halaman 1: Panggung Full-Screen 4-Langkah Bertahap ala Duolingo + Monster Friends.
/// Tidak kaku: setiap langkah ditemani karakter monster berbeda, animasi transisi membal,
/// dan tata letak responsif yang mengisi penuh seluruh layar HP maupun layar lebar.
class TabRencana extends StatefulWidget {
  const TabRencana({
    super.key,
    required this.sedangMemuat,
    required this.onHitung,
    this.setoranControllerEksternal,
  });

  final bool sedangMemuat;
  final Future<void> Function(Map<String, dynamic> payload) onHitung;
  final TextEditingController? setoranControllerEksternal;

  @override
  State<TabRencana> createState() => TabRencanaState();
}

class TabRencanaState extends State<TabRencana> {
  final _umurCtrl = TextEditingController(text: '25');
  final _umurTargetCtrl = TextEditingController(text: '40');
  final _penghasilanCtrl = TextEditingController(text: '8.000.000');
  final _pengeluaranCtrl = TextEditingController(text: '5.000.000');
  late final TextEditingController _setoranCtrl;
  final _nilaiTargetCtrl = TextEditingController(text: '1.000.000.000');
  final _modalAwalCtrl = TextEditingController(text: '0');

  int _langkah = 0; // 0..3 (4 langkah mudah)
  String _jenisTarget = 'jumlah_uang';
  String _profilRisiko = 'sedang';
  String _contohAktif = 'satu_miliar';
  bool _reinvestasiDividen = true;
  double _inflasiPersen = 3.5;
  String? _errorLokal;

  @override
  void initState() {
    super.initState();
    _setoranCtrl =
        widget.setoranControllerEksternal ??
        TextEditingController(text: '2.000.000');
  }

  @override
  void dispose() {
    _umurCtrl.dispose();
    _umurTargetCtrl.dispose();
    _penghasilanCtrl.dispose();
    _pengeluaranCtrl.dispose();
    if (widget.setoranControllerEksternal == null) {
      _setoranCtrl.dispose();
    }
    _nilaiTargetCtrl.dispose();
    _modalAwalCtrl.dispose();
    super.dispose();
  }

  void isiContohPemula() => _pakaiContoh(
    kodeContoh: 'pemula',
    umur: 22,
    umurTarget: 45,
    penghasilan: 4200000,
    pengeluaran: 3600000,
    setoran: 500000,
    jenisTarget: 'jumlah_uang',
    nilaiTarget: 350000000,
    modalAwal: 1500000,
    profil: 'sedang',
  );

  void isiContohSatuMiliar() => _pakaiContoh(
    kodeContoh: 'satu_miliar',
    umur: 25,
    umurTarget: 40,
    penghasilan: 8000000,
    pengeluaran: 5000000,
    setoran: 2000000,
    jenisTarget: 'jumlah_uang',
    nilaiTarget: 1000000000,
    modalAwal: 0,
    profil: 'sedang',
  );

  void isiContohPasif() => _pakaiContoh(
    kodeContoh: 'pasif',
    umur: 28,
    umurTarget: 48,
    penghasilan: 12000000,
    pengeluaran: 5000000,
    setoran: 5000000,
    jenisTarget: 'penghasilan_pasif',
    nilaiTarget: 5000000,
    modalAwal: 50000000,
    profil: 'sedang',
  );

  void _pakaiContoh({
    required String kodeContoh,
    required int umur,
    required int umurTarget,
    required num penghasilan,
    required num pengeluaran,
    required num setoran,
    required String jenisTarget,
    required num nilaiTarget,
    required num modalAwal,
    required String profil,
  }) {
    setState(() {
      _contohAktif = kodeContoh;
      _umurCtrl.text = '$umur';
      _umurTargetCtrl.text = '$umurTarget';
      _penghasilanCtrl.text = formatRupiah(penghasilan).replaceFirst('Rp', '');
      _pengeluaranCtrl.text = formatRupiah(pengeluaran).replaceFirst('Rp', '');
      _setoranCtrl.text = formatRupiah(setoran).replaceFirst('Rp', '');
      _jenisTarget = jenisTarget;
      _nilaiTargetCtrl.text = formatRupiah(nilaiTarget).replaceFirst('Rp', '');
      _modalAwalCtrl.text = formatRupiah(modalAwal).replaceFirst('Rp', '');
      _profilRisiko = profil;
      _errorLokal = null;
    });
  }

  void _ubahJenisTarget(String jenisBaru) {
    if (_jenisTarget == jenisBaru) return;
    setState(() {
      _jenisTarget = jenisBaru;
      if (jenisBaru == 'penghasilan_pasif') {
        final pengeluaran = parseAngka(_pengeluaranCtrl.text, bawaan: 5000000);
        _nilaiTargetCtrl.text =
            formatRupiah(pengeluaran > 0 ? pengeluaran : 5000000)
                .replaceFirst('Rp', '');
      } else {
        _nilaiTargetCtrl.text = '1.000.000.000';
      }
    });
  }

  void _ubahUmur(TextEditingController ctrl, int delta, int min, int maks) {
    final sekarang = parseBulat(ctrl.text, bawaan: min);
    final baru = (sekarang + delta).clamp(min, maks);
    setState(() {
      ctrl.text = '$baru';
      _errorLokal = null;
    });
  }

  bool _validasiLangkahSaatIni() {
    final umur = parseBulat(_umurCtrl.text);
    final umurTarget = parseBulat(_umurTargetCtrl.text);
    final penghasilan = parseAngka(_penghasilanCtrl.text);
    final pengeluaran = parseAngka(_pengeluaranCtrl.text);
    final setoran = parseAngka(_setoranCtrl.text);
    final nilaiTarget = parseAngka(_nilaiTargetCtrl.text);
    final modalAwal = parseAngka(_modalAwalCtrl.text);

    if (_langkah == 0) {
      if (umur < 15 || umur > 80) {
        setState(() => _errorLokal = 'Umur sekarang isi antara 15–80 tahun ya.');
        return false;
      }
      if (umurTarget <= umur || (umurTarget - umur) > 50) {
        setState(
          () => _errorLokal =
              'Umur target harus lebih besar dari umur sekarang (maksimal selisih 50 tahun).',
        );
        return false;
      }
    } else if (_langkah == 1) {
      if (penghasilan <= 0) {
        setState(() => _errorLokal = 'Isi penghasilan bulanan kamu dulu ya.');
        return false;
      }
    } else if (_langkah == 2) {
      if (_jenisTarget == 'jumlah_uang' && nilaiTarget <= 0) {
        setState(() => _errorLokal = 'Target uang harus lebih dari Rp0 ya.');
        return false;
      }
      if (_jenisTarget == 'penghasilan_pasif' &&
          nilaiTarget <= 0 &&
          pengeluaran <= 0) {
        setState(
          () => _errorLokal = 'Isi uang bulanan yang kamu inginkan nanti ya.',
        );
        return false;
      }
      if (modalAwal + setoran <= 0) {
        setState(
          () => _errorLokal =
              'Rencana nabung atau modal awal minimal salah satu harus diisi lebih dari Rp0.',
        );
        return false;
      }
    }
    setState(() => _errorLokal = null);
    return true;
  }

  void _lanjutLangkah() {
    if (!_validasiLangkahSaatIni()) return;
    if (_langkah < 3) {
      setState(() => _langkah++);
    } else {
      _kirimForm();
    }
  }

  void _kirimForm() {
    final umur = parseBulat(_umurCtrl.text);
    final umurTarget = parseBulat(_umurTargetCtrl.text);
    final penghasilan = parseAngka(_penghasilanCtrl.text);
    final pengeluaran = parseAngka(_pengeluaranCtrl.text);
    final setoran = parseAngka(_setoranCtrl.text);
    final nilaiTarget = parseAngka(_nilaiTargetCtrl.text);
    final modalAwal = parseAngka(_modalAwalCtrl.text);

    if (umur < 15 ||
        umur > 80 ||
        umurTarget <= umur ||
        (umurTarget - umur) > 50) {
      setState(() {
        _langkah = 0;
        _errorLokal = 'Cek lagi umur sekarang dan umur target kamu ya.';
      });
      return;
    }
    if (penghasilan <= 0) {
      setState(() {
        _langkah = 1;
        _errorLokal = 'Penghasilan per bulan harus lebih dari Rp0.';
      });
      return;
    }
    if ((_jenisTarget == 'jumlah_uang' && nilaiTarget <= 0) ||
        (modalAwal + setoran <= 0)) {
      setState(() {
        _langkah = 2;
        _errorLokal = 'Pastikan target uang dan rencana tabungan sudah terisi.';
      });
      return;
    }

    setState(() => _errorLokal = null);
    widget.onHitung({
      'umur': umur,
      'umur_target': umurTarget,
      'penghasilan_per_bulan': penghasilan,
      'pengeluaran_per_bulan': pengeluaran,
      'jenis_target': _jenisTarget,
      'nilai_target': nilaiTarget,
      'modal_awal': modalAwal,
      'setoran_bulanan': setoran,
      'profil_risiko': _profilRisiko,
      'reinvestasi_dividen': _reinvestasiDividen,
      'inflasi_tahunan_persen': _inflasiPersen,
    });
  }

  @override
  Widget build(BuildContext context) {
    final umur = parseBulat(_umurCtrl.text);
    final umurTarget = parseBulat(_umurTargetCtrl.text);
    final jangkaWaktu = umurTarget - umur;

    final penghasilan = parseAngka(_penghasilanCtrl.text);
    final pengeluaran = parseAngka(_pengeluaranCtrl.text);
    final kemampuanMenabung = penghasilan - pengeluaran;
    final setoran = parseAngka(_setoranCtrl.text);
    final nilaiTarget = parseAngka(_nilaiTargetCtrl.text);

    final dasarPasif = nilaiTarget > 0 ? nilaiTarget : pengeluaran;
    final kebutuhanDanaPasif = dasarPasif * 12 * 25;

    final labelTabLangkah = ['1. Umur', '2. Uang', '3. Impian', '4. Karakter'];
    final keyboardTerbuka = MediaQuery.viewInsetsOf(context).bottom > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layarLebar = constraints.maxWidth >= 700;
        final ruangBawahDock = keyboardTerbuka ? 16.0 : 92.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(14, 6, 14, ruangBawahDock),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - ruangBawahDock - 6).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // BAGIAN ATAS & TENGAH: Progres + Isi Cepat + Panggung Karakter Langkah Aktif
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BarProgresDuo(
                      langkahSekarang: _langkah + 1,
                      totalLangkah: 4,
                      onKembali: _langkah > 0
                          ? () => setState(() {
                              _langkah--;
                              _errorLokal = null;
                            })
                          : null,
                    ),
                    const SizedBox(height: 10),

                    // Pil Langkah Lentur (bisa diketuk langsung)
                    Row(
                      children: List.generate(4, (i) {
                        final aktif = _langkah == i;
                        final selesai = i < _langkah;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                            child: TekanEmpukDuo(
                              jarakTekan: 2,
                              onTap: () => setState(() {
                                _langkah = i;
                                _errorLokal = null;
                              }),
                              anak: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutBack,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7.5,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: aktif
                                      ? WarnaDuo.kuning
                                      : (selesai
                                            ? WarnaDuo.hijauMuda
                                            : Colors.white),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: aktif || selesai
                                        ? WarnaDuo.garisHitam
                                        : WarnaDuo.abuGaris,
                                    width: aktif ? 2.2 : 1.8,
                                  ),
                                ),
                                child: Text(
                                  labelTabLangkah[i],
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w900,
                                    color: aktif || selesai
                                        ? WarnaDuo.garisHitam
                                        : WarnaDuo.abuGelap,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),

                    // Baris Isi Cepat 1-Klik
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ChipContohDuo(
                            label: 'Pemula (< Rp1 Jt)',
                            aktif: _contohAktif == 'pemula',
                            warnaAktif: WarnaDuo.kuning,
                            onTap: isiContohPemula,
                          ),
                          const SizedBox(width: 7),
                          _ChipContohDuo(
                            label: 'Target Rp1 Miliar',
                            aktif: _contohAktif == 'satu_miliar',
                            warnaAktif: WarnaDuo.hijauMuda,
                            onTap: isiContohSatuMiliar,
                          ),
                          const SizedBox(width: 7),
                          _ChipContohDuo(
                            label: 'Hidup dari Pasif',
                            aktif: _contohAktif == 'pasif',
                            warnaAktif: WarnaDuo.biruMuda,
                            onTap: isiContohPasif,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // PANGGUNG UTAMA DENGAN ANIMASI MEMBAL HALUS ANTAR LANGKAH
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.96,
                            end: 1.0,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey<int>(_langkah),
                        child: _langkah == 0
                            ? _bangunLangkahUmur(jangkaWaktu, layarLebar)
                            : (_langkah == 1
                                  ? _bangunLangkahUang(
                                      kemampuanMenabung,
                                      setoran,
                                      layarLebar,
                                    )
                                  : (_langkah == 2
                                        ? _bangunLangkahImpian(
                                            dasarPasif,
                                            kebutuhanDanaPasif,
                                          )
                                        : _bangunLangkahKarakter(layarLebar))),
                      ),
                    ),

                    if (_errorLokal != null) ...[
                      const SizedBox(height: 12),
                      KartuDuo(
                        warna: WarnaDuo.merahMuda,
                        warnaBayangan: WarnaDuo.merahBawah,
                        padding: const EdgeInsets.all(12),
                        anak: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: WarnaDuo.merahBawah,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorLokal!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // BAGIAN BAWAH MENGALIR ALAMI (Tanpa kotak penjara kaku)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Column(
                    children: [
                      TombolDuo(
                        teks: _langkah < 3
                            ? 'LANJUT'
                            : 'Lihat Rencana & Prediksi',
                        ikon: _langkah < 3
                            ? Icons.arrow_forward_rounded
                            : Icons.rocket_launch_rounded,
                        memuat: widget.sedangMemuat,
                        onTap: _lanjutLangkah,
                      ),
                      if (_langkah < 3 && !keyboardTerbuka) ...[
                        const SizedBox(height: 8),
                        TekanEmpukDuo(
                          jarakTekan: 2,
                          onTap: widget.sedangMemuat ? null : _kirimForm,
                          anak: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: WarnaDuo.biruMuda,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: WarnaDuo.garisHitam,
                                width: 1.7,
                              ),
                            ),
                            child: const Text(
                              'Langsung Lihat Hasil dengan Angka Ini ⚡',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 11.8,
                                color: WarnaDuo.garisHitam,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// LANGKAH 1: Ditemani Monster Kacang Tiga Tingkat (Three Green Beans) di panggung cerah!
  Widget _bangunLangkahUmur(int jangkaWaktu, bool layarLebar) {
    final kotakSekarang = KartuDuo(
      warna: WarnaDuo.kuningMuda,
      anak: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'UMUR KAMU SEKARANG',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11.8,
              letterSpacing: 0.5,
              color: WarnaDuo.garisHitam,
            ),
          ),
          const SizedBox(height: 10),
          _KontrolAngkaPlusMinus(
            controller: _umurCtrl,
            akhiran: 'tahun',
            onKurang: () => _ubahUmur(_umurCtrl, -1, 15, 80),
            onTambah: () => _ubahUmur(_umurCtrl, 1, 15, 80),
            onKetik: (_) => setState(() {}),
          ),
        ],
      ),
    );

    final kotakTarget = KartuDuo(
      warna: WarnaDuo.biruMuda,
      anak: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TARGET UMUR BEBAS FINANSIAL',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11.8,
              letterSpacing: 0.5,
              color: WarnaDuo.garisHitam,
            ),
          ),
          const SizedBox(height: 10),
          _KontrolAngkaPlusMinus(
            controller: _umurTargetCtrl,
            akhiran: 'tahun',
            onKurang: () => _ubahUmur(_umurTargetCtrl, -1, 16, 95),
            onTambah: () => _ubahUmur(_umurTargetCtrl, 1, 16, 95),
            onKetik: (_) => setState(() {}),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MaskotBicaraDuo(
          monster: JenisMonster.greenBeans,
          warnaBalon: Colors.white,
          pesan: 'Hai! Aku Bean, teman perjalanan uangmu!',
          subPesan:
              'Kita mulai santai ya: umur kamu sekarang berapa, dan pengen merdeka finansial umur berapa?',
        ),
        const SizedBox(height: 14),
        if (layarLebar)
          Row(
            children: [
              Expanded(child: kotakSekarang),
              const SizedBox(width: 12),
              Expanded(child: kotakTarget),
            ],
          )
        else ...[
          kotakSekarang,
          const SizedBox(height: 12),
          kotakTarget,
        ],
        const SizedBox(height: 12),
        KartuDuo(
          warna: jangkaWaktu > 0 ? WarnaDuo.kuning : WarnaDuo.merahMuda,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          anak: Row(
            children: [
              Icon(
                jangkaWaktu > 0
                    ? Icons.auto_awesome_rounded
                    : Icons.warning_amber_rounded,
                color: WarnaDuo.garisHitam,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  jangkaWaktu > 0
                      ? 'Lama waktu menabung: $jangkaWaktu tahun'
                      : 'Umur target harus lebih besar dari umur sekarang!',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// LANGKAH 2: Ditemani Kelinci Raja Merah (Red Bunny) / Katak 5 Mata!
  Widget _bangunLangkahUang(
    double kemampuanMenabung,
    double setoran,
    bool layarLebar,
  ) {
    final danaKecil =
        kemampuanMenabung > 0 &&
        (setoran < 1000000 || kemampuanMenabung < 1000000);
    final berlebih = kemampuanMenabung <= 0 || setoran > kemampuanMenabung;

    final fieldGaji = _FieldBesarDuo(
      controller: _penghasilanCtrl,
      label: 'Gaji / Penghasilan per Bulan',
      awalan: 'Rp ',
      warnaFokus: WarnaDuo.hijau,
      onChanged: (_) => setState(() {}),
    );

    final fieldKeluar = _FieldBesarDuo(
      controller: _pengeluaranCtrl,
      label: 'Pengeluaran Rutin per Bulan',
      awalan: 'Rp ',
      warnaFokus: WarnaDuo.biru,
      onChanged: (_) => setState(() {}),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MaskotBicaraDuo(
          monster: danaKecil
              ? JenisMonster.redBunny
              : JenisMonster.frogFiveEyes,
          warnaBalon: danaKecil ? WarnaDuo.kuningMuda : WarnaDuo.hijauMuda,
          pesan: danaKecil
              ? 'Dana nabung di bawah Rp1 juta/bln? Santai banget!'
              : 'Yuk cek uang masuk & keluar tiap bulan!',
          subPesan: danaKecil
              ? 'Fokus utama perbanyak income dulu sambil tetap rutin nabung sedikit-sedikit ya.'
              : 'Sisa uang amanmu langsung dihitung otomatis di bawah ini.',
        ),
        const SizedBox(height: 14),
        KartuDuo(
          warna: Colors.white,
          anak: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (layarLebar)
                Row(
                  children: [
                    Expanded(child: fieldGaji),
                    const SizedBox(width: 12),
                    Expanded(child: fieldKeluar),
                  ],
                )
              else ...[
                fieldGaji,
                const SizedBox(height: 12),
                fieldKeluar,
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: kemampuanMenabung > 0
                      ? WarnaDuo.hijauMuda
                      : WarnaDuo.merahMuda,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WarnaDuo.garisHitam, width: 1.9),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.savings_rounded,
                      size: 20,
                      color: WarnaDuo.garisHitam,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sisa uang aman ditabung: ${formatRupiah(kemampuanMenabung)} / bln',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.8,
                          color: WarnaDuo.garisHitam,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _FieldBesarDuo(
                controller: _setoranCtrl,
                label: 'Rencana Nabung Investasi per Bulan',
                awalan: 'Rp ',
                warnaFokus: WarnaDuo.hijau,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  if (kemampuanMenabung > 0)
                    _TombolNominalCepat(
                      label: 'Pakai Semua Sisa',
                      warna: WarnaDuo.kuning,
                      onTap: () => setState(() {
                        _setoranCtrl.text = formatRupiah(
                          kemampuanMenabung,
                        ).replaceFirst('Rp', '');
                      }),
                    ),
                  _TombolNominalCepat(
                    label: 'Rp300 rb',
                    onTap: () => setState(() => _setoranCtrl.text = '300.000'),
                  ),
                  _TombolNominalCepat(
                    label: 'Rp500 rb',
                    onTap: () => setState(() => _setoranCtrl.text = '500.000'),
                  ),
                  _TombolNominalCepat(
                    label: 'Rp2 Juta',
                    onTap: () =>
                        setState(() => _setoranCtrl.text = '2.000.000'),
                  ),
                ],
              ),
              if (berlebih) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: WarnaDuo.kuningMuda,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WarnaDuo.garisHitam, width: 1.7),
                  ),
                  child: Text(
                    kemampuanMenabung <= 0
                        ? 'Pengeluaran kamu sudah >= penghasilan. Kurangi pengeluaran dulu yuk!'
                        : 'Hati-hati: rencana nabung lebih besar ${formatRupiah(setoran - kemampuanMenabung)}/bln dari sisa gaji.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// LANGKAH 3: Ditemani Monster Mata Satu Bertanduk (Mr. Eyes) + 2 Kartu Poster Impian!
  Widget _bangunLangkahImpian(double dasarPasif, double kebutuhanDanaPasif) {
    final isUang = _jenisTarget == 'jumlah_uang';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MaskotBicaraDuo(
          monster: JenisMonster.cyclopsHorn,
          warnaBalon: WarnaDuo.biruMuda,
          pesan: 'Fokus ke satu target impianmu!',
          subPesan:
              'Mau kumpulkan sejumlah uang besar, atau mau dapat gaji pasif tiap bulan?',
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: KartuDuo(
                onTap: () => _ubahJenisTarget('jumlah_uang'),
                warna: isUang ? WarnaDuo.kuning : Colors.white,
                tebalGaris: isUang ? 2.8 : 2.0,
                padding: const EdgeInsets.all(13),
                anak: Column(
                  children: [
                    const KarakterMonsterKoleksi(
                      jenis: JenisMonster.crimsonGhost,
                      ukuran: 62,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'PUNYA UANG BESAR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Misal Rp500 Jt / Rp1 M',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.black.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KartuDuo(
                onTap: () => _ubahJenisTarget('penghasilan_pasif'),
                warna: !isUang ? WarnaDuo.biru : Colors.white,
                tebalGaris: !isUang ? 2.8 : 2.0,
                padding: const EdgeInsets.all(13),
                anak: Column(
                  children: [
                    const KarakterMonsterKoleksi(
                      jenis: JenisMonster.frogFiveEyes,
                      ukuran: 62,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'GAJI PASIF BULANAN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        color: WarnaDuo.garisHitam,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dapat uang tiap bulan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.black.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        KartuDuo(
          warna: Colors.white,
          anak: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FieldBesarDuo(
                controller: _nilaiTargetCtrl,
                label: isUang
                    ? 'Berapa Target Uang Impian Kamu?'
                    : 'Pengen Dapat Uang Berapa Tiap Bulan?',
                awalan: 'Rp ',
                warnaFokus: WarnaDuo.hijau,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: isUang
                    ? [
                        _TombolNominalCepat(
                          label: 'Rp350 Jt',
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '350.000.000',
                          ),
                        ),
                        _TombolNominalCepat(
                          label: 'Rp500 Jt',
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '500.000.000',
                          ),
                        ),
                        _TombolNominalCepat(
                          label: 'Rp1 Miliar',
                          warna: WarnaDuo.kuningMuda,
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '1.000.000.000',
                          ),
                        ),
                      ]
                    : [
                        _TombolNominalCepat(
                          label: 'Rp3 Jt/bln',
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '3.000.000',
                          ),
                        ),
                        _TombolNominalCepat(
                          label: 'Rp5 Jt/bln',
                          warna: WarnaDuo.biruMuda,
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '5.000.000',
                          ),
                        ),
                        _TombolNominalCepat(
                          label: 'Rp10 Jt/bln',
                          onTap: () => setState(
                            () => _nilaiTargetCtrl.text = '10.000.000',
                          ),
                        ),
                      ],
              ),
              if (!isUang) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: WarnaDuo.biruMuda,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WarnaDuo.garisHitam, width: 1.7),
                  ),
                  child: Text(
                    'Supaya dapat ${formatRupiah(dasarPasif)}/bulan tanpa kerja, butuh tabungan ${formatRupiah(kebutuhanDanaPasif)} (25× pengeluaran setahun).',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _FieldBesarDuo(
                controller: _modalAwalCtrl,
                label: 'Tabungan / Modal Awal Sekarang (boleh Rp0)',
                awalan: 'Rp ',
                warnaFokus: WarnaDuo.biru,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// LANGKAH 4: Pilih Kartu Poster Karakter Monster Gaya Investasi (Biru, Kuning, Merah)!
  Widget _bangunLangkahKarakter(bool layarLebar) {
    final kartuAman = _KartuPosterGayaInvestasi(
      kategori: 'PROFIL STABIL',
      judul: 'SI AMAN',
      subjudul: 'Tenang & stabil. Fokus Emas & Surat Utang.',
      monster: JenisMonster.frogFiveEyes,
      warnaKartu: WarnaDuo.biru,
      terpilih: _profilRisiko == 'aman',
      vertikalPenuh: layarLebar,
      onTap: () => setState(() => _profilRisiko = 'aman'),
    );

    final kartuSeimbang = _KartuPosterGayaInvestasi(
      kategori: 'PALING FAVORIT',
      judul: 'SI SEIMBANG',
      subjudul: 'Seimbang antara Saham Dividen Indonesia & Emas.',
      monster: JenisMonster.crimsonGhost,
      warnaKartu: WarnaDuo.kuning,
      terpilih: _profilRisiko == 'sedang',
      vertikalPenuh: layarLebar,
      onTap: () => setState(() => _profilRisiko = 'sedang'),
    );

    final kartuBerani = _KartuPosterGayaInvestasi(
      kategori: 'AGRESIF TUMBUH',
      judul: 'SI BERANI',
      subjudul: 'Kejar pertumbuhan tinggi di Saham & Kripto.',
      monster: JenisMonster.blueFourHands,
      warnaKartu: WarnaDuo.merah,
      terpilih: _profilRisiko == 'berani',
      vertikalPenuh: layarLebar,
      onTap: () => setState(() => _profilRisiko = 'berani'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MaskotBicaraDuo(
          monster: JenisMonster.crimsonGhost,
          warnaBalon: WarnaDuo.kuningMuda,
          pesan: 'Pilih Monster Partner Investasimu!',
          subPesan:
              'Ketuk salah satu kartu karakter di bawah ini sesuai kenyamanan hatimu.',
        ),
        const SizedBox(height: 14),
        if (layarLebar)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kartuAman),
              const SizedBox(width: 10),
              Expanded(child: kartuSeimbang),
              const SizedBox(width: 10),
              Expanded(child: kartuBerani),
            ],
          )
        else ...[
          kartuAman,
          const SizedBox(height: 10),
          kartuSeimbang,
          const SizedBox(height: 10),
          kartuBerani,
        ],
        const SizedBox(height: 12),
        KartuDuo(
          warna: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          anak: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Belikan saham lagi dari bagi hasil (dividen)',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Efek gulung bunga-berbunga makin kencang!',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: WarnaDuo.abuGelap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _reinvestasiDividen,
                    activeTrackColor: WarnaDuo.hijau,
                    onChanged: (v) => setState(() => _reinvestasiDividen = v),
                  ),
                ],
              ),
              const Divider(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Kenaikan harga barang (inflasi)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${_inflasiPersen.toStringAsFixed(1)}%/th',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      color: WarnaDuo.hijauBawah,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _inflasiPersen,
                min: 0.0,
                max: 8.0,
                divisions: 16,
                activeColor: WarnaDuo.hijau,
                onChanged: (v) => setState(() => _inflasiPersen = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChipContohDuo extends StatelessWidget {
  const _ChipContohDuo({
    required this.label,
    required this.aktif,
    required this.warnaAktif,
    required this.onTap,
  });

  final String label;
  final bool aktif;
  final Color warnaAktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TekanEmpukDuo(
      onTap: onTap,
      jarakTekan: 2,
      anak: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
        decoration: BoxDecoration(
          color: aktif ? warnaAktif : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WarnaDuo.garisHitam, width: 1.9),
          boxShadow: aktif
              ? const [
                  BoxShadow(color: WarnaDuo.garisHitam, offset: Offset(0, 2)),
                ]
              : null,
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: WarnaDuo.garisHitam,
          ),
        ),
      ),
    );
  }
}

class _KontrolAngkaPlusMinus extends StatelessWidget {
  const _KontrolAngkaPlusMinus({
    required this.controller,
    required this.akhiran,
    required this.onKurang,
    required this.onTambah,
    required this.onKetik,
  });

  final TextEditingController controller;
  final String akhiran;
  final VoidCallback onKurang;
  final VoidCallback onTambah;
  final ValueChanged<String> onKetik;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TombolKotakKecil(
          ikon: Icons.remove_rounded,
          onTap: onKurang,
          warna: Colors.white,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            onChanged: onKetik,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 23,
              color: WarnaDuo.garisHitam,
            ),
            decoration: InputDecoration(
              suffixText: akhiran,
              suffixStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: WarnaDuo.abuGelap,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: WarnaDuo.garisHitam,
                  width: 2.1,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: WarnaDuo.garisHitam,
                  width: 2.1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _TombolKotakKecil(
          ikon: Icons.add_rounded,
          onTap: onTambah,
          warna: WarnaDuo.hijauMuda,
        ),
      ],
    );
  }
}

class _TombolKotakKecil extends StatelessWidget {
  const _TombolKotakKecil({
    required this.ikon,
    required this.onTap,
    this.warna = Colors.white,
  });

  final IconData ikon;
  final VoidCallback onTap;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return TekanEmpukDuo(
      onTap: onTap,
      jarakTekan: 2.5,
      anak: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: warna,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: WarnaDuo.garisHitam, width: 2.1),
          boxShadow: const [
            BoxShadow(color: WarnaDuo.garisHitam, offset: Offset(0, 3)),
          ],
        ),
        child: Icon(ikon, color: WarnaDuo.garisHitam, size: 25),
      ),
    );
  }
}

class _FieldBesarDuo extends StatelessWidget {
  const _FieldBesarDuo({
    required this.controller,
    required this.label,
    this.awalan,
    required this.warnaFokus,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? awalan;
  final Color warnaFokus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
            color: WarnaDuo.garisHitam,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          onChanged: onChanged,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 17.5,
            color: WarnaDuo.garisHitam,
          ),
          decoration: InputDecoration(
            prefixText: awalan,
            prefixStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: WarnaDuo.abuGelap,
            ),
            filled: true,
            fillColor: WarnaDuo.latarLembut,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: WarnaDuo.garisHitam,
                width: 2.1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: WarnaDuo.garisHitam,
                width: 2.1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: warnaFokus, width: 2.7),
            ),
          ),
        ),
      ],
    );
  }
}

class _TombolNominalCepat extends StatelessWidget {
  const _TombolNominalCepat({
    required this.label,
    required this.onTap,
    this.warna = Colors.white,
  });

  final String label;
  final VoidCallback onTap;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return TekanEmpukDuo(
      onTap: onTap,
      jarakTekan: 2,
      anak: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: warna,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: WarnaDuo.garisHitam, width: 1.7),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: WarnaDuo.garisHitam,
          ),
        ),
      ),
    );
  }
}

class _KartuPosterGayaInvestasi extends StatelessWidget {
  const _KartuPosterGayaInvestasi({
    required this.kategori,
    required this.judul,
    required this.subjudul,
    required this.monster,
    required this.warnaKartu,
    required this.terpilih,
    required this.vertikalPenuh,
    required this.onTap,
  });

  final String kategori;
  final String judul;
  final String subjudul;
  final JenisMonster monster;
  final Color warnaKartu;
  final bool terpilih;
  final bool vertikalPenuh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lencanaCentang = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: terpilih ? Colors.white : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WarnaDuo.garisHitam, width: 2.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            terpilih
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 16,
            color: WarnaDuo.garisHitam,
          ),
          const SizedBox(width: 4),
          Text(
            terpilih ? 'AKTIF' : 'PILIH',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: WarnaDuo.garisHitam,
            ),
          ),
        ],
      ),
    );

    if (vertikalPenuh) {
      return KartuDuo(
        onTap: onTap,
        warna: terpilih ? warnaKartu : Colors.white,
        tebalGaris: terpilih ? 3.0 : 2.1,
        tinggiBayangan: terpilih ? 5.5 : 3.0,
        padding: const EdgeInsets.all(14),
        anak: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    kategori,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
                lencanaCentang,
              ],
            ),
            const SizedBox(height: 4),
            Text(
              judul,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: WarnaDuo.garisHitam,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: KarakterMonsterKoleksi(jenis: monster, ukuran: 92),
            ),
            const SizedBox(height: 8),
            Text(
              subjudul,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: WarnaDuo.garisHitam,
              ),
            ),
          ],
        ),
      );
    }

    return KartuDuo(
      onTap: onTap,
      warna: terpilih ? warnaKartu : Colors.white,
      tebalGaris: terpilih ? 3.0 : 2.1,
      tinggiBayangan: terpilih ? 5.0 : 3.0,
      padding: const EdgeInsets.all(13),
      anak: Row(
        children: [
          KarakterMonsterKoleksi(jenis: monster, ukuran: 72),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kategori,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
                Text(
                  judul,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    letterSpacing: -0.2,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subjudul,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          lencanaCentang,
        ],
      ),
    );
  }
}
