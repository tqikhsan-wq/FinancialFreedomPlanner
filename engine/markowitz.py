"""
Mesin Optimasi Portofolio Markowitz - Financial Freedom Planner
Tujuan: Membagi persentase modal ke saham Indonesia (+ dividen), emas, dan
        instrumen lain untuk 3 profil risiko (aman, sedang, berani) dengan
        memanfaatkan data historis asli dan prediksi model ML terbaik.
"""

import os
import joblib
import numpy as np
import pandas as pd
from scipy.optimize import minimize

# Path dibuat relatif terhadap lokasi skrip agar tetap jalan dari folder mana pun
FOLDER_ENGINE = os.path.dirname(os.path.abspath(__file__))
ROOT_PROYEK = os.path.dirname(FOLDER_ENGINE)

PATH_RINGKASAN = os.path.join(ROOT_PROYEK, "dataset", "ringkasan_aset.csv")
PATH_HARGA = os.path.join(ROOT_PROYEK, "dataset", "harga_bulanan.csv")
PATH_DATASET_ML = os.path.join(ROOT_PROYEK, "dataset", "dataset_ml.csv")
PATH_MODEL_ML = os.path.join(ROOT_PROYEK, "ml", "model_terbaik.joblib")

# Acuan suku bunga bebas risiko Indonesia (~yield SBN) untuk menghitung Sharpe Ratio
SUKU_BUNGA_BEBAS_RISIKO = 0.06

# 14 aset investasi bersih:
# - Emas diwakili EMAS_IDR (Rp/gram) agar tidak dobel dengan GC=F dan GLD
# - IHSG (^JKSE) tidak dimasukkan ke alokasi karena hanya indeks pembanding
ASET_INVESTASI = [
    "BBCA.JK",
    "BBRI.JK",
    "BMRI.JK",
    "BBNI.JK",
    "TLKM.JK",
    "ASII.JK",
    "UNVR.JK",
    "ICBP.JK",
    "PTBA.JK",
    "ADRO.JK",
    "EMAS_IDR",
    "^GSPC",
    "TLT",
    "BTC-USD",
]

# Fitur yang dibutuhkan oleh model ML (harus sama persis dengan saat pelatihan)
FITUR_MODEL_ML = [
    "return_1m",
    "return_3m",
    "return_12m",
    "rasio_ma3",
    "rasio_ma12",
    "volatilitas_6m",
    "rsi_14",
    "dividen_12m",
    "dividend_yield_12m",
    "kurs_usdidr",
    "kurs_return_1m",
    "yield_obligasi_as_10th",
    "kode",
    "kategori",
]

# Aturan batas persentase tiap jenis aset dan tingkat penghindaran risiko (lambda)
# Semakin besar lambda, semakin fokus menekan fluktuasi/risiko daripada mengejar return
PROFIL_RISIKO = {
    "aman": {
        "nama_tampilan": "Aman (Konservatif)",
        "deskripsi": "Prioritas utama menjaga nilai uang, risiko rendah, fokus emas & obligasi.",
        "risk_aversion": 8.0,
        "maks_per_aset": 0.45,
        "maks_per_saham_id": 0.15,
        "batas_kategori": {
            "Obligasi": (0.25, 0.50),
            "Emas": (0.25, 0.45),
            "Saham ID": (0.15, 0.35),
            "Saham Global": (0.00, 0.15),
            "Kripto": (0.00, 0.00),
        },
    },
    "sedang": {
        "nama_tampilan": "Sedang (Moderat)",
        "deskripsi": "Seimbang antara pertumbuhan saham dividen Indonesia, emas, dan obligasi.",
        "risk_aversion": 3.0,
        "maks_per_aset": 0.35,
        "maks_per_saham_id": 0.18,
        "batas_kategori": {
            "Saham ID": (0.35, 0.60),
            "Emas": (0.15, 0.30),
            "Saham Global": (0.10, 0.25),
            "Obligasi": (0.10, 0.25),
            "Kripto": (0.00, 0.05),
        },
    },
    "berani": {
        "nama_tampilan": "Berani (Agresif)",
        "deskripsi": "Fokus mengejar pertumbuhan aset maksimal untuk jangka panjang, siap fluktuasi.",
        "risk_aversion": 1.0,
        "maks_per_aset": 0.30,
        "maks_per_saham_id": 0.20,
        "batas_kategori": {
            "Saham ID": (0.45, 0.75),
            "Saham Global": (0.10, 0.25),
            "Emas": (0.05, 0.15),
            "Obligasi": (0.00, 0.10),
            "Kripto": (0.05, 0.15),
        },
    },
}


def muat_data_aset() -> dict:
    """
    Memuat ringkasan historis asli, matriks kovariansi return bulanan,
    serta sinyal prediksi terbaru dari model ML terlatih.
    """
    ringkasan = pd.read_csv(PATH_RINGKASAN)
    ringkasan = ringkasan[ringkasan["kode"].isin(ASET_INVESTASI)].copy()
    ringkasan["urutan"] = ringkasan["kode"].apply(lambda k: ASET_INVESTASI.index(k))
    ringkasan = ringkasan.sort_values("urutan").drop(columns=["urutan"]).reset_index(drop=True)

    # Hitung matriks kovariansi dari data harga bulanan asli pada irisan tanggal yang sama
    harga = pd.read_csv(PATH_HARGA, parse_dates=["tanggal"])
    harga = harga[harga["kode"].isin(ASET_INVESTASI)]
    tabel_harga = harga.pivot(index="tanggal", columns="kode", values="adj_close")[ASET_INVESTASI]
    return_bulanan = tabel_harga.pct_change().dropna()

    cov_bulanan = return_bulanan.cov().values
    cov_tahunan = cov_bulanan * 12.0

    # Muat model ML terbaik untuk memberi sinyal prediksi jangka pendek (bobot 20%)
    dataset_ml = pd.read_csv(PATH_DATASET_ML)
    baris_terbaru = dataset_ml[dataset_ml["target_return_depan"].isna()].copy()
    baris_terbaru = baris_terbaru[baris_terbaru["kode"].isin(ASET_INVESTASI)]

    model_ml = joblib.load(PATH_MODEL_ML)
    pred_bulanan_raw = model_ml.predict(baris_terbaru[FITUR_MODEL_ML])
    peta_pred_ml = dict(zip(baris_terbaru["kode"], pred_bulanan_raw))

    expected_return_tahunan = []
    yield_dividen_tahunan = []
    return_harga_tahunan = []
    prediksi_ml_tahunan = []

    for _, baris in ringkasan.iterrows():
        kode = baris["kode"]
        cagr_total = float(baris["cagr_total_dengan_dividen"])
        div_yield = max(0.0, float(baris["tambahan_dari_dividen"]))

        # Setahunkan prediksi bulanan ML lalu batasi di [-30%, +40%] agar stabil untuk rencana jangka panjang
        pred_ml_th = float(np.clip(peta_pred_ml.get(kode, 0.0) * 12.0, -0.30, 0.40))

        # Gabungkan 80% rekam jejak historis + 20% sinyal ML terkini
        exp_ret = 0.80 * cagr_total + 0.20 * pred_ml_th
        ret_harga = exp_ret - div_yield

        expected_return_tahunan.append(exp_ret)
        yield_dividen_tahunan.append(div_yield)
        return_harga_tahunan.append(ret_harga)
        prediksi_ml_tahunan.append(pred_ml_th)

    ringkasan["expected_return_tahunan"] = expected_return_tahunan
    ringkasan["yield_dividen_tahunan"] = yield_dividen_tahunan
    ringkasan["return_harga_tahunan"] = return_harga_tahunan
    ringkasan["prediksi_ml_tahunan"] = prediksi_ml_tahunan

    return {
        "tabel_aset": ringkasan,
        "kode_aset": ringkasan["kode"].tolist(),
        "kategori_aset": ringkasan["kategori"].tolist(),
        "expected_return_tahunan": np.array(expected_return_tahunan, dtype=float),
        "yield_dividen_tahunan": np.array(yield_dividen_tahunan, dtype=float),
        "return_harga_tahunan": np.array(return_harga_tahunan, dtype=float),
        "cov_bulanan": cov_bulanan,
        "cov_tahunan": cov_tahunan,
        "periode_kovariansi": {
            "mulai": str(return_bulanan.index.min().date()),
            "akhir": str(return_bulanan.index.max().date()),
            "jumlah_bulan": int(len(return_bulanan)),
        },
    }


def _rapikan_bobot(w: np.ndarray, kategori_aset: list, batas_kategori: dict, ambang: float = 1e-4) -> np.ndarray:
    """
    Membersihkan bobot sangat kecil (< 0,01%) tanpa melanggar batas persentase tiap kategori.
    Sisa pembulatan dipindahkan ke aset terbesar di kategori yang sama.
    """
    w_bersih = w.copy()
    for kat, (b_min, b_max) in batas_kategori.items():
        idx_kat = [i for i, k in enumerate(kategori_aset) if k == kat]
        if not idx_kat:
            continue

        # Jika batas atas 0, pastikan seluruh aset kategori ini nol
        if b_max <= 0:
            w_bersih[idx_kat] = 0.0
            continue

        idx_besar = [i for i in idx_kat if w_bersih[i] >= ambang]
        sisa_kecil = float(sum(w_bersih[i] for i in idx_kat if w_bersih[i] < ambang))

        for i in idx_kat:
            if w_bersih[i] < ambang:
                w_bersih[i] = 0.0

        if sisa_kecil > 0:
            if idx_besar:
                # Pindahkan sisa kecil ke aset dengan bobot paling besar di kategori ini
                target_idx = max(idx_besar, key=lambda i: w_bersih[i])
                w_bersih[target_idx] += sisa_kecil
            elif b_min > 0:
                target_idx = max(idx_kat, key=lambda i: w[i])
                w_bersih[target_idx] += sisa_kecil

    # Normalisasi akhir agar total tepat 1.0 (100%)
    total = float(w_bersih.sum())
    if total > 0:
        w_bersih = w_bersih / total
    return w_bersih


def optimasi_markowitz(profil: str, data_aset: dict = None) -> dict:
    """
    Menghitung bobot portofolio optimal menggunakan Mean-Variance Optimization (Markowitz)
    sesuai profil risiko ('aman', 'sedang', atau 'berani').
    """
    profil_key = profil.lower().strip()
    if profil_key not in PROFIL_RISIKO:
        raise ValueError(f"Profil '{profil}' tidak dikenal. Pilih: {list(PROFIL_RISIKO.keys())}")

    if data_aset is None:
        data_aset = muat_data_aset()

    aturan = PROFIL_RISIKO[profil_key]
    lam = float(aturan["risk_aversion"])
    batas_kat = aturan["batas_kategori"]

    mu = data_aset["expected_return_tahunan"]
    cov = data_aset["cov_tahunan"]
    cov_bln = data_aset["cov_bulanan"]
    kategori_aset = data_aset["kategori_aset"]
    n_aset = len(mu)

    # Fungsi tujuan Markowitz: minimalkan risiko (varians) dikurangi daya tarik return
    def fungsi_tujuan(w):
        varians_portofolio = float(w @ cov @ w)
        return_portofolio = float(w @ mu)
        return 0.5 * lam * varians_portofolio - return_portofolio

    # Batas bawah & batas atas bobot per masing-masing aset
    bounds = []
    for kat in kategori_aset:
        b_min_kat, b_max_kat = batas_kat[kat]
        if b_max_kat <= 0:
            bounds.append((0.0, 0.0))
        elif kat == "Saham ID":
            bounds.append((0.0, min(aturan["maks_per_saham_id"], b_max_kat)))
        else:
            bounds.append((0.0, min(aturan["maks_per_aset"], b_max_kat)))

    # Kendala: total bobot harus 100%, plus batas minimum & maksimum tiap kategori
    kendala = [{"type": "eq", "fun": lambda w: np.sum(w) - 1.0}]
    for kat, (b_min, b_max) in batas_kat.items():
        idx_kat = [i for i, k in enumerate(kategori_aset) if k == kat]
        if not idx_kat:
            continue
        kendala.append({"type": "ineq", "fun": lambda w, idx=idx_kat, mn=b_min: np.sum(w[idx]) - mn})
        kendala.append({"type": "ineq", "fun": lambda w, idx=idx_kat, mx=b_max: mx - np.sum(w[idx])})

    # Titik awal optimasi yang valid (seimbang sesuai nilai tengah tiap kategori)
    w0 = np.zeros(n_aset)
    for kat, (b_min, b_max) in batas_kat.items():
        idx_kat = [i for i, k in enumerate(kategori_aset) if k == kat]
        if idx_kat:
            w0[idx_kat] = ((b_min + b_max) / 2.0) / len(idx_kat)
    w0 = w0 / w0.sum()

    hasil_opt = minimize(
        fungsi_tujuan,
        w0,
        method="SLSQP",
        bounds=bounds,
        constraints=kendala,
        options={"ftol": 1e-10, "maxiter": 1000},
    )

    if not hasil_opt.success:
        raise RuntimeError(f"Optimasi Markowitz gagal untuk profil '{profil_key}': {hasil_opt.message}")

    w_opt = _rapikan_bobot(hasil_opt.x, kategori_aset, batas_kat)

    # Hitung metrik portofolio gabungan
    exp_ret = float(w_opt @ mu)
    div_yield = float(w_opt @ data_aset["yield_dividen_tahunan"])
    ret_harga = float(w_opt @ data_aset["return_harga_tahunan"])
    vol_th = float(np.sqrt(w_opt @ cov @ w_opt))
    vol_bln = float(np.sqrt(w_opt @ cov_bln @ w_opt))
    sharpe = (exp_ret - SUKU_BUNGA_BEBAS_RISIKO) / vol_th if vol_th > 0 else 0.0

    # Ringkasan per kategori aset beserta pengecekan kepatuhan batas
    tabel = data_aset["tabel_aset"]
    ringkasan_kategori = {}
    for kat, (b_min, b_max) in batas_kat.items():
        idx_kat = [i for i, k in enumerate(kategori_aset) if k == kat]
        bobot_kat = float(sum(w_opt[i] for i in idx_kat))
        ringkasan_kategori[kat] = {
            "bobot": round(bobot_kat, 6),
            "persen": round(bobot_kat * 100.0, 2),
            "batas_min_persen": round(b_min * 100.0, 2),
            "batas_max_persen": round(b_max * 100.0, 2),
        }

    # Detail alokasi per aset (urutkan dari bobot terbesar, hanya tampilkan yang > 0 di daftar aktif)
    alokasi_semua = []
    for i, baris in tabel.iterrows():
        bobot_i = float(w_opt[i])
        alokasi_semua.append(
            {
                "kode": baris["kode"],
                "nama": baris["nama"],
                "kategori": baris["kategori"],
                "bobot": round(bobot_i, 6),
                "persen": round(bobot_i * 100.0, 2),
                "expected_return_tahunan_persen": round(float(baris["expected_return_tahunan"]) * 100.0, 2),
                "yield_dividen_persen": round(float(baris["yield_dividen_tahunan"]) * 100.0, 2),
                "volatilitas_tahunan_persen": round(float(baris["volatilitas_tahunan"]) * 100.0, 2),
            }
        )

    alokasi_aktif = sorted(
        [a for a in alokasi_semua if a["bobot"] > 0],
        key=lambda x: x["bobot"],
        reverse=True,
    )

    return {
        "profil": profil_key,
        "nama_profil": aturan["nama_tampilan"],
        "deskripsi": aturan["deskripsi"],
        "risk_aversion": lam,
        "metrik_portofolio": {
            "expected_return_tahunan": round(exp_ret, 6),
            "expected_return_persen": round(exp_ret * 100.0, 2),
            "return_harga_tahunan": round(ret_harga, 6),
            "return_harga_persen": round(ret_harga * 100.0, 2),
            "yield_dividen_tahunan": round(div_yield, 6),
            "yield_dividen_persen": round(div_yield * 100.0, 2),
            "volatilitas_tahunan": round(vol_th, 6),
            "volatilitas_persen": round(vol_th * 100.0, 2),
            "volatilitas_bulanan": round(vol_bln, 6),
            "sharpe_ratio": round(sharpe, 4),
        },
        "bobot_vektor": w_opt.tolist(),
        "alokasi_kategori": ringkasan_kategori,
        "alokasi_aset": alokasi_aktif,
    }


def optimasi_semua_profil(data_aset: dict = None) -> dict:
    """Menjalankan optimasi Markowitz untuk ketiga profil risiko sekaligus."""
    if data_aset is None:
        data_aset = muat_data_aset()
    return {
        profil: optimasi_markowitz(profil, data_aset=data_aset)
        for profil in ("aman", "sedang", "berani")
    }
