import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import '../utils/format_rupiah.dart';

/// Mesin perhitungan mandiri di dalam HP (Offline Fallback Engine).
/// Memakai 100% data asli dari ml/metrics.json dan hasil Markowitz dataset 2010–2026
/// agar aplikasi tetap berjalan instan di HP walau server Wi-Fi/Cloud sedang mati.
class LocalEngineService {
  Map<String, dynamic>? _cacheMetrics;
  Map<String, dynamic>? _cacheMarkowitz;

  Future<Map<String, dynamic>> ambilEvaluasiLokal() async {
    _cacheMetrics ??=
        jsonDecode(await rootBundle.loadString('assets/metrics_asli.json'))
            as Map<String, dynamic>;
    return _cacheMetrics!;
  }

  Future<Map<String, dynamic>> _muatMarkowitz() async {
    _cacheMarkowitz ??=
        jsonDecode(await rootBundle.loadString('assets/markowitz_asli.json'))
            as Map<String, dynamic>;
    return _cacheMarkowitz!;
  }

  /// Menjalankan simulasi bulanan, compounding dividen, 5.000x Monte Carlo,
  /// potongan inflasi, dan panduan keuangan nyata persis seperti api/main.py.
  Future<Map<String, dynamic>> hitungRekomendasiLokal(
    Map<String, dynamic> req,
  ) async {
    final dataMkw = await _muatMarkowitz();
    final semuaProfil = dataMkw['semua_profil'] as Map<String, dynamic>;

    final umur = (req['umur'] as num).toInt();
    final umurTarget = (req['umur_target'] as num).toInt();
    final penghasilan = (req['penghasilan_per_bulan'] as num).toDouble();
    final pengeluaran = (req['pengeluaran_per_bulan'] as num).toDouble();
    final jenisTarget = (req['jenis_target'] ?? 'jumlah_uang')
        .toString()
        .toLowerCase();
    final nilaiTarget = ((req['nilai_target'] as num?) ?? 0).toDouble();
    final modalAwal = ((req['modal_awal'] as num?) ?? 0).toDouble();
    final profilKey = (req['profil_risiko'] ?? 'sedang')
        .toString()
        .toLowerCase();
    final reinvestasi = (req['reinvestasi_dividen'] as bool?) ?? true;
    final inflasiPersen =
        ((req['inflasi_tahunan_persen'] as num?) ?? 3.5).toDouble();
    final jumlahSimulasi = ((req['jumlah_simulasi'] as num?) ?? 5000).toInt();

    final portofolio = semuaProfil[profilKey] as Map<String, dynamic>;
    final rHargaTh = (dataMkw['return_harga_tahunan'] as List)
        .map((e) => (e as num).toDouble())
        .toList();
    final divTh = (dataMkw['yield_dividen_tahunan'] as List)
        .map((e) => (e as num).toDouble())
        .toList();

    final jangkaWaktu = umurTarget - umur;
    final kemampuanMenabung = penghasilan - pengeluaran;
    final setoranDipakai = req['setoran_bulanan'] != null
        ? (req['setoran_bulanan'] as num).toDouble()
        : math.max(0.0, kemampuanMenabung);

    final lajuInflasi = inflasiPersen / 100.0;
    final faktorInflasiAkhir = math.pow(1.0 + lajuInflasi, jangkaWaktu);

    // 1. Peringatan kemampuan menabung
    bool adaPeringatan = false;
    int selisihLebih = 0;
    String? pesanPeringatan;
    if (kemampuanMenabung <= 0) {
      adaPeringatan = true;
      selisihLebih = setoranDipakai.round();
      pesanPeringatan =
          'Perhatian: Pengeluaran bulanan sudah menyamai/melebihi penghasilan.';
    } else if (setoranDipakai > kemampuanMenabung) {
      adaPeringatan = true;
      selisihLebih = (setoranDipakai - kemampuanMenabung).round();
      pesanPeringatan =
          'Perhatian: Setoran melebihi sisa penghasilan sebesar ${formatRupiah(selisihLebih)}/bln.';
    }

    // 2. Hitung target dana (aturan 25x untuk penghasilan pasif)
    late final double targetDana;
    late final String penjelasanTarget;
    if (jenisTarget == 'penghasilan_pasif') {
      final dasar = nilaiTarget > 0 ? nilaiTarget : pengeluaran;
      targetDana = dasar * 12.0 * 25.0;
      penjelasanTarget =
          'Target penghasilan pasif ${formatRupiah(dasar)}/bln x 25 th = ${formatRupiah(targetDana)}.';
    } else {
      targetDana = nilaiTarget;
      penjelasanTarget = 'Target kekayaan sebesar ${formatRupiah(targetDana)}.';
    }

    // 3. Simulasi bulanan dengan & tanpa compounding dividen
    final simDengan = _simulasiBulanan(
      modalAwal: modalAwal,
      setoranBulanan: setoranDipakai,
      durasiTahun: jangkaWaktu,
      portofolio: portofolio,
      rHargaTh: rHargaTh,
      divTh: divTh,
      targetKekayaan: targetDana,
      reinvestasiDividen: true,
    );
    final simTanpa = _simulasiBulanan(
      modalAwal: modalAwal,
      setoranBulanan: setoranDipakai,
      durasiTahun: jangkaWaktu,
      portofolio: portofolio,
      rHargaTh: rHargaTh,
      divTh: divTh,
      targetKekayaan: targetDana,
      reinvestasiDividen: false,
    );
    final simAktif = reinvestasi ? simDengan : simTanpa;
    final selisihComp =
        (simDengan['nilai_akhir'] as int) - (simTanpa['nilai_akhir'] as int);
    final persenComp = (simTanpa['nilai_akhir'] as int) > 0
        ? (selisihComp / (simTanpa['nilai_akhir'] as int)) * 100.0
        : 0.0;

    // 4. Simulasi Monte Carlo 5.000x
    final mc = _simulasiMonteCarlo(
      modalAwal: modalAwal,
      setoranBulanan: setoranDipakai,
      durasiTahun: jangkaWaktu,
      targetKekayaan: targetDana,
      portofolio: portofolio,
      jumlahSimulasi: jumlahSimulasi,
      reinvestasiDividen: reinvestasi,
    );

    // 5. Saran perubahan setoran bila peluang < 70%
    final peluangPersen = (mc['peluang_tercapai_persen'] as num).toDouble();
    late final Map<String, dynamic> saranSetoran;
    if (peluangPersen < 70.0) {
      final hasilCari = _cariSetoranTarget(
        modalAwal: modalAwal,
        setoranAwal: setoranDipakai,
        durasiTahun: jangkaWaktu,
        targetKekayaan: targetDana,
        portofolio: portofolio,
        reinvestasiDividen: reinvestasi,
      );
      final setoranSaran = hasilCari['setoran_disarankan'] as int;
      final melebihi = setoranSaran > math.max(0.0, kemampuanMenabung);
      saranSetoran = {
        'perlu_penyesuaian': true,
        'ambang_peluang_persen': 70.0,
        'setoran_saat_ini': setoranDipakai.round(),
        'setoran_disarankan': setoranSaran,
        'tambahan_setoran': math.max(0, setoranSaran - setoranDipakai.round()),
        'peluang_setelah_penyesuaian_persen':
            hasilCari['peluang_setelah_penyesuaian_persen'],
        'melebihi_kemampuan_menabung': melebihi,
        'pesan':
            'Naikkan tabungan menjadi ${formatRupiah(setoranSaran)}/bln agar peluang mencapai ${hasilCari['peluang_setelah_penyesuaian_persen']}%.',
      };
    } else {
      saranSetoran = {
        'perlu_penyesuaian': false,
        'ambang_peluang_persen': 70.0,
        'setoran_saat_ini': setoranDipakai.round(),
        'setoran_disarankan': setoranDipakai.round(),
        'tambahan_setoran': 0,
        'peluang_setelah_penyesuaian_persen': peluangPersen,
        'melebihi_kemampuan_menabung': false,
        'pesan': 'Peluang sukses sudah >= 70%. Pertahankan konsistensi Anda.',
      };
    }

    // 6. Susun pembagian aset
    final alokasiKat =
        portofolio['alokasi_kategori'] as Map<String, dynamic>;
    final perJenis = <Map<String, dynamic>>[];
    alokasiKat.forEach((kategori, rawInfo) {
      final info = rawInfo as Map<String, dynamic>;
      final persen = (info['persen'] as num).toDouble();
      if (persen > 0) {
        perJenis.add({
          'kategori': kategori,
          'persen': persen,
          'setoran_bulanan_rp':
              (setoranDipakai * (info['bobot'] as num).toDouble()).round(),
          'batas_min_persen': info['batas_min_persen'],
          'batas_max_persen': info['batas_max_persen'],
        });
      }
    });

    final detailAset = ((portofolio['alokasi_aset'] as List)
        .cast<Map<String, dynamic>>()
        .map(
          (aset) => {
            'kode': aset['kode'],
            'nama': aset['nama'],
            'kategori': aset['kategori'],
            'persen': aset['persen'],
            'setoran_bulanan_rp':
                (setoranDipakai * (aset['bobot'] as num).toDouble()).round(),
            'expected_return_tahunan_persen':
                aset['expected_return_tahunan_persen'],
            'yield_dividen_persen': aset['yield_dividen_persen'],
            'volatilitas_tahunan_persen': aset['volatilitas_tahunan_persen'],
          },
        )
        .toList());

    // 7. Proyeksi per tahun & dividen per bulan
    final tahunSim = (simAktif['ringkasan_tahunan'] as List)
        .cast<Map<String, dynamic>>();
    final tahunTanpa = (simTanpa['ringkasan_tahunan'] as List)
        .cast<Map<String, dynamic>>();
    final tahunMc = (mc['jalur_persentil_tahunan'] as List)
        .cast<Map<String, dynamic>>();

    final proyeksiPerTahun = <Map<String, dynamic>>[];
    for (var i = 0; i < tahunSim.length; i++) {
      final th = tahunSim[i]['tahun'] as int;
      final faktorTh = math.pow(1.0 + lajuInflasi, th);
      final kekayaanTh = tahunSim[i]['total_kekayaan'] as int;
      proyeksiPerTahun.add({
        'tahun': th,
        'umur': umur + th,
        'total_setoran': tahunSim[i]['total_setoran'],
        'kekayaan_proyeksi': kekayaanTh,
        'daya_beli_hari_ini': (kekayaanTh / faktorTh).round(),
        'kekayaan_tanpa_compounding': tahunTanpa[i]['total_kekayaan'],
        'pesimis_p10': tahunMc[i]['p10'],
        'normal_p50': tahunMc[i]['p50'],
        'optimis_p90': tahunMc[i]['p90'],
      });
    }

    final dividenPerTahun = <Map<String, dynamic>>[];
    for (var t = 1; t < tahunSim.length; t++) {
      final th = tahunSim[t]['tahun'] as int;
      final faktorTh = math.pow(1.0 + lajuInflasi, th);
      final akumSekarang = tahunSim[t]['akumulasi_dividen'] as int;
      final akumSebelum = tahunSim[t - 1]['akumulasi_dividen'] as int;
      final divThIni = akumSekarang - akumSebelum;
      final divBln = (divThIni / 12.0).round();
      dividenPerTahun.add({
        'tahun': th,
        'umur': umur + th,
        'dividen_per_bulan': divBln,
        'dividen_per_bulan_daya_beli_hari_ini': (divBln / faktorTh).round(),
        'dividen_per_tahun': divThIni,
        'akumulasi_dividen': akumSekarang,
      });
    }

    final divBlnAkhir = dividenPerTahun.last['dividen_per_bulan'] as int;
    final divRiilAkhir =
        dividenPerTahun.last['dividen_per_bulan_daya_beli_hari_ini'] as int;

    return {
      'input': {
        'umur': umur,
        'umur_target': umurTarget,
        'jangka_waktu_tahun': jangkaWaktu,
        'penghasilan_per_bulan': penghasilan.round(),
        'pengeluaran_per_bulan': pengeluaran.round(),
        'kemampuan_menabung': kemampuanMenabung.round(),
        'setoran_bulanan': setoranDipakai.round(),
        'jenis_target': jenisTarget,
        'nilai_target': nilaiTarget.round(),
        'target_dana_dihitung': targetDana.round(),
        'penjelasan_target': penjelasanTarget,
        'modal_awal': modalAwal.round(),
        'profil_risiko': profilKey,
        'reinvestasi_dividen': reinvestasi,
        'inflasi_tahunan_persen': inflasiPersen,
        'jumlah_simulasi': jumlahSimulasi,
      },
      'peringatan_setoran': {
        'ada_peringatan': adaPeringatan,
        'kemampuan_menabung': kemampuanMenabung.round(),
        'setoran_bulanan': setoranDipakai.round(),
        'selisih_lebih': selisihLebih,
        'pesan': pesanPeringatan,
      },
      'panduan_keuangan_nyata': _buatPanduanNyata(
        penghasilan: penghasilan,
        pengeluaran: pengeluaran,
        kemampuanMenabung: kemampuanMenabung,
        setoranDipakai: setoranDipakai,
        modalAwal: modalAwal,
      ),
      'profil': {
        'kode': portofolio['profil'],
        'nama': portofolio['nama_profil'],
        'deskripsi': portofolio['deskripsi'],
        'metrik': portofolio['metrik_portofolio'],
      },
      'pembagian_aset': {'per_jenis': perJenis, 'detail_aset': detailAset},
      'peluang_sukses': {
        'persen': peluangPersen,
        'jumlah_skenario_berhasil': mc['jumlah_skenario_berhasil'],
        'jumlah_simulasi': jumlahSimulasi,
        'kategori_peluang': peluangPersen >= 70
            ? 'Tinggi'
            : (peluangPersen >= 50 ? 'Cukup Baik' : 'Perlu Penyesuaian'),
        'skenario_pesimis_p10': mc['skenario_pesimis_p10'],
        'skenario_normal_p50': mc['skenario_normal_p50'],
        'skenario_normal_p50_daya_beli_hari_ini':
            ((mc['skenario_normal_p50'] as int) / faktorInflasiAkhir).round(),
        'skenario_optimis_p90': mc['skenario_optimis_p90'],
        'saran_singkat': saranSetoran['pesan'],
      },
      'saran_perubahan_setoran': saranSetoran,
      'ringkasan_simulasi': {
        'total_setoran': simAktif['total_setoran'],
        'nilai_akhir': simAktif['nilai_akhir'],
        'nilai_akhir_daya_beli_hari_ini':
            ((simAktif['nilai_akhir'] as int) / faktorInflasiAkhir).round(),
        'inflasi_tahunan_persen': inflasiPersen,
        'total_keuntungan': simAktif['total_keuntungan'],
        'total_dividen': simAktif['total_dividen'],
        'tambahan_dari_compounding_rp': selisihComp,
        'persen_tambahan_compounding': double.parse(
          persenComp.toStringAsFixed(2),
        ),
      },
      'proyeksi_per_tahun': proyeksiPerTahun,
      'estimasi_dividen_per_bulan': {
        'dividen_bulanan_tahun_terakhir': divBlnAkhir,
        'dividen_bulanan_daya_beli_hari_ini': divRiilAkhir,
        'dividen_tahunan_tahun_terakhir':
            dividenPerTahun.last['dividen_per_tahun'],
        'persen_menutup_pengeluaran': pengeluaran > 0
            ? double.parse(((divBlnAkhir / pengeluaran) * 100).toStringAsFixed(1))
            : null,
        'persen_menutup_pengeluaran_riil': pengeluaran > 0
            ? double.parse(((divRiilAkhir / pengeluaran) * 100).toStringAsFixed(1))
            : null,
        'per_tahun': dividenPerTahun,
      },
    };
  }

  Map<String, dynamic> _simulasiBulanan({
    required double modalAwal,
    required double setoranBulanan,
    required int durasiTahun,
    required Map<String, dynamic> portofolio,
    required List<double> rHargaTh,
    required List<double> divTh,
    required double targetKekayaan,
    required bool reinvestasiDividen,
  }) {
    final nBulan = durasiTahun * 12;
    final bobot = (portofolio['bobot_vektor'] as List)
        .map((e) => (e as num).toDouble())
        .toList();
    final nAset = bobot.length;

    final rHargaBln = List<double>.generate(
      nAset,
      (i) => math.pow(math.max(1.0 + rHargaTh[i], 1e-6), 1.0 / 12.0) - 1.0,
    );
    final divBln = List<double>.generate(nAset, (i) => divTh[i] / 12.0);

    var saldo = List<double>.generate(nAset, (i) => modalAwal * bobot[i]);
    var kasDividen = 0.0;
    var totalSetoran = modalAwal;
    var totalDividen = 0.0;

    final ringkasanTahunan = <Map<String, dynamic>>[
      {
        'tahun': 0,
        'total_setoran': totalSetoran.round(),
        'total_kekayaan': modalAwal.round(),
        'akumulasi_dividen': 0,
      },
    ];

    for (var bulan = 1; bulan <= nBulan; bulan++) {
      var jumlahDivBln = 0.0;
      for (var i = 0; i < nAset; i++) {
        saldo[i] = (saldo[i] + setoranBulanan * bobot[i]) * (1.0 + rHargaBln[i]);
        final d = saldo[i] * divBln[i];
        jumlahDivBln += d;
        if (reinvestasiDividen) {
          saldo[i] += d;
        }
      }
      if (!reinvestasiDividen) {
        kasDividen += jumlahDivBln;
      }
      totalSetoran += setoranBulanan;
      totalDividen += jumlahDivBln;

      // Rebalancing tahunan kembali ke bobot Markowitz
      if (bulan % 12 == 0) {
        final sumAset = saldo.fold<double>(0, (a, b) => a + b);
        for (var i = 0; i < nAset; i++) {
          saldo[i] = sumAset * bobot[i];
        }
        ringkasanTahunan.add({
          'tahun': bulan ~/ 12,
          'total_setoran': totalSetoran.round(),
          'total_kekayaan': (sumAset + kasDividen).round(),
          'akumulasi_dividen': totalDividen.round(),
        });
      }
    }

    final akhir = saldo.fold<double>(0, (a, b) => a + b) + kasDividen;
    return {
      'total_setoran': totalSetoran.round(),
      'total_dividen': totalDividen.round(),
      'total_keuntungan': (akhir - totalSetoran).round(),
      'nilai_akhir': akhir.round(),
      'ringkasan_tahunan': ringkasanTahunan,
    };
  }

  Map<String, dynamic> _simulasiMonteCarlo({
    required double modalAwal,
    required double setoranBulanan,
    required int durasiTahun,
    required double targetKekayaan,
    required Map<String, dynamic> portofolio,
    required int jumlahSimulasi,
    required bool reinvestasiDividen,
  }) {
    final nBulan = durasiTahun * 12;
    final metrik = portofolio['metrik_portofolio'] as Map<String, dynamic>;
    final muHargaTh = (metrik['return_harga_tahunan'] as num).toDouble();
    final divTh = (metrik['yield_dividen_tahunan'] as num).toDouble();
    final sigmaBln = (metrik['volatilitas_bulanan'] as num).toDouble();

    final muHargaBln =
        math.pow(math.max(1.0 + muHargaTh, 1e-6), 1.0 / 12.0) - 1.0;
    final driftLog = math.log(1.0 + muHargaBln) - 0.5 * sigmaBln * sigmaBln;
    final divBln = divTh / 12.0;

    final rng = math.Random(42);
    final saldo = List<double>.filled(jumlahSimulasi, modalAwal);
    final kasDiv = List<double>.filled(jumlahSimulasi, 0.0);
    var totalSetoran = modalAwal;

    final jalurTahunan = <Map<String, dynamic>>[
      {
        'tahun': 0,
        'total_setoran': totalSetoran.round(),
        'p10': modalAwal.round(),
        'p50': modalAwal.round(),
        'p90': modalAwal.round(),
      },
    ];

    for (var bln = 0; bln < nBulan; bln++) {
      totalSetoran += setoranBulanan;
      for (var s = 0; s < jumlahSimulasi; s += 2) {
        // Box-Muller transform untuk sepasang bilangan acak normal baku
        final u1 = math.max(rng.nextDouble(), 1e-12);
        final u2 = rng.nextDouble();
        final mag = math.sqrt(-2.0 * math.log(u1));
        final z0 = mag * math.cos(2.0 * math.pi * u2);
        final z1 = mag * math.sin(2.0 * math.pi * u2);

        final r0 = math.exp(driftLog + sigmaBln * z0) - 1.0;
        saldo[s] = (saldo[s] + setoranBulanan) * (1.0 + r0);
        final d0 = saldo[s] * divBln;
        if (reinvestasiDividen) {
          saldo[s] += d0;
        } else {
          kasDiv[s] += d0;
        }

        if (s + 1 < jumlahSimulasi) {
          final r1 = math.exp(driftLog + sigmaBln * z1) - 1.0;
          saldo[s + 1] = (saldo[s + 1] + setoranBulanan) * (1.0 + r1);
          final d1 = saldo[s + 1] * divBln;
          if (reinvestasiDividen) {
            saldo[s + 1] += d1;
          } else {
            kasDiv[s + 1] += d1;
          }
        }
      }

      if ((bln + 1) % 12 == 0) {
        final tot = List<double>.generate(
          jumlahSimulasi,
          (i) => saldo[i] + kasDiv[i],
        )..sort();
        jalurTahunan.add({
          'tahun': (bln + 1) ~/ 12,
          'total_setoran': totalSetoran.round(),
          'p10': _persentil(tot, 0.10).round(),
          'p50': _persentil(tot, 0.50).round(),
          'p90': _persentil(tot, 0.90).round(),
        });
      }
    }

    final akhir = List<double>.generate(
      jumlahSimulasi,
      (i) => saldo[i] + kasDiv[i],
    )..sort();
    final berhasil = akhir.where((v) => v >= targetKekayaan).length;
    final persen = (berhasil / jumlahSimulasi) * 100.0;

    return {
      'peluang_tercapai_persen': double.parse(persen.toStringAsFixed(2)),
      'jumlah_skenario_berhasil': berhasil,
      'skenario_pesimis_p10': _persentil(akhir, 0.10).round(),
      'skenario_normal_p50': _persentil(akhir, 0.50).round(),
      'skenario_optimis_p90': _persentil(akhir, 0.90).round(),
      'jalur_persentil_tahunan': jalurTahunan,
    };
  }

  double _persentil(List<double> terurut, double q) {
    final pos = q * (terurut.length - 1);
    final idx = pos.floor();
    final frac = pos - idx;
    if (idx + 1 < terurut.length) {
      return terurut[idx] * (1.0 - frac) + terurut[idx + 1] * frac;
    }
    return terurut[idx];
  }

  Map<String, dynamic> _cariSetoranTarget({
    required double modalAwal,
    required double setoranAwal,
    required int durasiTahun,
    required double targetKekayaan,
    required Map<String, dynamic> portofolio,
    required bool reinvestasiDividen,
  }) {
    double cek(double setoran, int nSim) =>
        (_simulasiMonteCarlo(
                  modalAwal: modalAwal,
                  setoranBulanan: setoran,
                  durasiTahun: durasiTahun,
                  targetKekayaan: targetKekayaan,
                  portofolio: portofolio,
                  jumlahSimulasi: nSim,
                  reinvestasiDividen: reinvestasiDividen,
                )['peluang_tercapai_persen']
                as num)
            .toDouble();

    var low = setoranAwal;
    var high = math.max(setoranAwal * 2.0, 1000000.0);
    for (var i = 0; i < 12; i++) {
      if (cek(high, 1200) >= 70.0) break;
      low = high;
      high *= 2.0;
    }
    for (var i = 0; i < 10; i++) {
      final mid = (low + high) / 2.0;
      if (cek(mid, 1200) >= 70.0) {
        high = mid;
      } else {
        low = mid;
      }
    }
    var saran = (high / 50000.0).ceil() * 50000;
    var pAkhir = cek(saran.toDouble(), 2500);
    for (var i = 0; i < 8 && pAkhir < 70.0; i++) {
      saran += 50000;
      pAkhir = cek(saran.toDouble(), 2500);
    }
    return {
      'setoran_disarankan': saran,
      'peluang_setelah_penyesuaian_persen': double.parse(
        pAkhir.toStringAsFixed(1),
      ),
    };
  }

  Map<String, dynamic> _buatPanduanNyata({
    required double penghasilan,
    required double pengeluaran,
    required double kemampuanMenabung,
    required double setoranDipakai,
    required double modalAwal,
  }) {
    final rasio = penghasilan > 0
        ? (math.max(0.0, setoranDipakai) / penghasilan * 100.0)
        : 0.0;
    final daruratMin = (pengeluaran * 3.0).round();
    final daruratIdeal = (pengeluaran * 6.0).round();
    final daruratAman = pengeluaran > 0 && modalAwal >= daruratMin;

    if (kemampuanMenabung <= 0) {
      return {
        'kode_tahap': 'defisit',
        'judul_tahap': 'Rapikan Arus Kas & Tambah Penghasilan Dulu',
        'prioritas_utama':
            'Pengeluaran masih >= penghasilan. Tahan aset berisiko sampai arus kas positif.',
        'cara_beli_praktis':
            'Fokus perbaiki selisih gaji & pengeluaran dulu sebelum membeli saham.',
        'rasio_menabung_persen': 0.0,
        'dana_darurat_min': daruratMin,
        'dana_darurat_ideal': daruratIdeal,
        'dana_darurat_terpenuhi': daruratAman,
        'langkah_praktis': [
          'Pangkas pengeluaran bocor halus 10%–15% agar mulai ada sisa uang bulanan.',
          'Fokus utama perbanyak penghasilan (upgrade skill, freelance, usaha sampingan).',
          'Kumpulkan Dana Darurat minimal 3× pengeluaran (${formatRupiah(daruratMin)}).',
        ],
      };
    }

    if (setoranDipakai < 1000000 || kemampuanMenabung < 1000000) {
      return {
        'kode_tahap': 'setoran_kecil',
        'judul_tahap':
            'Dana < Rp1 Juta: Perbanyak Income & Nabung Sedikit-Sedikit',
        'prioritas_utama':
            'Kunci tercepat saat dana < Rp1 juta/bln adalah memperbesar penghasilan sambil disiplin nabung kecil.',
        'cara_beli_praktis':
            'Beli bergilir: karena 1 lot saham BEI = 100 lembar (~Rp500 rb–Rp1 jt), cicil Emas kecil dulu sambil kumpulkan dana 1 lot saham.',
        'rasio_menabung_persen': double.parse(rasio.toStringAsFixed(1)),
        'dana_darurat_min': daruratMin,
        'dana_darurat_ideal': daruratIdeal,
        'dana_darurat_terpenuhi': daruratAman,
        'langkah_praktis': [
          'Tetap nabung sedikit-sedikit rutin di awal gajian (Rp100 rb–Rp500 rb) untuk membangun kebiasaan.',
          'Gunakan waktu & energi untuk menaikkan skill/penghasilan; tambahan income Rp1–2 juta jauh lebih cepat berdampak.',
          'Jangan pecah uang < Rp1 juta ke banyak aset tiap bulan; beli bergilir Emas lalu 1 lot saham dividen.',
          'Bangun Dana Darurat bertahap sampai ${formatRupiah(daruratMin)} (3× pengeluaran).',
        ],
      };
    }

    return {
      'kode_tahap': setoranDipakai < 3000000 ? 'bertumbuh' : 'akselerasi',
      'judul_tahap': setoranDipakai < 3000000
          ? 'Tahap Bertumbuh: Cicil Rutin & Jaga Dana Darurat'
          : 'Tahap Akselerasi: Optimalkan Dividen & Rebalancing',
      'prioritas_utama':
          'Kemampuan menabung sehat (${rasio.toStringAsFixed(0)}% gaji). Jaga konsistensi jangka panjang.',
      'cara_beli_praktis':
          'Bagi setoran tiap awal gajian dan seimbangkan ulang portofolio setahun sekali.',
      'rasio_menabung_persen': double.parse(rasio.toStringAsFixed(1)),
      'dana_darurat_min': daruratMin,
      'dana_darurat_ideal': daruratIdeal,
      'dana_darurat_terpenuhi': daruratAman,
      'langkah_praktis': [
        'Amankan Dana Darurat 3–6× pengeluaran (${formatRupiah(daruratMin)} – ${formatRupiah(daruratIdeal)}) di luar investasi.',
        'Saat penghasilan naik, tambahkan minimal 50% kenaikannya ke tabungan investasi.',
        'Putar ulang seluruh dividen saham Indonesia agar efek bunga berbunga maksimal.',
      ],
    };
  }
}
