"""
Pengujian Mesin Portofolio & Simulasi - Financial Freedom Planner
Menguji pembagian aset 3 profil risiko (Markowitz), simulasi bulanan + compounding dividen,
dan Monte Carlo 5.000 kali untuk contoh kasus:
  - Modal awal      : Rp0
  - Setoran bulanan : Rp2.000.000
  - Durasi          : 15 tahun (180 bulan)
  - Target kekayaan : Rp1.000.000.000 (Rp1 miliar)
"""

import json
import os
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

# Pastikan folder root proyek masuk ke sys.path agar skrip bisa dijalankan dari folder mana saja
FOLDER_ENGINE = os.path.dirname(os.path.abspath(__file__))
ROOT_PROYEK = os.path.dirname(FOLDER_ENGINE)
if ROOT_PROYEK not in sys.path:
    sys.path.insert(0, ROOT_PROYEK)

from engine.markowitz import PROFIL_RISIKO, muat_data_aset, optimasi_semua_profil
from engine.simulator import bandingkan_compounding, simulasi_monte_carlo


def format_rp(nilai: float) -> str:
    """Format angka ke tampilan Rupiah Indonesia sederhana."""
    return f"Rp{nilai:,.0f}".replace(",", ".")


def verifikasi_kendala(hasil_profil: dict):
    """Memastikan seluruh bobot berjumlah 100% dan patuh pada batas persentase tiap kategori."""
    total_persen = sum(a["persen"] for a in hasil_profil["alokasi_aset"])
    assert abs(total_persen - 100.0) <= 0.1, f"Total persen tidak 100%: {total_persen}"

    for kat, info in hasil_profil["alokasi_kategori"].items():
        p = info["persen"]
        mn = info["batas_min_persen"]
        mx = info["batas_max_persen"]
        assert mn - 0.05 <= p <= mx + 0.05, (
            f"Kategori {kat} di profil {hasil_profil['profil']} keluar batas: {p}% (batas {mn}-{mx}%)"
        )


def buat_grafik_alokasi(hasil_semua: dict, path_output: str):
    """Membuat grafik pembagian aset per kategori & perbandingan return/risiko 3 profil."""
    plt.rcParams.update({"font.size": 9.5, "axes.edgecolor": "#CCCCCC"})
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(13.5, 5.4), dpi=150)

    daftar_profil = ["aman", "sedang", "berani"]
    label_profil = [hasil_semua[p]["nama_profil"] for p in daftar_profil]
    daftar_kategori = ["Obligasi", "Emas", "Saham ID", "Saham Global", "Kripto"]
    warna_kat = {
        "Obligasi": "#4E79A7",
        "Emas": "#F28E2B",
        "Saham ID": "#59A14F",
        "Saham Global": "#76B7B2",
        "Kripto": "#E15759",
    }

    x = np.arange(len(daftar_profil))
    bawah = np.zeros(len(daftar_profil))

    for kat in daftar_kategori:
        nilai = np.array([hasil_semua[p]["alokasi_kategori"][kat]["persen"] for p in daftar_profil])
        bars = ax1.bar(x, nilai, bottom=bawah, width=0.52, label=kat, color=warna_kat[kat], alpha=0.92)
        for i, v in enumerate(nilai):
            if v >= 5.0:
                ax1.text(x[i], bawah[i] + v / 2.0, f"{v:.1f}%", ha="center", va="center",
                         color="white", fontweight="bold", fontsize=8.5)
        bawah += nilai

    ax1.set_xticks(x)
    ax1.set_xticklabels(label_profil)
    ax1.set_ylim(0, 108)
    ax1.set_ylabel("Porsi Alokasi (%)")
    ax1.set_title("Pembagian Jenis Aset Tiap Profil Risiko (Markowitz)", fontweight="bold", pad=10)
    ax1.legend(loc="upper center", bbox_to_anchor=(0.5, -0.12), ncol=3, frameon=False)
    ax1.grid(True, axis="y", linestyle="--", alpha=0.25)

    # Panel kanan: Return Total, Porsi Dividen, dan Volatilitas (Risiko) Tahunan
    ret_total = [hasil_semua[p]["metrik_portofolio"]["expected_return_persen"] for p in daftar_profil]
    div_yield = [hasil_semua[p]["metrik_portofolio"]["yield_dividen_persen"] for p in daftar_profil]
    vol = [hasil_semua[p]["metrik_portofolio"]["volatilitas_persen"] for p in daftar_profil]

    lebar = 0.25
    b_ret = ax2.bar(x - lebar, ret_total, lebar, label="Estimasi Return Total/Th (%)", color="#2CA02C", alpha=0.9)
    b_div = ax2.bar(x, div_yield, lebar, label="Kontribusi Dividen/Th (%)", color="#1F77B4", alpha=0.9)
    b_vol = ax2.bar(x + lebar, vol, lebar, label="Risiko / Volatilitas/Th (%)", color="#D62728", alpha=0.85)

    for bars in (b_ret, b_div, b_vol):
        for bar in bars:
            h = bar.get_height()
            ax2.text(bar.get_x() + bar.get_width() / 2.0, h + 0.35, f"{h:.1f}%",
                     ha="center", va="bottom", fontsize=8.5, fontweight="bold")

    ax2.set_xticks(x)
    ax2.set_xticklabels(label_profil)
    ax2.set_ylim(0, max(ret_total + vol) * 1.25)
    ax2.set_ylabel("Persentase per Tahun (%)")
    ax2.set_title("Perbandingan Return, Dividen & Risiko per Tahun", fontweight="bold", pad=10)
    ax2.legend(loc="upper left", frameon=True, facecolor="white")
    ax2.grid(True, axis="y", linestyle="--", alpha=0.25)

    plt.tight_layout()
    fig.savefig(path_output, dpi=150, bbox_inches="tight")
    plt.close(fig)


def buat_grafik_simulasi(hasil_uji: dict, target_rp: float, path_output: str):
    """Membuat grafik proyeksi 15 tahun + pita Monte Carlo 5.000 simulasi untuk 3 profil."""
    plt.rcParams.update({"font.size": 9.5, "axes.edgecolor": "#CCCCCC"})
    fig, axes = plt.subplots(1, 3, figsize=(15.5, 5.2), dpi=150, sharey=True)

    daftar_profil = ["aman", "sedang", "berani"]
    target_miliar = target_rp / 1e9

    for ax, profil in zip(axes, daftar_profil):
        data_p = hasil_uji[profil]
        mc = data_p["monte_carlo"]
        comp = data_p["simulasi_compounding"]

        tahun = [row["tahun"] for row in mc["jalur_persentil_tahunan"]]
        p10 = [row["p10"] / 1e9 for row in mc["jalur_persentil_tahunan"]]
        p50 = [row["p50"] / 1e9 for row in mc["jalur_persentil_tahunan"]]
        p90 = [row["p90"] / 1e9 for row in mc["jalur_persentil_tahunan"]]

        setoran = [row["total_setoran"] / 1e9 for row in comp["dengan_compounding"]["ringkasan_tahunan"]]
        dengan_div = [row["total_kekayaan"] / 1e9 for row in comp["dengan_compounding"]["ringkasan_tahunan"]]
        tanpa_div = [row["total_kekayaan"] / 1e9 for row in comp["tanpa_compounding"]["ringkasan_tahunan"]]

        # Pita ketidakpastian Monte Carlo P10 (pesimis) s.d. P90 (optimis)
        ax.fill_between(tahun, p10, p90, color="#1F77B4", alpha=0.16, label="Rentang Monte Carlo (P10–P90)")
        ax.plot(tahun, p50, color="#1F77B4", linewidth=2.0, label="Median Monte Carlo (P50)")
        ax.plot(tahun, dengan_div, color="#2CA02C", linewidth=1.7, linestyle="--", label="Simulasi + Reinvestasi Dividen")
        ax.plot(tahun, tanpa_div, color="#FF7F0E", linewidth=1.4, linestyle=":", label="Simulasi Tanpa Putar Dividen")
        ax.plot(tahun, setoran, color="#555555", linewidth=1.2, label="Total Uang Disetor")
        ax.axhline(target_miliar, color="#D62728", linestyle="-.", linewidth=1.4, label="Target Rp1 Miliar")

        ax.set_title(data_p["portofolio"]["nama_profil"], fontweight="bold", pad=8)
        ax.set_xlabel("Tahun ke-")
        ax.set_xticks(range(0, 16, 3))
        ax.grid(True, linestyle="--", alpha=0.25)

        teks_info = (
            f"Peluang Tercapai: {mc['peluang_tercapai_persen']:.1f}%\n"
            f"Normal (P50)    : {format_rp(mc['skenario_normal_p50'])}\n"
            f"Pesimis (P10)   : {format_rp(mc['skenario_pesimis_p10'])}\n"
            f"Optimis (P90)   : {format_rp(mc['skenario_optimis_p90'])}"
        )
        ax.text(
            0.04, 0.96, teks_info,
            transform=ax.transAxes, ha="left", va="top",
            fontsize=8.2, family="monospace",
            bbox=dict(boxstyle="round,pad=0.35", facecolor="#FFFFFF", edgecolor="#BBBBBB", alpha=0.92),
        )

    axes[0].set_ylabel("Total Kekayaan (Miliar Rupiah)")
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=3, frameon=True, facecolor="white", bbox_to_anchor=(0.5, -0.06))
    fig.suptitle(
        "Simulasi Target Rp1 Miliar (15 Tahun, Setoran Rp2 Juta/Bulan, Monte Carlo 5.000x)",
        fontsize=12.5, fontweight="bold", y=1.01,
    )
    plt.tight_layout(rect=[0, 0.08, 1, 0.97])
    fig.savefig(path_output, dpi=150, bbox_inches="tight")
    plt.close(fig)


def main():
    # Parameter contoh uji sesuai permintaan
    modal_awal = 0
    setoran_bulanan = 2_000_000
    durasi_tahun = 15
    target_kekayaan = 1_000_000_000
    jumlah_simulasi = 5000

    print("1. Memuat data aset asli & menghitung optimasi Markowitz (3 profil)...")
    data_aset = muat_data_aset()
    semua_profil = optimasi_semua_profil(data_aset=data_aset)

    hasil_lengkap = {
        "parameter_uji": {
            "modal_awal": modal_awal,
            "setoran_bulanan": setoran_bulanan,
            "durasi_tahun": durasi_tahun,
            "target_kekayaan": target_kekayaan,
            "jumlah_simulasi_monte_carlo": jumlah_simulasi,
            "periode_kovariansi": data_aset["periode_kovariansi"],
        },
        "hasil_per_profil": {},
    }

    for profil_key in ("aman", "sedang", "berani"):
        port = semua_profil[profil_key]
        verifikasi_kendala(port)

        comp = bandingkan_compounding(
            modal_awal=modal_awal,
            setoran_bulanan=setoran_bulanan,
            durasi_tahun=durasi_tahun,
            hasil_portofolio=port,
            data_aset=data_aset,
            target_kekayaan=target_kekayaan,
        )
        mc = simulasi_monte_carlo(
            modal_awal=modal_awal,
            setoran_bulanan=setoran_bulanan,
            durasi_tahun=durasi_tahun,
            target_kekayaan=target_kekayaan,
            hasil_portofolio=port,
            jumlah_simulasi=jumlah_simulasi,
            reinvestasi_dividen=True,
            seed=42,
        )

        # Pastikan compounding dividen selalu menghasilkan nilai akhir >= tanpa compounding
        assert comp["dengan_compounding"]["nilai_akhir"] >= comp["tanpa_compounding"]["nilai_akhir"]

        # Simpan versi ringkas ke JSON (hilangkan list bulanan 181 elemen agar JSON mudah dibaca)
        comp_ringkas = {
            "dengan_compounding": {
                k: v for k, v in comp["dengan_compounding"].items() if k != "riwayat_bulanan"
            },
            "tanpa_compounding": {
                k: v for k, v in comp["tanpa_compounding"].items() if k != "riwayat_bulanan"
            },
            "selisih_compounding_rp": comp["selisih_compounding_rp"],
            "persen_tambahan_compounding": comp["persen_tambahan_compounding"],
        }

        hasil_lengkap["hasil_per_profil"][profil_key] = {
            "portofolio": port,
            "simulasi_compounding": comp_ringkas,
            "monte_carlo": mc,
        }

        m = port["metrik_portofolio"]
        d_comp = comp["dengan_compounding"]
        t_comp = comp["tanpa_compounding"]

        print(f"\n=== PROFIL: {port['nama_profil'].upper()} ===")
        print(f"  Return/th: {m['expected_return_persen']:.2f}% "
              f"(Harga {m['return_harga_persen']:.2f}% + Dividen {m['yield_dividen_persen']:.2f}%) | "
              f"Risiko/th: {m['volatilitas_persen']:.2f}% | Sharpe: {m['sharpe_ratio']:.2f}")
        print("  Pembagian per jenis aset:")
        for kat, info in port["alokasi_kategori"].items():
            print(f"    - {kat:13s}: {info['persen']:5.2f}% (batas {info['batas_min_persen']:.0f}%–{info['batas_max_persen']:.0f}%)")
        print("  Aset terpilih:")
        for a in port["alokasi_aset"]:
            print(f"    * {a['kode']:10s} ({a['nama']:20s}): {a['persen']:5.2f}%")
        print(f"  Simulasi 15 tahun (Total setor {format_rp(d_comp['total_setoran'])}):")
        print(f"    - Dengan putar ulang dividen : {format_rp(d_comp['nilai_akhir'])} "
              f"(Total dividen: {format_rp(d_comp['total_dividen'])})")
        print(f"    - Tanpa putar ulang dividen  : {format_rp(t_comp['nilai_akhir'])}")
        print(f"    - Tambahan dari compounding  : +{format_rp(comp['selisih_compounding_rp'])} "
              f"(+{comp['persen_tambahan_compounding']:.2f}%)")
        print(f"  Monte Carlo 5.000x menuju {format_rp(target_kekayaan)}:")
        print(f"    - Peluang target tercapai    : {mc['peluang_tercapai_persen']:.2f}% "
              f"({mc['jumlah_skenario_berhasil']}/5000 skenario)")
        print(f"    - Pesimis (P10)              : {format_rp(mc['skenario_pesimis_p10'])}")
        print(f"    - Normal  (P50)              : {format_rp(mc['skenario_normal_p50'])}")
        print(f"    - Optimis (P90)              : {format_rp(mc['skenario_optimis_p90'])}")

    path_json = os.path.join(FOLDER_ENGINE, "hasil_uji_1miliar.json")
    with open(path_json, "w", encoding="utf-8") as f:
        json.dump(hasil_lengkap, f, indent=2, ensure_ascii=False)

    buat_grafik_alokasi(semua_profil, os.path.join(FOLDER_ENGINE, "grafik_alokasi_profil.png"))
    buat_grafik_simulasi(
        hasil_lengkap["hasil_per_profil"],
        target_rp=target_kekayaan,
        path_output=os.path.join(FOLDER_ENGINE, "grafik_simulasi_1miliar.png"),
    )

    print("\nSelesai! File hasil pengujian & grafik tersimpan di folder engine/.")


if __name__ == "__main__":
    main()
