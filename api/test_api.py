"""
Skrip Pengujian API - Financial Freedom Planner
Menguji GET /evaluasi dan POST /rekomendasi dengan aturan input lengkap:
  - Jangka waktu = umur_target - umur
  - Kemampuan menabung = penghasilan_per_bulan - pengeluaran_per_bulan (+ peringatan jika melebihi)
  - Target penghasilan pasif = pengeluaran tahunan x 25
  - Saran perubahan setoran otomatis bila peluang sukses < 70%
  - Estimasi dividen per bulan dan proyeksi per tahun

Cara pakai:
  1. Tes langsung (TestClient): python api/test_api.py
  2. Tes ke server uvicorn   : python api/test_api.py --url http://127.0.0.1:8000
"""

import argparse
import os
import sys

import requests
from fastapi.testclient import TestClient

# Pastikan folder root proyek masuk ke sys.path agar bisa dijalankan dari folder mana saja
FOLDER_API = os.path.dirname(os.path.abspath(__file__))
ROOT_PROYEK = os.path.dirname(FOLDER_API)
if ROOT_PROYEK not in sys.path:
    sys.path.insert(0, ROOT_PROYEK)

from api.main import app


def format_rp(nilai: float) -> str:
    """Format angka menjadi teks Rupiah agar mudah dibaca di terminal."""
    return f"Rp{nilai:,.0f}".replace(",", ".")


class KlienTester:
    """Pembungkus agar fungsi tes yang sama bisa memakai TestClient maupun HTTP server asli."""

    def __init__(self, base_url: str = None):
        self.base_url = base_url.rstrip("/") if base_url else None
        self.client = None if self.base_url else TestClient(app)

    def get(self, path: str):
        if self.base_url:
            return requests.get(f"{self.base_url}{path}", timeout=30)
        return self.client.get(path)

    def post(self, path: str, json_data: dict):
        if self.base_url:
            return requests.post(f"{self.base_url}{path}", json=json_data, timeout=30)
        return self.client.post(path, json=json_data)


def uji_evaluasi(klien: KlienTester):
    """Tes 1: Menguji endpoint GET /evaluasi."""
    print("1. Menguji GET /evaluasi ...")
    resp = klien.get("/evaluasi")
    assert resp.status_code == 200, f"Status gagal: {resp.status_code} - {resp.text}"
    data = resp.json()

    for kunci in ("pembagian_waktu", "evaluasi_uji", "model_terbaik"):
        assert kunci in data, f"Kunci '{kunci}' tidak ditemukan di /evaluasi"

    lr = data["evaluasi_uji"]["linear_regression"]
    rf = data["evaluasi_uji"]["random_forest"]
    print(f"   - Status HTTP  : {resp.status_code} OK | Model terbaik: {data['model_terbaik']['nama']}")
    print(f"   - Regresi Linear: MAE {lr['mae']*100:.2f}%, Arah {lr['akurasi_arah_persen']:.2f}%")
    print(f"   - Random Forest : MAE {rf['mae']*100:.2f}%, Arah {rf['akurasi_arah_persen']:.2f}%")


def uji_target_jumlah_uang_dan_saran(klien: KlienTester):
    """Tes 2: Target jumlah uang (Rp1 M, 15 tahun, setoran Rp2 jt/bln) + cek saran jika peluang < 70%."""
    print("\n2. Menguji POST /rekomendasi [Target Jumlah Uang Rp1 M, Umur 25 -> 40] ...")

    for profil in ("aman", "sedang", "berani"):
        payload = {
            "umur": 25,
            "umur_target": 40,
            "penghasilan_per_bulan": 8_000_000,
            "pengeluaran_per_bulan": 5_000_000,
            "jenis_target": "jumlah_uang",
            "nilai_target": 1_000_000_000,
            "modal_awal": 0,
            "setoran_bulanan": 2_000_000,
            "profil_risiko": profil,
        }
        resp = klien.post("/rekomendasi", payload)
        assert resp.status_code == 200, f"Gagal pada profil '{profil}': {resp.status_code} - {resp.text}"
        hasil = resp.json()

        assert hasil["input"]["jangka_waktu_tahun"] == 15
        assert hasil["input"]["kemampuan_menabung"] == 3_000_000
        assert hasil["peringatan_setoran"]["ada_peringatan"] is False
        assert len(hasil["proyeksi_per_tahun"]) == 16
        assert len(hasil["estimasi_dividen_per_bulan"]["per_tahun"]) == 15

        total_persen = sum(a["persen"] for a in hasil["pembagian_aset"]["detail_aset"])
        assert abs(total_persen - 100.0) <= 0.1

        peluang = hasil["peluang_sukses"]["persen"]
        saran = hasil["saran_perubahan_setoran"]
        div_akhir = hasil["estimasi_dividen_per_bulan"]["dividen_bulanan_tahun_terakhir"]

        if peluang < 70.0:
            assert saran["perlu_penyesuaian"] is True
            assert saran["setoran_disarankan"] > 2_000_000
            assert saran["peluang_setelah_penyesuaian_persen"] >= 70.0
            info_saran = (
                f"Saran setoran: {format_rp(saran['setoran_disarankan'])}/bln "
                f"(peluang jadi {saran['peluang_setelah_penyesuaian_persen']:.1f}%)"
            )
        else:
            assert saran["perlu_penyesuaian"] is False
            info_saran = "Tidak perlu ubah setoran (>= 70%)"

        print(
            f"   - {profil.upper():6s} | Peluang: {peluang:5.2f}% | "
            f"Dividen akhir: {format_rp(div_akhir)}/bln | {info_saran}"
        )


def uji_target_penghasilan_pasif(klien: KlienTester):
    """Tes 3: Target penghasilan pasif (kebutuhan dana = pengeluaran tahunan x 25)."""
    print("\n3. Menguji POST /rekomendasi [Target Penghasilan Pasif Rp5 Jt/bln, Umur 28 -> 48] ...")
    payload = {
        "umur": 28,
        "umur_target": 48,
        "penghasilan_per_bulan": 12_000_000,
        "pengeluaran_per_bulan": 5_000_000,
        "jenis_target": "penghasilan_pasif",
        "nilai_target": 5_000_000,
        "modal_awal": 50_000_000,
        "profil_risiko": "sedang",
    }
    resp = klien.post("/rekomendasi", payload)
    assert resp.status_code == 200, f"Gagal: {resp.status_code} - {resp.text}"
    hasil = resp.json()

    assert hasil["input"]["jangka_waktu_tahun"] == 20
    assert hasil["input"]["setoran_bulanan"] == 7_000_000  # otomatis pakai kemampuan menabung
    assert hasil["input"]["target_dana_dihitung"] == 1_500_000_000  # 5 jt * 12 * 25
    assert hasil["estimasi_dividen_per_bulan"]["dividen_bulanan_tahun_terakhir"] > 0

    print(f"   - Jangka waktu       : {hasil['input']['jangka_waktu_tahun']} tahun (umur 28 -> 48)")
    print(f"   - Setoran otomatis   : {format_rp(hasil['input']['setoran_bulanan'])}/bln")
    print(f"   - Kebutuhan dana 25x : {format_rp(hasil['input']['target_dana_dihitung'])}")
    print(f"   - Peluang sukses     : {hasil['peluang_sukses']['persen']:.2f}%")
    print(
        f"   - Dividen th ke-20   : {format_rp(hasil['estimasi_dividen_per_bulan']['dividen_bulanan_tahun_terakhir'])}/bln "
        f"({hasil['estimasi_dividen_per_bulan']['persen_menutup_pengeluaran']:.1f}% dari pengeluaran)"
    )


def uji_peringatan_kemampuan_menabung(klien: KlienTester):
    """Tes 4: Peringatan saat setoran melebihi (penghasilan - pengeluaran)."""
    print("\n4. Menguji peringatan saat setoran melebihi kemampuan menabung ...")
    payload = {
        "umur": 26,
        "umur_target": 41,
        "penghasilan_per_bulan": 7_000_000,
        "pengeluaran_per_bulan": 4_000_000,  # kemampuan menabung = 3 jt
        "jenis_target": "jumlah_uang",
        "nilai_target": 1_000_000_000,
        "modal_awal": 0,
        "setoran_bulanan": 4_500_000,  # melebihi 1,5 jt
        "profil_risiko": "sedang",
    }
    resp = klien.post("/rekomendasi", payload)
    assert resp.status_code == 200, f"Gagal: {resp.status_code} - {resp.text}"
    hasil = resp.json()

    peringatan = hasil["peringatan_setoran"]
    assert peringatan["ada_peringatan"] is True
    assert peringatan["kemampuan_menabung"] == 3_000_000
    assert peringatan["selisih_lebih"] == 1_500_000
    print(f"   - Peringatan aktif: {peringatan['pesan']}")


def uji_validasi_negatif(klien: KlienTester):
    """Tes 5: Memastikan input yang melanggar aturan ditolak dengan HTTP 422."""
    print("\n5. Menguji penolakan input salah (umur_target <= umur dan jenis_target salah) ...")
    resp1 = klien.post(
        "/rekomendasi",
        {
            "umur": 30,
            "umur_target": 30,
            "penghasilan_per_bulan": 8_000_000,
            "pengeluaran_per_bulan": 4_000_000,
            "jenis_target": "jumlah_uang",
            "nilai_target": 500_000_000,
            "modal_awal": 0,
            "profil_risiko": "sedang",
        },
    )
    assert resp1.status_code == 422, f"Seharusnya 422, dapat {resp1.status_code}"

    resp2 = klien.post(
        "/rekomendasi",
        {
            "umur": 25,
            "umur_target": 40,
            "penghasilan_per_bulan": 8_000_000,
            "pengeluaran_per_bulan": 4_000_000,
            "jenis_target": "salah",
            "nilai_target": 500_000_000,
            "modal_awal": 0,
            "profil_risiko": "sedang",
        },
    )
    assert resp2.status_code == 422, f"Seharusnya 422, dapat {resp2.status_code}"
    print("   - Input tidak valid ditolak dengan benar (HTTP 422).")


def uji_panduan_uang_dibawah_sejuta_dan_inflasi(klien: KlienTester):
    """Tes 6: Skenario dana nabung < Rp1 juta (fokus naikkan income + nabung kecil) & cek daya beli riil."""
    print("\n6. Menguji panduan keuangan nyata (< Rp1 juta/bln) & daya beli setelah inflasi ...")
    payload = {
        "umur": 22,
        "umur_target": 47,
        "penghasilan_per_bulan": 4_200_000,
        "pengeluaran_per_bulan": 3_600_000,  # sisa Rp600 ribu (< Rp1 juta)
        "jenis_target": "jumlah_uang",
        "nilai_target": 500_000_000,
        "modal_awal": 2_000_000,
        "setoran_bulanan": 500_000,
        "profil_risiko": "sedang",
        "inflasi_tahunan_persen": 3.5,
    }
    resp = klien.post("/rekomendasi", payload)
    assert resp.status_code == 200, f"Gagal: {resp.status_code} - {resp.text}"
    hasil = resp.json()

    panduan = hasil["panduan_keuangan_nyata"]
    ringkas = hasil["ringkasan_simulasi"]
    assert panduan["kode_tahap"] == "setoran_kecil"
    assert panduan["dana_darurat_min"] == 10_800_000
    assert panduan["dana_darurat_terpenuhi"] is False
    assert ringkas["nilai_akhir_daya_beli_hari_ini"] < ringkas["nilai_akhir"]
    assert hasil["proyeksi_per_tahun"][-1]["daya_beli_hari_ini"] == ringkas["nilai_akhir_daya_beli_hari_ini"]

    print(f"   - Tahap terdeteksi  : {panduan['judul_tahap']}")
    print(f"   - Dana darurat min  : {format_rp(panduan['dana_darurat_min'])} (Terpenuhi: {panduan['dana_darurat_terpenuhi']})")
    print(
        f"   - Nilai akhir 25 th : {format_rp(ringkas['nilai_akhir'])} "
        f"(Setara daya beli hari ini: {format_rp(ringkas['nilai_akhir_daya_beli_hari_ini'])})"
    )


def main():
    parser = argparse.ArgumentParser(description="Pengujian endpoint FastAPI Financial Freedom Planner.")
    parser.add_argument("--url", default=None, help="URL server aktif, misal http://127.0.0.1:8000")
    args = parser.parse_args()

    mode = f"HTTP Server ({args.url})" if args.url else "FastAPI TestClient (in-memory)"
    print(f"=== Pengujian API v2.1 [{mode}] ===")

    klien = KlienTester(base_url=args.url)
    uji_evaluasi(klien)
    uji_target_jumlah_uang_dan_saran(klien)
    uji_target_penghasilan_pasif(klien)
    uji_peringatan_kemampuan_menabung(klien)
    uji_validasi_negatif(klien)
    uji_panduan_uang_dibawah_sejuta_dan_inflasi(klien)

    print("\nSemua pengujian API v2.1 LULUS (OK).")


if __name__ == "__main__":
    main()
