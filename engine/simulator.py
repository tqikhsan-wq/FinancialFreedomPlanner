"""
Simulator Pertumbuhan Kekayaan & Monte Carlo - Financial Freedom Planner
Tujuan:
1. Menghitung pertumbuhan uang per bulan (modal awal + setoran bulanan)
   dengan opsi reinvestasi dividen (dividen saham dibelikan saham lagi / compounding).
2. Menjalankan simulasi Monte Carlo (5.000 skenario acak berbasis volatilitas asli)
   untuk menghitung peluang target kekayaan tercapai.
"""

import math
import numpy as np


def simulasi_bulanan(
    modal_awal: float,
    setoran_bulanan: float,
    durasi_tahun: int,
    hasil_portofolio: dict,
    data_aset: dict,
    target_kekayaan: float = None,
    reinvestasi_dividen: bool = True,
    rebalance_tahunan: bool = True,
) -> dict:
    """
    Mensimulasikan pertumbuhan portofolio bulan demi bulan per masing-masing aset.
    Jika reinvestasi_dividen=True, dividen yang diterima langsung dibelikan lagi
    ke aset penghasil dividen tersebut agar efek compounding bekerja.
    """
    n_bulan = int(durasi_tahun * 12)
    bobot = np.array(hasil_portofolio["bobot_vektor"], dtype=float)
    r_harga_th = np.array(data_aset["return_harga_tahunan"], dtype=float)
    div_th = np.array(data_aset["yield_dividen_tahunan"], dtype=float)

    # Konversi return tahunan ke bulanan
    r_harga_bln = np.power(np.maximum(1.0 + r_harga_th, 1e-6), 1.0 / 12.0) - 1.0
    div_bln = div_th / 12.0

    # Saldo awal dibagi sesuai bobot optimal Markowitz
    saldo_aset = float(modal_awal) * bobot
    kas_dividen = 0.0
    total_setoran = float(modal_awal)
    total_dividen = 0.0

    bulan_tercapai = None
    if target_kekayaan is not None and total_setoran >= target_kekayaan:
        bulan_tercapai = 0

    riwayat_bulanan = [
        {
            "bulan": 0,
            "tahun": 0.0,
            "total_setoran": round(total_setoran),
            "nilai_aset": round(float(saldo_aset.sum())),
            "kas_dividen": 0,
            "total_kekayaan": round(float(saldo_aset.sum())),
            "akumulasi_dividen": 0,
        }
    ]
    ringkasan_tahunan = [
        {
            "tahun": 0,
            "total_setoran": round(total_setoran),
            "total_kekayaan": round(float(saldo_aset.sum())),
            "akumulasi_dividen": 0,
        }
    ]

    for bulan in range(1, n_bulan + 1):
        # 1. Tambah setoran rutin bulan ini sesuai porsi masing-masing aset
        saldo_aset = saldo_aset + float(setoran_bulanan) * bobot
        total_setoran += float(setoran_bulanan)

        # 2. Terapkan pertumbuhan harga bulanan
        saldo_aset = saldo_aset * (1.0 + r_harga_bln)

        # 3. Hitung dividen bulanan dari saldo saham/obligasi
        dividen_bln_ini = saldo_aset * div_bln
        jumlah_div_bln_ini = float(dividen_bln_ini.sum())
        total_dividen += jumlah_div_bln_ini

        # 4. Compounding: dividen dibelikan aset lagi, atau dipisah ke kas
        if reinvestasi_dividen:
            saldo_aset = saldo_aset + dividen_bln_ini
        else:
            kas_dividen += jumlah_div_bln_ini

        # 5. Setiap akhir tahun, porsi aset diseimbangkan ulang (rebalancing) ke bobot
        # target Markowitz agar aset berisiko tinggi tidak mendominasi portofolio.
        if rebalance_tahunan and bulan % 12 == 0:
            saldo_aset = float(saldo_aset.sum()) * bobot

        total_kekayaan = float(saldo_aset.sum() + kas_dividen)

        if target_kekayaan is not None and bulan_tercapai is None and total_kekayaan >= target_kekayaan:
            bulan_tercapai = bulan

        riwayat_bulanan.append(
            {
                "bulan": bulan,
                "tahun": round(bulan / 12.0, 2),
                "total_setoran": round(total_setoran),
                "nilai_aset": round(float(saldo_aset.sum())),
                "kas_dividen": round(kas_dividen),
                "total_kekayaan": round(total_kekayaan),
                "akumulasi_dividen": round(total_dividen),
            }
        )

        if bulan % 12 == 0:
            ringkasan_tahunan.append(
                {
                    "tahun": bulan // 12,
                    "total_setoran": round(total_setoran),
                    "total_kekayaan": round(total_kekayaan),
                    "akumulasi_dividen": round(total_dividen),
                }
            )

    nilai_akhir = float(saldo_aset.sum() + kas_dividen)
    estimasi_dividen_tahunan_akhir = float((saldo_aset * div_th).sum())

    return {
        "reinvestasi_dividen": reinvestasi_dividen,
        "durasi_tahun": durasi_tahun,
        "durasi_bulan": n_bulan,
        "modal_awal": round(float(modal_awal)),
        "setoran_bulanan": round(float(setoran_bulanan)),
        "total_setoran": round(total_setoran),
        "total_dividen": round(total_dividen),
        "total_keuntungan": round(nilai_akhir - total_setoran),
        "nilai_akhir": round(nilai_akhir),
        "estimasi_dividen_tahunan_akhir": round(estimasi_dividen_tahunan_akhir),
        "target_tercapai": bool(target_kekayaan is not None and nilai_akhir >= target_kekayaan),
        "bulan_tercapai": bulan_tercapai,
        "tahun_tercapai": round(bulan_tercapai / 12.0, 2) if bulan_tercapai is not None else None,
        "ringkasan_tahunan": ringkasan_tahunan,
        "riwayat_bulanan": riwayat_bulanan,
    }


def bandingkan_compounding(
    modal_awal: float,
    setoran_bulanan: float,
    durasi_tahun: int,
    hasil_portofolio: dict,
    data_aset: dict,
    target_kekayaan: float = None,
    rebalance_tahunan: bool = True,
) -> dict:
    """
    Membandingkan hasil akhir jika dividen dibelikan saham lagi (compounding)
    versus jika dividen hanya disimpan tanpa diinvestasikan ulang.
    """
    dengan_compounding = simulasi_bulanan(
        modal_awal=modal_awal,
        setoran_bulanan=setoran_bulanan,
        durasi_tahun=durasi_tahun,
        hasil_portofolio=hasil_portofolio,
        data_aset=data_aset,
        target_kekayaan=target_kekayaan,
        reinvestasi_dividen=True,
        rebalance_tahunan=rebalance_tahunan,
    )
    tanpa_compounding = simulasi_bulanan(
        modal_awal=modal_awal,
        setoran_bulanan=setoran_bulanan,
        durasi_tahun=durasi_tahun,
        hasil_portofolio=hasil_portofolio,
        data_aset=data_aset,
        target_kekayaan=target_kekayaan,
        reinvestasi_dividen=False,
        rebalance_tahunan=rebalance_tahunan,
    )

    selisih = dengan_compounding["nilai_akhir"] - tanpa_compounding["nilai_akhir"]
    persen_tambahan = (
        (selisih / tanpa_compounding["nilai_akhir"]) * 100.0
        if tanpa_compounding["nilai_akhir"] > 0
        else 0.0
    )

    return {
        "dengan_compounding": dengan_compounding,
        "tanpa_compounding": tanpa_compounding,
        "selisih_compounding_rp": round(selisih),
        "persen_tambahan_compounding": round(persen_tambahan, 2),
    }


def simulasi_monte_carlo(
    modal_awal: float,
    setoran_bulanan: float,
    durasi_tahun: int,
    target_kekayaan: float,
    hasil_portofolio: dict,
    jumlah_simulasi: int = 5000,
    reinvestasi_dividen: bool = True,
    seed: int = 42,
) -> dict:
    """
    Menjalankan simulasi Monte Carlo sebanyak 'jumlah_simulasi' kali (default 5.000)
    menggunakan rata-rata return dan volatilitas portofolio asli dari Markowitz.
    """
    n_bulan = int(durasi_tahun * 12)
    metrik = hasil_portofolio["metrik_portofolio"]

    mu_harga_th = float(metrik["return_harga_tahunan"])
    div_th = float(metrik["yield_dividen_tahunan"])
    sigma_bln = float(metrik["volatilitas_bulanan"])

    # Return harga bulanan ekspektasi & koreksi drift log-normal agar nilai tidak bias naik
    mu_harga_bln = (max(1.0 + mu_harga_th, 1e-6) ** (1.0 / 12.0)) - 1.0
    drift_log = np.log1p(mu_harga_bln) - 0.5 * (sigma_bln ** 2)
    div_bln = div_th / 12.0

    rng = np.random.default_rng(seed)
    z = rng.standard_normal((jumlah_simulasi, n_bulan))
    # Distribusi log-normal menjamin (1 + return) > 0 sehingga saldo tidak pernah minus
    return_harga_acak = np.expm1(drift_log + sigma_bln * z)

    saldo = np.full(jumlah_simulasi, float(modal_awal), dtype=float)
    kas_dividen = np.zeros(jumlah_simulasi, dtype=float)
    total_setoran = float(modal_awal)

    jalur_tahunan = [
        {
            "tahun": 0,
            "total_setoran": round(total_setoran),
            "p10": round(float(modal_awal)),
            "p50": round(float(modal_awal)),
            "p90": round(float(modal_awal)),
        }
    ]

    for idx_bln in range(n_bulan):
        # Tambah setoran bulanan lalu kalikan dengan return harga acak bulan tersebut
        saldo = (saldo + float(setoran_bulanan)) * (1.0 + return_harga_acak[:, idx_bln])
        total_setoran += float(setoran_bulanan)

        div_bln_ini = saldo * div_bln
        if reinvestasi_dividen:
            saldo = saldo + div_bln_ini
        else:
            kas_dividen = kas_dividen + div_bln_ini

        if (idx_bln + 1) % 12 == 0:
            total_kekayaan_saat_ini = saldo + kas_dividen
            jalur_tahunan.append(
                {
                    "tahun": (idx_bln + 1) // 12,
                    "total_setoran": round(total_setoran),
                    "p10": round(float(np.percentile(total_kekayaan_saat_ini, 10))),
                    "p50": round(float(np.percentile(total_kekayaan_saat_ini, 50))),
                    "p90": round(float(np.percentile(total_kekayaan_saat_ini, 90))),
                }
            )

    nilai_akhir = saldo + kas_dividen
    peluang_tercapai = float(np.mean(nilai_akhir >= float(target_kekayaan)) * 100.0)

    return {
        "jumlah_simulasi": int(jumlah_simulasi),
        "target_kekayaan": round(float(target_kekayaan)),
        "reinvestasi_dividen": reinvestasi_dividen,
        "peluang_tercapai_persen": round(peluang_tercapai, 2),
        "jumlah_skenario_berhasil": int(np.sum(nilai_akhir >= float(target_kekayaan))),
        "skenario_pesimis_p10": round(float(np.percentile(nilai_akhir, 10))),
        "skenario_bawah_p25": round(float(np.percentile(nilai_akhir, 25))),
        "skenario_normal_p50": round(float(np.percentile(nilai_akhir, 50))),
        "skenario_atas_p75": round(float(np.percentile(nilai_akhir, 75))),
        "skenario_optimis_p90": round(float(np.percentile(nilai_akhir, 90))),
        "rata_rata_akhir": round(float(np.mean(nilai_akhir))),
        "jalur_persentil_tahunan": jalur_tahunan,
    }


def cari_setoran_target_peluang(
    modal_awal: float,
    setoran_awal: float,
    durasi_tahun: int,
    target_kekayaan: float,
    hasil_portofolio: dict,
    target_peluang: float = 70.0,
    jumlah_simulasi: int = 5000,
    reinvestasi_dividen: bool = True,
    seed: int = 42,
    peluang_saat_ini: float = None,
) -> dict:
    """
    Mencari setoran bulanan minimum (kelipatan Rp50.000) agar peluang sukses Monte Carlo
    mencapai minimal target_peluang (default 70%) menggunakan metode binary search.
    """
    if peluang_saat_ini is None:
        mc_awal = simulasi_monte_carlo(
            modal_awal=modal_awal,
            setoran_bulanan=setoran_awal,
            durasi_tahun=durasi_tahun,
            target_kekayaan=target_kekayaan,
            hasil_portofolio=hasil_portofolio,
            jumlah_simulasi=jumlah_simulasi,
            reinvestasi_dividen=reinvestasi_dividen,
            seed=seed,
        )
        peluang_saat_ini = mc_awal["peluang_tercapai_persen"]

    # Jika peluang sudah >= 70%, tidak perlu mengubah setoran
    if peluang_saat_ini >= target_peluang:
        return {
            "perlu_penyesuaian": False,
            "target_peluang_persen": float(target_peluang),
            "setoran_saat_ini": round(float(setoran_awal)),
            "setoran_disarankan": round(float(setoran_awal)),
            "tambahan_setoran": 0,
            "peluang_setelah_penyesuaian_persen": round(float(peluang_saat_ini), 2),
        }

    # Pakai 2.000 simulasi saat pencarian agar cepat, lalu verifikasi akhir dengan jumlah_simulasi penuh
    sim_cari = min(int(jumlah_simulasi), 2000)

    def cek_peluang(nilai_setoran: float, n_sim: int) -> float:
        return simulasi_monte_carlo(
            modal_awal=modal_awal,
            setoran_bulanan=nilai_setoran,
            durasi_tahun=durasi_tahun,
            target_kekayaan=target_kekayaan,
            hasil_portofolio=hasil_portofolio,
            jumlah_simulasi=n_sim,
            reinvestasi_dividen=reinvestasi_dividen,
            seed=seed,
        )["peluang_tercapai_persen"]

    low = float(setoran_awal)
    high = max(float(setoran_awal) * 2.0, 1_000_000.0)
    for _ in range(15):
        if cek_peluang(high, sim_cari) >= target_peluang:
            break
        low = high
        high *= 2.0

    # Binary search 12 iterasi untuk mempersempit rentang setoran optimal
    for _ in range(12):
        mid = (low + high) / 2.0
        if cek_peluang(mid, sim_cari) >= target_peluang:
            high = mid
        else:
            low = mid

    # Bulatkan ke atas ke kelipatan Rp50.000 agar angka saran praktis diikuti pengguna
    setoran_saran = math.ceil(high / 50_000.0) * 50_000
    peluang_verif = cek_peluang(setoran_saran, jumlah_simulasi)

    # Pastikan benar-benar >= target_peluang pada simulasi penuh (maks 10 langkah +Rp50.000)
    for _ in range(10):
        if peluang_verif >= target_peluang:
            break
        setoran_saran += 50_000
        peluang_verif = cek_peluang(setoran_saran, jumlah_simulasi)

    return {
        "perlu_penyesuaian": True,
        "target_peluang_persen": float(target_peluang),
        "setoran_saat_ini": round(float(setoran_awal)),
        "setoran_disarankan": int(setoran_saran),
        "tambahan_setoran": int(max(0, setoran_saran - round(float(setoran_awal)))),
        "peluang_setelah_penyesuaian_persen": round(float(peluang_verif), 2),
    }
