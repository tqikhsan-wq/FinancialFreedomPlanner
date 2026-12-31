"""
Pelatihan & Evaluasi Model Machine Learning - Financial Freedom Planner
Tujuan: Memprediksi return bulan depan (target_return_depan) dari data asli
        dataset/dataset_ml.csv dengan membandingkan Regresi Linear dan Random Forest.

Catatan penting untuk presentasi:
- Data dibagi secara kronologis (80% tanggal lama untuk belajar, 20% tanggal baru untuk uji),
  TIDAK diacak agar tidak terjadi kebocoran data masa depan (data leakage).
"""

import json
import os
import joblib
import numpy as np
import pandas as pd

# Pakai backend 'Agg' agar grafik langsung disimpan ke file tanpa membuka jendela GUI
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.dates as mdates

from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestRegressor
from sklearn.linear_model import LinearRegression
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

# ---------------------------------------------------------------------------
# 1. Konfigurasi Lokasi File dan Daftar Fitur
# ---------------------------------------------------------------------------
# Path dibuat relatif terhadap lokasi skrip ini agar tetap jalan dari folder mana pun
FOLDER_ML = os.path.dirname(os.path.abspath(__file__))
ROOT_PROYEK = os.path.dirname(FOLDER_ML)
PATH_DATASET = os.path.join(ROOT_PROYEK, "dataset", "dataset_ml.csv")

# Fitur numerik: indikator harga masa lalu, risiko, dividen, dan kondisi makro
FITUR_NUMERIK = [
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
]

# Fitur kategorikal: identitas aset dan jenis instrumen
FITUR_KATEGORIKAL = ["kode", "kategori"]
SEMUA_FITUR = FITUR_NUMERIK + FITUR_KATEGORIKAL
TARGET = "target_return_depan"

RASIO_LATIH = 0.80  # 80% periode tanggal terlama untuk belajar, 20% terbaru untuk uji


def muat_dan_pisah_data(path_csv: str):
    """Memuat dataset asli dan memisahkannya berdasarkan urutan waktu (tanpa acak)."""
    df = pd.read_csv(path_csv, parse_dates=["tanggal"])

    # Baris berlabel = punya nilai return bulan depan; baris kosong = data bulan terakhir untuk prediksi
    df_berlabel = df[df[TARGET].notna()].copy()
    df_terbaru = df[df[TARGET].isna()].sort_values(["tanggal", "kode"]).copy()

    # PENTING: dataset_ml.csv disusun per aset, jadi pemisahan harus memakai daftar tanggal unik
    tanggal_unik = np.sort(df_berlabel["tanggal"].unique())
    indeks_batas = int(len(tanggal_unik) * RASIO_LATIH)
    cutoff_date = pd.Timestamp(tanggal_unik[indeks_batas - 1])

    # Data lama (<= cutoff_date) untuk belajar, data baru (> cutoff_date) untuk menguji
    df_train = (
        df_berlabel[df_berlabel["tanggal"] <= cutoff_date]
        .sort_values(["tanggal", "kode"])
        .reset_index(drop=True)
    )
    df_test = (
        df_berlabel[df_berlabel["tanggal"] > cutoff_date]
        .sort_values(["tanggal", "kode"])
        .reset_index(drop=True)
    )

    # Bukti eksplisit bahwa tidak ada data masa depan yang bocor ke data latih
    assert df_train["tanggal"].max() < df_test["tanggal"].min(), (
        "Terdeteksi kebocoran waktu antara data latih dan data uji!"
    )

    return df_train, df_test, df_terbaru, tanggal_unik, indeks_batas


def bangun_pipeline_model():
    """Menyiapkan 2 model pembanding: Regresi Linear (baseline) dan Random Forest."""
    # Regresi Linear perlu penskalaan fitur numerik agar koefisien stabil
    prep_linear = ColumnTransformer(
        transformers=[
            ("num", StandardScaler(), FITUR_NUMERIK),
            ("cat", OneHotEncoder(handle_unknown="ignore"), FITUR_KATEGORIKAL),
        ]
    )
    model_lr = Pipeline(
        steps=[
            ("prep", prep_linear),
            ("reg", LinearRegression()),
        ]
    )

    # Random Forest berbasis pohon keputusan, jadi fitur numerik tidak perlu diskalakan
    prep_rf = ColumnTransformer(
        transformers=[
            ("num", "passthrough", FITUR_NUMERIK),
            ("cat", OneHotEncoder(handle_unknown="ignore"), FITUR_KATEGORIKAL),
        ]
    )
    model_rf = Pipeline(
        steps=[
            ("prep", prep_rf),
            (
                "reg",
                RandomForestRegressor(
                    n_estimators=300,
                    max_depth=8,
                    min_samples_leaf=10,
                    random_state=42,
                    n_jobs=-1,
                ),
            ),
        ]
    )

    return {
        "linear_regression": model_lr,
        "random_forest": model_rf,
    }


def hitung_metrik(y_true: np.ndarray, y_pred: np.ndarray) -> dict:
    """Menghitung MAE, RMSE, Akurasi Arah Naik/Turun, dan R2."""
    mae = float(mean_absolute_error(y_true, y_pred))
    rmse = float(np.sqrt(mean_squared_error(y_true, y_pred)))
    # Arah benar jika prediksi dan kenyataan sama-sama > 0 (naik) atau <= 0 (turun/tetap)
    akurasi_arah = float(np.mean((y_pred > 0) == (y_true > 0)))
    r2 = float(r2_score(y_true, y_pred))

    return {
        "mae": round(mae, 6),
        "rmse": round(rmse, 6),
        "akurasi_arah": round(akurasi_arah, 6),
        "akurasi_arah_persen": round(akurasi_arah * 100.0, 2),
        "r2": round(r2, 6),
    }


def evaluasi_per_aset(df_test: pd.DataFrame, pred_lr: np.ndarray, pred_rf: np.ndarray) -> list:
    """Menghitung ringkasan akurasi di data uji untuk masing-masing aset."""
    tmp = df_test[["kode", "kategori", TARGET]].copy()
    tmp["pred_lr"] = pred_lr
    tmp["pred_rf"] = pred_rf

    hasil = []
    for kode, g in tmp.groupby("kode", sort=True):
        m_lr = hitung_metrik(g[TARGET].values, g["pred_lr"].values)
        m_rf = hitung_metrik(g[TARGET].values, g["pred_rf"].values)
        hasil.append(
            {
                "kode": kode,
                "kategori": str(g["kategori"].iloc[0]),
                "jumlah_bulan_uji": int(len(g)),
                "linear_regression": {
                    "mae": m_lr["mae"],
                    "rmse": m_lr["rmse"],
                    "akurasi_arah_persen": m_lr["akurasi_arah_persen"],
                },
                "random_forest": {
                    "mae": m_rf["mae"],
                    "rmse": m_rf["rmse"],
                    "akurasi_arah_persen": m_rf["akurasi_arah_persen"],
                },
            }
        )
    return hasil


def ambil_top_fitur_rf(pipeline_rf: Pipeline, top_n: int = 10) -> list:
    """Mengambil daftar fitur paling berpengaruh dari Random Forest."""
    prep = pipeline_rf.named_steps["prep"]
    reg = pipeline_rf.named_steps["reg"]

    nama_fitur_cat = list(prep.named_transformers_["cat"].get_feature_names_out(FITUR_KATEGORIKAL))
    semua_nama = FITUR_NUMERIK + nama_fitur_cat
    bobot = reg.feature_importances_

    pasangan = sorted(zip(semua_nama, bobot), key=lambda x: x[1], reverse=True)[:top_n]
    return [
        {"fitur": nama, "pengaruh": round(float(nilai), 6)}
        for nama, nilai in pasangan
    ]


def buat_grafik_prediksi_vs_kenyataan(
    df_test: pd.DataFrame,
    y_test: np.ndarray,
    pred_lr: np.ndarray,
    pred_rf: np.ndarray,
    metrik_lr: dict,
    metrik_rf: dict,
    path_output: str,
):
    """Membuat grafik perbandingan prediksi vs kenyataan (scatter & deret waktu aset contoh)."""
    plt.rcParams.update({"font.size": 9.5, "axes.edgecolor": "#CCCCCC"})
    fig, axes = plt.subplots(2, 2, figsize=(13.5, 9.5), dpi=150)

    # Samakan skala sumbu scatter agar kedua model bisa dibandingkan secara adil
    semua_nilai = np.concatenate([y_test, pred_lr, pred_rf])
    batas_min = float(np.percentile(semua_nilai, 0.5)) - 0.03
    batas_max = float(np.percentile(semua_nilai, 99.5)) + 0.03
    # Pastikan area ekstrem tetap tercakup bila tidak terlalu jauh
    batas_min = min(batas_min, float(pred_lr.min()) - 0.02, float(pred_rf.min()) - 0.02, -0.35)
    batas_max = max(batas_max, float(pred_lr.max()) + 0.02, float(pred_rf.max()) + 0.02, 0.35)

    panel_scatter = [
        (axes[0, 0], pred_lr, "Regresi Linear", metrik_lr, "#1F77B4"),
        (axes[0, 1], pred_rf, "Random Forest", metrik_rf, "#2CA02C"),
    ]

    for ax, y_pred, judul_model, m, warna in panel_scatter:
        ax.scatter(y_test * 100, y_pred * 100, alpha=0.45, s=22, color=warna, edgecolors="none")
        # Garis diagonal y = x (prediksi sempurna) dan garis nol (batas naik/turun)
        ax.plot([batas_min * 100, batas_max * 100], [batas_min * 100, batas_max * 100],
                linestyle="--", color="#D62728", linewidth=1.3, label="Prediksi Ideal (y = x)")
        ax.axhline(0, color="#666666", linestyle=":", linewidth=0.9)
        ax.axvline(0, color="#666666", linestyle=":", linewidth=0.9)

        ax.set_xlim(batas_min * 100, batas_max * 100)
        ax.set_ylim(batas_min * 100, batas_max * 100)
        ax.set_title(f"{judul_model}: Prediksi vs Kenyataan (Data Uji)", fontweight="bold", pad=8)
        ax.set_xlabel("Return Kenyataan Bulan Depan (%)")
        ax.set_ylabel("Return Prediksi Model (%)")
        ax.grid(True, linestyle="--", alpha=0.25)
        ax.legend(loc="upper left", frameon=True, facecolor="white", framealpha=0.85)

        teks_skor = (
            f"MAE  : {m['mae']*100:.2f}%\n"
            f"RMSE : {m['rmse']*100:.2f}%\n"
            f"Arah : {m['akurasi_arah_persen']:.1f}%"
        )
        ax.text(
            0.97, 0.05, teks_skor,
            transform=ax.transAxes, ha="right", va="bottom",
            fontsize=9, family="monospace",
            bbox=dict(boxstyle="round,pad=0.4", facecolor="#F8F9FA", edgecolor="#BBBBBB"),
        )

    # Baris bawah: contoh deret waktu nyata periode uji untuk Saham ID (BBCA.JK) & Emas (EMAS_IDR)
    df_plot = df_test[["tanggal", "kode", TARGET]].copy()
    df_plot["pred_lr"] = pred_lr
    df_plot["pred_rf"] = pred_rf

    contoh_aset = [
        (axes[1, 0], "BBCA.JK", "Contoh Saham Indonesia: Bank BCA (BBCA.JK)"),
        (axes[1, 1], "EMAS_IDR", "Contoh Penjaga Nilai: Emas Rupiah/gram (EMAS_IDR)"),
    ]

    for ax, kode_aset, judul in contoh_aset:
        sub = df_plot[df_plot["kode"] == kode_aset].sort_values("tanggal")
        ax.plot(sub["tanggal"], sub[TARGET] * 100, color="#222222", linewidth=1.8, marker="o", markersize=3.5, label="Kenyataan")
        ax.plot(sub["tanggal"], sub["pred_lr"] * 100, color="#1F77B4", linewidth=1.3, linestyle="--", label="Regresi Linear")
        ax.plot(sub["tanggal"], sub["pred_rf"] * 100, color="#2CA02C", linewidth=1.5, linestyle="-.", label="Random Forest")
        ax.axhline(0, color="#888888", linestyle=":", linewidth=0.9)

        ax.set_title(judul, fontweight="bold", pad=8)
        ax.set_ylabel("Return Bulanan (%)")
        ax.set_xlabel("Periode Uji (Waktu Terbaru)")
        ax.xaxis.set_major_locator(mdates.MonthLocator(interval=6))
        ax.xaxis.set_major_formatter(mdates.DateFormatter("%Y-%m"))
        ax.tick_params(axis="x", rotation=25)
        ax.grid(True, linestyle="--", alpha=0.25)
        ax.legend(loc="upper right", frameon=True, facecolor="white", framealpha=0.85, fontsize=8.5)

    fig.suptitle(
        "Evaluasi Model Prediksi Return Bulan Depan (Data Uji Kronologis 2023–2026)",
        fontsize=13, fontweight="bold", y=0.98,
    )
    plt.tight_layout(rect=[0, 0, 1, 0.95])
    fig.savefig(path_output, dpi=150)
    plt.close(fig)


def buat_grafik_perbandingan_model(
    metrik_lr: dict,
    metrik_rf: dict,
    top_fitur: list,
    path_output: str,
):
    """Membuat grafik ringkasan skor kedua model dan faktor paling berpengaruh."""
    plt.rcParams.update({"font.size": 9.5, "axes.edgecolor": "#CCCCCC"})
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(13, 5.2), dpi=150)

    # Panel Kiri: Perbandingan MAE, RMSE (dalam %), dan Akurasi Arah (skala kanan)
    label_error = ["MAE (%)\n(lebih kecil lebih baik)", "RMSE (%)\n(lebih kecil lebih baik)"]
    nilai_lr = [metrik_lr["mae"] * 100, metrik_lr["rmse"] * 100]
    nilai_rf = [metrik_rf["mae"] * 100, metrik_rf["rmse"] * 100]

    x = np.arange(len(label_error))
    lebar = 0.32
    b1 = ax1.bar(x - lebar / 2, nilai_lr, lebar, label="Regresi Linear", color="#1F77B4", alpha=0.9)
    b2 = ax1.bar(x + lebar / 2, nilai_rf, lebar, label="Random Forest", color="#2CA02C", alpha=0.9)

    ax1.set_xticks(x)
    ax1.set_xticklabels(label_error)
    ax1.set_ylabel("Kesalahan Prediksi (%)")
    ax1.set_ylim(0, max(nilai_lr + nilai_rf) * 1.28)
    ax1.set_title("Perbandingan Kesalahan Prediksi (Data Uji)", fontweight="bold", pad=10)
    ax1.grid(True, axis="y", linestyle="--", alpha=0.25)

    for bar in list(b1) + list(b2):
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + 0.12, f"{h:.2f}%",
                 ha="center", va="bottom", fontsize=9, fontweight="bold")

    teks_arah = (
        f"Akurasi Arah Naik/Turun:\n"
        f"- Regresi Linear : {metrik_lr['akurasi_arah_persen']:.2f}%\n"
        f"- Random Forest  : {metrik_rf['akurasi_arah_persen']:.2f}%"
    )
    ax1.text(
        0.5, 0.95, teks_arah,
        transform=ax1.transAxes, ha="center", va="top", fontsize=9,
        bbox=dict(boxstyle="round,pad=0.4", facecolor="#F8F9FA", edgecolor="#BBBBBB"),
    )
    ax1.legend(loc="lower right", frameon=True, facecolor="white")

    # Panel Kanan: 10 Fitur Paling Berpengaruh dari Random Forest
    label_ramah = {
        "return_1m": "Return 1 Bulan Terakhir",
        "return_3m": "Return 3 Bulan Terakhir",
        "return_12m": "Return 12 Bulan Terakhir",
        "rasio_ma3": "Jarak Harga vs Rata-rata 3 Bln",
        "rasio_ma12": "Jarak Harga vs Rata-rata 12 Bln",
        "volatilitas_6m": "Volatilitas (Risiko) 6 Bulan",
        "rsi_14": "Indikator Momentum RSI-14",
        "dividen_12m": "Total Dividen 12 Bulan (Rp)",
        "dividend_yield_12m": "Dividend Yield 12 Bulan",
        "kurs_usdidr": "Kurs USD / Rupiah",
        "kurs_return_1m": "Perubahan Kurs 1 Bulan",
        "yield_obligasi_as_10th": "Yield Obligasi AS 10 Th (%)",
    }

    fitur_urut = list(reversed(top_fitur))
    nama_tampil = [label_ramah.get(item["fitur"], item["fitur"]) for item in fitur_urut]
    skor = [item["pengaruh"] * 100 for item in fitur_urut]

    ax2.barh(nama_tampil, skor, color="#3B7A57", alpha=0.9)
    ax2.set_xlabel("Tingkat Pengaruh Fitur (%)")
    ax2.set_title("10 Faktor Paling Berpengaruh (Random Forest)", fontweight="bold", pad=10)
    ax2.set_xlim(0, max(skor) * 1.22)
    ax2.grid(True, axis="x", linestyle="--", alpha=0.25)

    for i, v in enumerate(skor):
        ax2.text(v + 0.3, i, f"{v:.1f}%", va="center", fontsize=8.5)

    plt.tight_layout()
    fig.savefig(path_output, dpi=150)
    plt.close(fig)


def main():
    os.makedirs(FOLDER_ML, exist_ok=True)

    print("1. Memuat dataset asli dan membagi data berdasarkan urutan waktu...")
    df_train, df_test, df_terbaru, tanggal_unik, indeks_batas = muat_dan_pisah_data(PATH_DATASET)

    X_train, y_train = df_train[SEMUA_FITUR], df_train[TARGET].values
    X_test, y_test = df_test[SEMUA_FITUR], df_test[TARGET].values

    print(f"   - Total tanggal unik berlabel : {len(tanggal_unik)} bulan")
    print(f"   - Data Latih ({indeks_batas} bulan lama): {len(df_train)} baris "
          f"({df_train['tanggal'].min().date()} s.d. {df_train['tanggal'].max().date()})")
    print(f"   - Data Uji   ({len(tanggal_unik) - indeks_batas} bulan baru): {len(df_test)} baris "
          f"({df_test['tanggal'].min().date()} s.d. {df_test['tanggal'].max().date()})")
    print(f"   - Data Terbaru (tanpa label)  : {len(df_terbaru)} baris ({df_terbaru['tanggal'].max().date()})")

    print("\n2. Melatih model Regresi Linear dan Random Forest...")
    model_dict = bangun_pipeline_model()
    hasil_prediksi_uji = {}
    metrik_uji = {}
    metrik_latih = {}

    for nama_model, model in model_dict.items():
        model.fit(X_train, y_train)
        pred_train = model.predict(X_train)
        pred_test = model.predict(X_test)

        hasil_prediksi_uji[nama_model] = pred_test
        metrik_latih[nama_model] = hitung_metrik(y_train, pred_train)
        metrik_uji[nama_model] = hitung_metrik(y_test, pred_test)

    # Pilih model terbaik berdasarkan RMSE terkecil pada data uji
    nama_terbaik = min(metrik_uji.keys(), key=lambda k: metrik_uji[k]["rmse"])
    model_terbaik = model_dict[nama_terbaik]

    print("\n3. Hasil Evaluasi pada Data Uji:")
    for nama_model, m in metrik_uji.items():
        print(
            f"   - {nama_model:18s} | MAE: {m['mae']:.5f} ({m['mae']*100:.2f}%) | "
            f"RMSE: {m['rmse']:.5f} ({m['rmse']*100:.2f}%) | "
            f"Akurasi Arah: {m['akurasi_arah_persen']:.2f}%"
        )
    print(f"   => Model terbaik (RMSE uji terkecil): {nama_terbaik}")

    print("\n4. Menyimpan model (.joblib) dan hasil evaluasi (metrics.json)...")
    joblib.dump(model_dict["linear_regression"], os.path.join(FOLDER_ML, "model_linear_regression.joblib"))
    joblib.dump(model_dict["random_forest"], os.path.join(FOLDER_ML, "model_random_forest.joblib"))
    joblib.dump(model_terbaik, os.path.join(FOLDER_ML, "model_terbaik.joblib"))

    top_fitur = ambil_top_fitur_rf(model_dict["random_forest"], top_n=10)
    per_aset = evaluasi_per_aset(
        df_test,
        hasil_prediksi_uji["linear_regression"],
        hasil_prediksi_uji["random_forest"],
    )

    # Prediksi bulan berikutnya menggunakan data terbaru (Nov 2026) yang belum memiliki label
    pred_terbaru = model_terbaik.predict(df_terbaru[SEMUA_FITUR])
    daftar_prediksi_terbaru = [
        {
            "tanggal_data": str(baris["tanggal"].date()),
            "kode": baris["kode"],
            "kategori": baris["kategori"],
            "prediksi_return_bulan_depan": round(float(pred), 6),
            "prediksi_persen": round(float(pred) * 100.0, 2),
        }
        for (_, baris), pred in zip(df_terbaru.iterrows(), pred_terbaru)
    ]

    ringkasan_json = {
        "sumber_data": "dataset/dataset_ml.csv",
        "target": TARGET,
        "fitur_numerik": FITUR_NUMERIK,
        "fitur_kategorikal": FITUR_KATEGORIKAL,
        "pembagian_waktu": {
            "metode": "Kronologis tanpa acak (80% tanggal terlama untuk latih, 20% tanggal terbaru untuk uji)",
            "total_tanggal_unik_berlabel": int(len(tanggal_unik)),
            "jumlah_bulan_latih": int(indeks_batas),
            "jumlah_bulan_uji": int(len(tanggal_unik) - indeks_batas),
            "jumlah_baris_latih": int(len(df_train)),
            "jumlah_baris_uji": int(len(df_test)),
            "latih_mulai": str(df_train["tanggal"].min().date()),
            "latih_akhir": str(df_train["tanggal"].max().date()),
            "uji_mulai": str(df_test["tanggal"].min().date()),
            "uji_akhir": str(df_test["tanggal"].max().date()),
            "bukti_tanpa_kebocoran_waktu": bool(df_train["tanggal"].max() < df_test["tanggal"].min()),
        },
        "evaluasi_uji": metrik_uji,
        "evaluasi_latih": metrik_latih,
        "model_terbaik": {
            "nama": nama_terbaik,
            "kriteria_pemilihan": "RMSE terkecil pada data uji kronologis",
            "file_model": "ml/model_terbaik.joblib",
        },
        "top_10_fitur_random_forest": top_fitur,
        "evaluasi_per_aset_uji": per_aset,
        "prediksi_bulan_depan_data_terbaru": daftar_prediksi_terbaru,
    }

    path_metrics = os.path.join(FOLDER_ML, "metrics.json")
    with open(path_metrics, "w", encoding="utf-8") as f:
        json.dump(ringkasan_json, f, indent=2, ensure_ascii=False)

    print("\n5. Membuat grafik prediksi vs kenyataan dan perbandingan model...")
    buat_grafik_prediksi_vs_kenyataan(
        df_test=df_test,
        y_test=y_test,
        pred_lr=hasil_prediksi_uji["linear_regression"],
        pred_rf=hasil_prediksi_uji["random_forest"],
        metrik_lr=metrik_uji["linear_regression"],
        metrik_rf=metrik_uji["random_forest"],
        path_output=os.path.join(FOLDER_ML, "grafik_prediksi_vs_kenyataan.png"),
    )
    buat_grafik_perbandingan_model(
        metrik_lr=metrik_uji["linear_regression"],
        metrik_rf=metrik_uji["random_forest"],
        top_fitur=top_fitur,
        path_output=os.path.join(FOLDER_ML, "grafik_perbandingan_model.png"),
    )

    print("\nSelesai! Semua model, metrics.json, dan grafik tersimpan di folder ml/.")


if __name__ == "__main__":
    main()
