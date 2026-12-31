"""
Backend API (FastAPI) - Financial Freedom Planner
Menyediakan layanan REST API untuk menghubungkan mesin optimasi & ML dengan aplikasi mobile:
  - POST /rekomendasi : menerima umur, umur target bebas finansial, penghasilan & pengeluaran
                        per bulan, jenis target (jumlah uang / penghasilan pasif), nilai target,
                        modal awal, profil risiko, serta asumsi inflasi;
                        mengembalikan pembagian aset, peringatan kemampuan menabung,
                        panduan keuangan nyata (termasuk strategi uang < Rp1 juta & dana darurat),
                        peluang sukses Monte Carlo, nilai daya beli riil setelah inflasi,
                        proyeksi per tahun, estimasi dividen per bulan,
                        dan saran perubahan setoran bila peluang sukses < 70%.
  - GET  /evaluasi    : mengembalikan isi ml/metrics.json (hasil perbandingan model ML).
"""

import json
import os
import sys
from functools import lru_cache
from typing import Optional

import uvicorn
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, field_validator, model_validator

# Pastikan folder root proyek masuk sys.path agar aman dijalankan dari folder mana saja
FOLDER_API = os.path.dirname(os.path.abspath(__file__))
ROOT_PROYEK = os.path.dirname(FOLDER_API)
if ROOT_PROYEK not in sys.path:
    sys.path.insert(0, ROOT_PROYEK)

from engine.markowitz import muat_data_aset, optimasi_semua_profil
from engine.simulator import (
    bandingkan_compounding,
    cari_setoran_target_peluang,
    simulasi_monte_carlo,
)

PATH_METRICS = os.path.join(ROOT_PROYEK, "ml", "metrics.json")
AMBANG_PELUANG_SUKSES = 70.0  # Batas minimal peluang sukses agar tidak perlu saran tambah setoran
INFLASI_DEFAULT_PERSEN = 3.5  # Rata-rata wajar inflasi tahunan Indonesia (~3,5%/tahun)

app = FastAPI(
    title="Financial Freedom Planner API",
    description="API pembagian aset Markowitz, simulasi compounding dividen, Monte Carlo, inflasi, dan evaluasi ML.",
    version="2.1.0",
)

# Aktifkan CORS agar aplikasi mobile (Flutter/emulator/web) bebas mengakses API lokal
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def format_rp(nilai: float) -> str:
    """Format angka ke teks Rupiah sederhana untuk pesan penjelasan ke pengguna."""
    return f"Rp{nilai:,.0f}".replace(",", ".")


class PermintaanRekomendasi(BaseModel):
    """Skema input Financial Freedom Planner sesuai aturan tugas."""

    umur: int = Field(..., ge=15, le=80, description="Umur pengguna saat ini (tahun)")
    umur_target: int = Field(..., ge=16, le=95, description="Umur target mencapai bebas finansial")
    penghasilan_per_bulan: float = Field(..., gt=0, description="Penghasilan bersih per bulan (Rp)")
    pengeluaran_per_bulan: float = Field(..., ge=0, description="Pengeluaran rutin per bulan (Rp)")
    jenis_target: str = Field(
        ...,
        description="Jenis target: 'jumlah_uang' atau 'penghasilan_pasif'",
    )
    nilai_target: float = Field(
        0,
        ge=0,
        description=(
            "Target jumlah uang (Rp) jika jenis_target='jumlah_uang', atau target penghasilan pasif "
            "per bulan (Rp) jika jenis_target='penghasilan_pasif' (jika 0, otomatis memakai pengeluaran_per_bulan)"
        ),
    )
    modal_awal: float = Field(0, ge=0, description="Modal investasi awal saat ini (Rp)")
    profil_risiko: str = Field(..., description="Pilihan profil risiko: 'aman', 'sedang', atau 'berani'")
    setoran_bulanan: Optional[float] = Field(
        default=None,
        ge=0,
        description="Setoran bulanan rencana pengguna (Rp). Jika dikosongkan, otomatis pakai kemampuan menabung.",
    )
    reinvestasi_dividen: bool = Field(True, description="True jika dividen diputar ulang (compounding)")
    inflasi_tahunan_persen: float = Field(
        INFLASI_DEFAULT_PERSEN,
        ge=0.0,
        le=20.0,
        description="Asumsi inflasi tahunan (%) untuk menghitung daya beli uang hari ini",
    )
    jumlah_simulasi: int = Field(5000, ge=100, le=20000, description="Jumlah simulasi Monte Carlo")

    @field_validator("profil_risiko")
    @classmethod
    def validasi_profil(cls, nilai: str) -> str:
        profil_bersih = nilai.strip().lower()
        if profil_bersih not in ("aman", "sedang", "berani"):
            raise ValueError("profil_risiko harus bernilai 'aman', 'sedang', atau 'berani'.")
        return profil_bersih

    @field_validator("jenis_target")
    @classmethod
    def validasi_jenis_target(cls, nilai: str) -> str:
        jenis_bersih = nilai.strip().lower()
        if jenis_bersih not in ("jumlah_uang", "penghasilan_pasif"):
            raise ValueError("jenis_target harus bernilai 'jumlah_uang' atau 'penghasilan_pasif'.")
        return jenis_bersih

    @model_validator(mode="after")
    def validasi_aturan_bisnis(self):
        jangka_waktu = self.umur_target - self.umur
        if jangka_waktu < 1 or jangka_waktu > 50:
            raise ValueError("Selisih umur_target dan umur harus antara 1 sampai 50 tahun.")

        if self.jenis_target == "jumlah_uang" and self.nilai_target <= 0:
            raise ValueError("Untuk jenis_target 'jumlah_uang', nilai_target harus lebih dari 0.")

        if self.jenis_target == "penghasilan_pasif" and (self.nilai_target <= 0 and self.pengeluaran_per_bulan <= 0):
            raise ValueError(
                "Untuk jenis_target 'penghasilan_pasif', minimal nilai_target atau pengeluaran_per_bulan harus > 0."
            )

        kemampuan_menabung = max(0.0, self.penghasilan_per_bulan - self.pengeluaran_per_bulan)
        setoran_efektif = self.setoran_bulanan if self.setoran_bulanan is not None else kemampuan_menabung
        if self.modal_awal + setoran_efektif <= 0:
            raise ValueError(
                "Modal awal dan setoran bulanan tidak boleh sama-sama 0. Tambah modal awal atau naikkan sisa tabungan."
            )
        return self


@lru_cache(maxsize=1)
def ambil_cache_portofolio() -> dict:
    """
    Memuat dataset asli, model ML, dan hasil optimasi Markowitz 3 profil satu kali saja
    lalu menyimpannya di memori agar respons API sangat cepat.
    """
    data_aset = muat_data_aset()
    hasil_semua = optimasi_semua_profil(data_aset=data_aset)
    return {"data_aset": data_aset, "semua_profil": hasil_semua}


def buat_kategori_peluang(peluang_persen: float) -> str:
    """Memberikan label sederhana dari persentase peluang Monte Carlo."""
    if peluang_persen >= 70.0:
        return "Tinggi"
    if peluang_persen >= 50.0:
        return "Cukup Baik"
    return "Perlu Penyesuaian"


def buat_panduan_keuangan_nyata(
    penghasilan: float,
    pengeluaran: float,
    kemampuan_menabung: float,
    setoran_dipakai: float,
    modal_awal: float,
) -> dict:
    """
    Menyusun diagnosis & saran keuangan realistis yang bisa dicontoh di dunia nyata:
    - Bila sisa uang / setoran < Rp1 juta: utamakan menaikkan income + bangun kebiasaan nabung kecil
      dan beli aset secara bergilir (karena aturan 1 lot = 100 lembar saham di BEI).
    - Cek kecukupan Dana Darurat (3x - 6x pengeluaran bulanan).
    """
    rasio_nabung = (max(0.0, setoran_dipakai) / penghasilan * 100.0) if penghasilan > 0 else 0.0
    dana_darurat_min = round(pengeluaran * 3.0)
    dana_darurat_ideal = round(pengeluaran * 6.0)
    dana_darurat_terpenuhi = bool(pengeluaran > 0 and modal_awal >= dana_darurat_min)

    if kemampuan_menabung <= 0:
        kode_tahap = "defisit"
        judul_tahap = "Rapikan Arus Kas & Tambah Penghasilan Dulu"
        prioritas_utama = (
            "Pengeluaran masih menyamai atau melebihi penghasilan. Jangan paksakan beli aset berisiko sebelum arus kas positif."
        )
        cara_beli_praktis = (
            "Tahan pembelian aset fluktuatif. Fokus sisihkan uang tunai kecil dulu sambil memperbaiki selisih gaji dan pengeluaran."
        )
        langkah_praktis = [
            "Pangkas pengeluaran bocor halus 10%–15% agar mulai ada sisa uang bulanan.",
            "Fokus utama perbanyak penghasilan (upgrade skill, freelance, atau usaha sampingan) karena batas berhemat itu sempit, sedangkan potensi naik penghasilan jauh lebih besar.",
            f"Kumpulkan Dana Darurat minimal 3× pengeluaran ({format_rp(dana_darurat_min)}) sebelum mulai investasi saham.",
        ]
    elif setoran_dipakai < 1_000_000 or kemampuan_menabung < 1_000_000:
        kode_tahap = "setoran_kecil"
        judul_tahap = "Dana Nabung < Rp1 Juta: Perbanyak Income & Nabung Sedikit-Sedikit"
        prioritas_utama = (
            "Saat ruang menabung masih di bawah Rp1 juta/bulan, kunci tercepat bebas finansial adalah memperbesar penghasilan sambil menjaga kebiasaan nabung rutin meski kecil."
        )
        cara_beli_praktis = (
            "Beli secara bergilir tiap bulan: karena 1 lot saham di Bursa Efek Indonesia = 100 lembar (saham blue-chip butuh ~Rp500 rb–Rp1 juta per lot), bulan ini cukup cicil Emas kecil dulu sambil mengumpulkan dana sampai cukup 1 lot saham."
        )
        langkah_praktis = [
            "Tetap nabung sedikit-sedikit tapi rutin di awal gajian (misal Rp100 ribu–Rp500 ribu/bulan) untuk melatih disiplin tanpa mengganggu kebutuhan pokok.",
            "Investasi terbaik di tahap ini adalah leher ke atas: gunakan waktu & sebagian dana untuk menaikkan skill/karier/penghasilan sampingan. Tambahan income Rp1–2 juta jauh lebih kuat daripada mengejar untung saham tinggi dengan modal kecil.",
            "Jangan memaksa memecah uang di bawah Rp1 juta ke 6–8 aset sekaligus setiap bulan agar tidak habis di biaya transaksi; beli bergilir (Emas dulu, lalu saham pembagi dividen saat cukup 1 lot).",
            f"Bangun Dana Darurat bertahap hingga 3× pengeluaran ({format_rp(dana_darurat_min)}) di tempat aman & mudah cair supaya tidak terpaksa jual rugi aset saat darurat.",
        ]
    elif setoran_dipakai < 3_000_000 or rasio_nabung < 25.0:
        kode_tahap = "bertumbuh"
        judul_tahap = "Tahap Bertumbuh: Cicil Portofolio Rutin & Jaga Dana Darurat"
        prioritas_utama = (
            "Kemampuan menabung sudah sehat untuk mencicil kombinasi Emas, Saham Dividen Indonesia, dan instrumen global secara berkala."
        )
        cara_beli_praktis = (
            "Bagi langsung setoran tiap awal gajian. Bila porsi satu saham belum cukup 1 lot (100 lembar) bulan ini, gabungkan pembeliannya setiap 2 bulan sekali."
        )
        langkah_praktis = [
            f"Pastikan punya Dana Darurat terpisah 3–6× pengeluaran ({format_rp(dana_darurat_min)} – {format_rp(dana_darurat_ideal)}) di luar uang investasi.",
            "Setiap kali gaji atau penghasilan naik, tambahkan minimal 50% dari kenaikan tersebut ke setoran investasi (hindari gaya hidup naik secepat gaji).",
            "Aktifkan putar ulang dividen (compounding) agar bagi hasil saham ikut membeli lembar saham baru.",
        ]
    else:
        kode_tahap = "akselerasi"
        judul_tahap = "Tahap Akselerasi: Optimalkan Dividen & Rebalancing Tahunan"
        prioritas_utama = (
            f"Rasio tabungan kamu sangat kuat ({rasio_nabung:.0f}% dari penghasilan). Fokus pada konsistensi jangka panjang dan pengendalian risiko."
        )
        cara_beli_praktis = (
            "Eksekusi langsung sesuai rincian belanja bulanan dan lakukan penyeimbangan ulang (rebalancing) cukup 1 kali setiap akhir tahun."
        )
        langkah_praktis = [
            f"Jaga Dana Darurat ideal 6× pengeluaran ({format_rp(dana_darurat_ideal)}) di instrumen aman & cair agar portofolio utama tidak pernah terganggu.",
            "Manfaatkan aturan bebas pajak dividen di Indonesia dengan menginvestasikan kembali dividen saham dalam negeri minimal 3 tahun.",
            "Evaluasi & seimbangkan ulang bobot aset setahun sekali agar risiko tetap sesuai gaya investasi kamu.",
        ]

    return {
        "kode_tahap": kode_tahap,
        "judul_tahap": judul_tahap,
        "prioritas_utama": prioritas_utama,
        "cara_beli_praktis": cara_beli_praktis,
        "rasio_menabung_persen": round(rasio_nabung, 1),
        "dana_darurat_min": dana_darurat_min,
        "dana_darurat_ideal": dana_darurat_ideal,
        "dana_darurat_terpenuhi": dana_darurat_terpenuhi,
        "langkah_praktis": langkah_praktis,
    }


@app.get("/")
def beranda():
    """Endpoint pengecekan status server API."""
    return {
        "aplikasi": "Financial Freedom Planner API",
        "status": "aktif",
        "endpoint": {
            "rekomendasi": "POST /rekomendasi",
            "evaluasi": "GET /evaluasi",
            "dokumentasi": "GET /docs",
        },
    }


@app.get("/evaluasi")
def get_evaluasi():
    """Mengembalikan isi file ml/metrics.json (hasil pelatihan dan evaluasi model ML)."""
    if not os.path.exists(PATH_METRICS):
        raise HTTPException(
            status_code=404,
            detail="File ml/metrics.json belum ditemukan. Jalankan ml/train_model.py terlebih dahulu.",
        )
    with open(PATH_METRICS, "r", encoding="utf-8") as f:
        return json.load(f)


@app.post("/rekomendasi")
def post_rekomendasi(req: PermintaanRekomendasi):
    """
    Menghitung rencana Financial Freedom:
    - Jangka waktu = umur_target - umur
    - Kemampuan menabung = penghasilan_per_bulan - pengeluaran_per_bulan (+ peringatan jika melebihi)
    - Jika target berupa penghasilan pasif, kebutuhan dana = pengeluaran tahunan x 25 (aturan 4%)
    - Optimasi Markowitz + simulasi bulanan compounding + Monte Carlo 5.000x
    - Perhitungan nilai daya beli hari ini (setelah dipotong inflasi tahunan)
    - Panduan keuangan nyata (strategi uang < Rp1 juta, dana darurat, cara beli lot saham)
    - Saran perubahan setoran otomatis jika peluang sukses < 70%
    """
    cache = ambil_cache_portofolio()
    data_aset = cache["data_aset"]
    portofolio = cache["semua_profil"][req.profil_risiko]

    # 1. Hitung jangka waktu & kemampuan menabung
    jangka_waktu_tahun = int(req.umur_target - req.umur)
    kemampuan_menabung = float(req.penghasilan_per_bulan - req.pengeluaran_per_bulan)
    setoran_dipakai = (
        float(req.setoran_bulanan)
        if req.setoran_bulanan is not None
        else max(0.0, kemampuan_menabung)
    )
    laju_inflasi = float(req.inflasi_tahunan_persen) / 100.0
    faktor_inflasi_akhir = (1.0 + laju_inflasi) ** jangka_waktu_tahun

    # Cek peringatan bila setoran melebihi kemampuan menabung (penghasilan - pengeluaran)
    if kemampuan_menabung <= 0:
        ada_peringatan = True
        selisih_lebih = round(setoran_dipakai)
        pesan_peringatan = (
            "Perhatian: Pengeluaran bulanan Anda sudah sama atau lebih besar dari penghasilan, "
            "sehingga kemampuan menabung saat ini Rp0. Pertimbangkan mengurangi pengeluaran dulu."
        )
    elif setoran_dipakai > kemampuan_menabung:
        ada_peringatan = True
        selisih_lebih = round(setoran_dipakai - kemampuan_menabung)
        pesan_peringatan = (
            f"Perhatian: Setoran bulanan ({format_rp(setoran_dipakai)}) melebihi kemampuan menabung Anda "
            f"({format_rp(kemampuan_menabung)}) sebesar {format_rp(selisih_lebih)}/bln."
        )
    else:
        ada_peringatan = False
        selisih_lebih = 0
        pesan_peringatan = None

    peringatan_setoran = {
        "ada_peringatan": ada_peringatan,
        "kemampuan_menabung": round(kemampuan_menabung),
        "setoran_bulanan": round(setoran_dipakai),
        "selisih_lebih": selisih_lebih,
        "pesan": pesan_peringatan,
    }

    # 2. Hitung kebutuhan dana target (aturan 25x pengeluaran tahunan untuk penghasilan pasif)
    if req.jenis_target == "penghasilan_pasif":
        dasar_bulanan = req.nilai_target if req.nilai_target > 0 else req.pengeluaran_per_bulan
        pengeluaran_tahunan = dasar_bulanan * 12.0
        target_dana = pengeluaran_tahunan * 25.0
        penjelasan_target = (
            f"Target penghasilan pasif {format_rp(dasar_bulanan)}/bln "
            f"({format_rp(pengeluaran_tahunan)}/th) x 25 = kebutuhan dana {format_rp(target_dana)}."
        )
    else:
        target_dana = float(req.nilai_target)
        penjelasan_target = f"Target jumlah kekayaan langsung sebesar {format_rp(target_dana)}."

    # 3. Simulasi deterministik (dengan & tanpa putar ulang dividen)
    comp = bandingkan_compounding(
        modal_awal=req.modal_awal,
        setoran_bulanan=setoran_dipakai,
        durasi_tahun=jangka_waktu_tahun,
        hasil_portofolio=portofolio,
        data_aset=data_aset,
        target_kekayaan=target_dana,
    )
    sim_aktif = comp["dengan_compounding"] if req.reinvestasi_dividen else comp["tanpa_compounding"]
    sim_pembanding = comp["tanpa_compounding"]

    # 4. Simulasi Monte Carlo (5.000 skenario acak berbasis volatilitas asli)
    mc = simulasi_monte_carlo(
        modal_awal=req.modal_awal,
        setoran_bulanan=setoran_dipakai,
        durasi_tahun=jangka_waktu_tahun,
        target_kekayaan=target_dana,
        hasil_portofolio=portofolio,
        jumlah_simulasi=req.jumlah_simulasi,
        reinvestasi_dividen=req.reinvestasi_dividen,
        seed=42,
    )

    # 5. Saran perubahan setoran otomatis bila peluang sukses < 70%
    if mc["peluang_tercapai_persen"] < AMBANG_PELUANG_SUKSES:
        hasil_cari = cari_setoran_target_peluang(
            modal_awal=req.modal_awal,
            setoran_awal=setoran_dipakai,
            durasi_tahun=jangka_waktu_tahun,
            target_kekayaan=target_dana,
            hasil_portofolio=portofolio,
            target_peluang=AMBANG_PELUANG_SUKSES,
            jumlah_simulasi=req.jumlah_simulasi,
            reinvestasi_dividen=req.reinvestasi_dividen,
            seed=42,
            peluang_saat_ini=mc["peluang_tercapai_persen"],
        )
        melebihi_kemampuan = bool(hasil_cari["setoran_disarankan"] > max(0.0, kemampuan_menabung))
        pesan_saran = (
            f"Peluang sukses saat ini {mc['peluang_tercapai_persen']:.1f}% (di bawah 70%). "
            f"Naikkan setoran dari {format_rp(setoran_dipakai)} menjadi {format_rp(hasil_cari['setoran_disarankan'])}/bln "
            f"(+{format_rp(hasil_cari['tambahan_setoran'])}/bln) agar peluang mencapai {hasil_cari['peluang_setelah_penyesuaian_persen']:.1f}%."
        )
        if melebihi_kemampuan:
            pesan_saran += (
                f" Catatan: angka ini melebihi kemampuan menabung Anda ({format_rp(max(0.0, kemampuan_menabung))}/bln), "
                "sehingga alternatifnya Anda bisa fokus menaikkan penghasilan, menambah umur target, atau memilih profil risiko lebih tinggi."
            )
        saran_perubahan_setoran = {
            "perlu_penyesuaian": True,
            "ambang_peluang_persen": AMBANG_PELUANG_SUKSES,
            "setoran_saat_ini": hasil_cari["setoran_saat_ini"],
            "setoran_disarankan": hasil_cari["setoran_disarankan"],
            "tambahan_setoran": hasil_cari["tambahan_setoran"],
            "peluang_setelah_penyesuaian_persen": hasil_cari["peluang_setelah_penyesuaian_persen"],
            "melebihi_kemampuan_menabung": melebihi_kemampuan,
            "pesan": pesan_saran,
        }
    else:
        saran_perubahan_setoran = {
            "perlu_penyesuaian": False,
            "ambang_peluang_persen": AMBANG_PELUANG_SUKSES,
            "setoran_saat_ini": round(setoran_dipakai),
            "setoran_disarankan": round(setoran_dipakai),
            "tambahan_setoran": 0,
            "peluang_setelah_penyesuaian_persen": mc["peluang_tercapai_persen"],
            "melebihi_kemampuan_menabung": False,
            "pesan": (
                f"Peluang sukses sudah {mc['peluang_tercapai_persen']:.1f}% (>= 70%). "
                "Rencana setoran bulanan Anda sudah kuat untuk mencapai target."
            ),
        }

    # 6. Susun pembagian aset beserta nominal setoran bulanan (Rp)
    per_jenis = []
    for kategori, info in portofolio["alokasi_kategori"].items():
        if info["persen"] <= 0:
            continue
        per_jenis.append(
            {
                "kategori": kategori,
                "persen": info["persen"],
                "setoran_bulanan_rp": round(setoran_dipakai * info["bobot"]),
                "batas_min_persen": info["batas_min_persen"],
                "batas_max_persen": info["batas_max_persen"],
            }
        )

    detail_aset = []
    for aset in portofolio["alokasi_aset"]:
        detail_aset.append(
            {
                "kode": aset["kode"],
                "nama": aset["nama"],
                "kategori": aset["kategori"],
                "persen": aset["persen"],
                "setoran_bulanan_rp": round(setoran_dipakai * aset["bobot"]),
                "expected_return_tahunan_persen": aset["expected_return_tahunan_persen"],
                "yield_dividen_persen": aset["yield_dividen_persen"],
                "volatilitas_tahunan_persen": aset["volatilitas_tahunan_persen"],
            }
        )

    # 7. Susun proyeksi kekayaan per tahun (beserta umur & daya beli setelah inflasi)
    proyeksi_per_tahun = []
    tahun_sim = sim_aktif["ringkasan_tahunan"]
    tahun_tanpa = sim_pembanding["ringkasan_tahunan"]
    tahun_mc = mc["jalur_persentil_tahunan"]

    for i in range(len(tahun_sim)):
        th = int(tahun_sim[i]["tahun"])
        faktor_inf_th = (1.0 + laju_inflasi) ** th
        kekayaan_th = int(tahun_sim[i]["total_kekayaan"])
        proyeksi_per_tahun.append(
            {
                "tahun": th,
                "umur": int(req.umur + th),
                "total_setoran": int(tahun_sim[i]["total_setoran"]),
                "kekayaan_proyeksi": kekayaan_th,
                "daya_beli_hari_ini": round(kekayaan_th / faktor_inf_th),
                "kekayaan_tanpa_compounding": int(tahun_tanpa[i]["total_kekayaan"]),
                "pesimis_p10": int(tahun_mc[i]["p10"]),
                "normal_p50": int(tahun_mc[i]["p50"]),
                "optimis_p90": int(tahun_mc[i]["p90"]),
            }
        )

    # 8. Hitung estimasi dividen per bulan tiap tahunnya (tahun ke-1 s.d. ke-N)
    dividen_per_tahun_list = []
    for t in range(1, len(tahun_sim)):
        th = int(tahun_sim[t]["tahun"])
        faktor_inf_th = (1.0 + laju_inflasi) ** th
        akumulasi_sekarang = int(tahun_sim[t]["akumulasi_dividen"])
        akumulasi_sebelumnya = int(tahun_sim[t - 1]["akumulasi_dividen"])
        dividen_tahun_ini = akumulasi_sekarang - akumulasi_sebelumnya
        div_bln = round(dividen_tahun_ini / 12)
        dividen_per_tahun_list.append(
            {
                "tahun": th,
                "umur": int(req.umur + th),
                "dividen_per_bulan": div_bln,
                "dividen_per_bulan_daya_beli_hari_ini": round(div_bln / faktor_inf_th),
                "dividen_per_tahun": dividen_tahun_ini,
                "akumulasi_dividen": akumulasi_sekarang,
            }
        )

    div_bln_akhir = dividen_per_tahun_list[-1]["dividen_per_bulan"]
    div_bln_riil_akhir = dividen_per_tahun_list[-1]["dividen_per_bulan_daya_beli_hari_ini"]
    div_th_akhir = dividen_per_tahun_list[-1]["dividen_per_tahun"]
    persen_tutup_pengeluaran = (
        round((div_bln_akhir / req.pengeluaran_per_bulan) * 100.0, 2)
        if req.pengeluaran_per_bulan > 0
        else None
    )
    persen_tutup_pengeluaran_riil = (
        round((div_bln_riil_akhir / req.pengeluaran_per_bulan) * 100.0, 2)
        if req.pengeluaran_per_bulan > 0
        else None
    )

    # 9. Buat panduan keuangan praktis berdasarkan kondisi nyata uang pengguna
    panduan_nyata = buat_panduan_keuangan_nyata(
        penghasilan=req.penghasilan_per_bulan,
        pengeluaran=req.pengeluaran_per_bulan,
        kemampuan_menabung=kemampuan_menabung,
        setoran_dipakai=setoran_dipakai,
        modal_awal=req.modal_awal,
    )

    kategori_peluang = buat_kategori_peluang(mc["peluang_tercapai_persen"])

    return {
        "input": {
            "umur": req.umur,
            "umur_target": req.umur_target,
            "jangka_waktu_tahun": jangka_waktu_tahun,
            "penghasilan_per_bulan": round(req.penghasilan_per_bulan),
            "pengeluaran_per_bulan": round(req.pengeluaran_per_bulan),
            "kemampuan_menabung": round(kemampuan_menabung),
            "setoran_bulanan": round(setoran_dipakai),
            "jenis_target": req.jenis_target,
            "nilai_target": round(req.nilai_target),
            "target_dana_dihitung": round(target_dana),
            "penjelasan_target": penjelasan_target,
            "modal_awal": round(req.modal_awal),
            "profil_risiko": req.profil_risiko,
            "reinvestasi_dividen": req.reinvestasi_dividen,
            "inflasi_tahunan_persen": req.inflasi_tahunan_persen,
            "jumlah_simulasi": req.jumlah_simulasi,
        },
        "peringatan_setoran": peringatan_setoran,
        "panduan_keuangan_nyata": panduan_nyata,
        "profil": {
            "kode": portofolio["profil"],
            "nama": portofolio["nama_profil"],
            "deskripsi": portofolio["deskripsi"],
            "metrik": portofolio["metrik_portofolio"],
        },
        "pembagian_aset": {
            "per_jenis": per_jenis,
            "detail_aset": detail_aset,
        },
        "peluang_sukses": {
            "persen": mc["peluang_tercapai_persen"],
            "jumlah_skenario_berhasil": mc["jumlah_skenario_berhasil"],
            "jumlah_simulasi": mc["jumlah_simulasi"],
            "kategori_peluang": kategori_peluang,
            "skenario_pesimis_p10": mc["skenario_pesimis_p10"],
            "skenario_normal_p50": mc["skenario_normal_p50"],
            "skenario_normal_p50_daya_beli_hari_ini": round(mc["skenario_normal_p50"] / faktor_inflasi_akhir),
            "skenario_optimis_p90": mc["skenario_optimis_p90"],
            "saran_singkat": saran_perubahan_setoran["pesan"],
        },
        "saran_perubahan_setoran": saran_perubahan_setoran,
        "ringkasan_simulasi": {
            "total_setoran": sim_aktif["total_setoran"],
            "nilai_akhir": sim_aktif["nilai_akhir"],
            "nilai_akhir_daya_beli_hari_ini": round(sim_aktif["nilai_akhir"] / faktor_inflasi_akhir),
            "inflasi_tahunan_persen": req.inflasi_tahunan_persen,
            "total_keuntungan": sim_aktif["total_keuntungan"],
            "total_dividen": sim_aktif["total_dividen"],
            "estimasi_dividen_tahunan_akhir": sim_aktif["estimasi_dividen_tahunan_akhir"],
            "tambahan_dari_compounding_rp": comp["selisih_compounding_rp"],
            "persen_tambahan_compounding": comp["persen_tambahan_compounding"],
            "target_tercapai_simulasi": sim_aktif["target_tercapai"],
            "bulan_tercapai": sim_aktif["bulan_tercapai"],
            "tahun_tercapai": sim_aktif["tahun_tercapai"],
        },
        "proyeksi_per_tahun": proyeksi_per_tahun,
        "estimasi_dividen_per_bulan": {
            "dividen_bulanan_tahun_terakhir": div_bln_akhir,
            "dividen_bulanan_daya_beli_hari_ini": div_bln_riil_akhir,
            "dividen_tahunan_tahun_terakhir": div_th_akhir,
            "persen_menutup_pengeluaran": persen_tutup_pengeluaran,
            "persen_menutup_pengeluaran_riil": persen_tutup_pengeluaran_riil,
            "per_tahun": dividen_per_tahun_list,
        },
    }


if __name__ == "__main__":
    # Menjalankan server lokal di port 8000 (bisa diakses emulator Android via 10.0.2.2:8000)
    uvicorn.run(app, host="0.0.0.0", port=8000)
