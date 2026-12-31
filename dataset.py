"""
Financial Freedom Planner - Pengambil Dataset (DATA ASLI dari Yahoo Finance)

Cara pakai:
    pip install yfinance pandas numpy
    python download_dataset.py

Hasil: folder "dataset/" berisi 5 file CSV
    1. harga_bulanan.csv   -> harga bulanan semua aset (saham, emas, kripto, dll)
    2. dividen.csv         -> riwayat dividen saham Indonesia
    3. makro_bulanan.csv   -> kurs USD/IDR, suku bunga obligasi AS (+ inflasi kalau ada)
    4. dataset_ml.csv      -> tabel siap latih model (fitur + target)
    5. ringkasan_aset.csv  -> perbandingan untung harga saja vs. dengan dividen (compounding)

Opsional: taruh file "inflasi_bulanan.csv" (kolom: tanggal, inflasi_mtm)
di folder yang sama, isinya data dari BPS/BI. Nanti otomatis digabung.
"""
import os
import numpy as np
import pandas as pd
import yfinance as yf

MULAI = "2010-01-01"
FOLDER = "dataset"
GRAM_PER_OUNCE = 31.1035

# kode Yahoo: (nama, kategori, bisa_diinvestasi)
ASET = {
    # --- Saham Indonesia (blue chip, rajin bagi dividen) ---
    "^JKSE":   ("IHSG", "Indeks Saham ID", True),
    "BBCA.JK": ("Bank BCA", "Saham ID", True),
    "BBRI.JK": ("Bank BRI", "Saham ID", True),
    "BMRI.JK": ("Bank Mandiri", "Saham ID", True),
    "BBNI.JK": ("Bank BNI", "Saham ID", True),
    "TLKM.JK": ("Telkom Indonesia", "Saham ID", True),
    "ASII.JK": ("Astra International", "Saham ID", True),
    "UNVR.JK": ("Unilever Indonesia", "Saham ID", True),
    "ICBP.JK": ("Indofood CBP", "Saham ID", True),
    "PTBA.JK": ("Bukit Asam", "Saham ID", True),
    "ADRO.JK": ("Adaro Energy", "Saham ID", True),
    # --- Emas (penjaga nilai) ---
    "GC=F":    ("Emas dunia (USD/oz)", "Emas", True),
    "GLD":     ("ETF Emas SPDR", "Emas", True),
    # --- Instrumen lain ---
    "^GSPC":   ("S&P 500 (saham AS)", "Saham Global", True),
    "BTC-USD": ("Bitcoin", "Kripto", True),
    "TLT":     ("ETF Obligasi AS 20+ th", "Obligasi", True),
    # --- Data makro (bukan untuk diinvestasi, hanya fitur) ---
    "IDR=X":   ("Kurs USD/IDR", "Makro", False),
    "^TNX":    ("Yield obligasi AS 10 th (%)", "Makro", False),
}


def ambil(kode):
    """Unduh data harian satu aset. Hasilnya None kalau gagal."""
    try:
        h = yf.Ticker(kode).history(start=MULAI, auto_adjust=False, actions=True)
    except Exception as e:
        print(f"  [GAGAL] {kode}: {e}")
        return None
    if h is None or h.empty:
        print(f"  [KOSONG] {kode}")
        return None
    h.index = pd.to_datetime(h.index).tz_localize(None).normalize()
    for kolom in ("Dividends", "Volume"):
        if kolom not in h.columns:
            h[kolom] = 0.0
    return h


def jadi_bulanan(h):
    """Ubah data harian jadi bulanan (ambil harga akhir bulan)."""
    g = h.groupby(h.index.to_period("M"))
    m = pd.DataFrame({
        "close": g["Close"].last(),
        "adj_close": g["Adj Close"].last(),
        "volume": g["Volume"].sum(),
        "dividen": g["Dividends"].sum(),
    })
    m = m[m.index < pd.Timestamp.today().to_period("M")]  # buang bulan berjalan (belum lengkap)
    m.index = m.index.to_timestamp(how="end").normalize()
    m.index.name = "tanggal"
    return m


def hitung_rsi(harga, n=14):
    d = harga.diff()
    naik = d.clip(lower=0).rolling(n).mean()
    turun = (-d.clip(upper=0)).rolling(n).mean()
    return 100 - 100 / (1 + naik / turun)


def buat_fitur(m):
    """Fitur yang dipakai model + target (return bulan depan)."""
    p = m["adj_close"]
    r = p.pct_change()
    f = pd.DataFrame(index=m.index)
    f["return_1m"] = r
    f["return_3m"] = p.pct_change(3)
    f["return_12m"] = p.pct_change(12)
    f["rasio_ma3"] = p / p.rolling(3).mean() - 1
    f["rasio_ma12"] = p / p.rolling(12).mean() - 1
    f["volatilitas_6m"] = r.rolling(6).std()
    f["rsi_14"] = hitung_rsi(p)
    f["dividen_12m"] = m["dividen"].rolling(12, min_periods=1).sum()
    f["dividend_yield_12m"] = f["dividen_12m"] / m["close"]
    f["target_return_depan"] = r.shift(-1)
    f["target_naik"] = np.where(f["target_return_depan"].isna(), np.nan,
                                (f["target_return_depan"] > 0).astype(float))
    return f


def ringkas(m):
    """Bandingkan untung harga saja vs. total (dividen dibungakan lagi)."""
    tahun = (len(m) - 1) / 12
    if tahun <= 0:
        return {}
    cagr_harga = (m["close"].iloc[-1] / m["close"].iloc[0]) ** (1 / tahun) - 1
    cagr_total = (m["adj_close"].iloc[-1] / m["adj_close"].iloc[0]) ** (1 / tahun) - 1
    r = m["adj_close"].pct_change()
    dd = (m["adj_close"] / m["adj_close"].cummax() - 1).min()
    return {
        "mulai": m.index[0].date(),
        "akhir": m.index[-1].date(),
        "jumlah_bulan": len(m),
        "cagr_harga_saja": round(cagr_harga, 4),
        "cagr_total_dengan_dividen": round(cagr_total, 4),
        "tambahan_dari_dividen": round(cagr_total - cagr_harga, 4),
        "volatilitas_tahunan": round(r.std() * np.sqrt(12), 4),
        "max_drawdown": round(dd, 4),
    }


def main():
    os.makedirs(FOLDER, exist_ok=True)
    bulanan, dividen_rows = {}, []

    print("Mengunduh data dari Yahoo Finance ...")
    for kode, (nama, kategori, _) in ASET.items():
        print(f"  {kode:10s} {nama}")
        h = ambil(kode)
        if h is None:
            continue
        bulanan[kode] = jadi_bulanan(h)
        if kategori in ("Saham ID", "Indeks Saham ID"):
            d = h[h["Dividends"] > 0]
            for tgl, baris in d.iterrows():
                dividen_rows.append({
                    "tanggal": tgl.date(), "kode": kode, "nama": nama,
                    "dividen_per_saham_rp": float(baris["Dividends"]),
                    "harga_saat_itu_rp": float(baris["Close"]),
                    "yield_saat_itu": float(baris["Dividends"] / baris["Close"]),
                })

    # Emas dalam Rupiah per gram = harga emas (USD/oz) x kurs / 31,1035
    if "GC=F" in bulanan and "IDR=X" in bulanan:
        e = bulanan["GC=F"][["close", "adj_close"]].join(
            bulanan["IDR=X"][["close"]].rename(columns={"close": "kurs"}), how="inner")
        emas = pd.DataFrame({
            "close": e["close"] * e["kurs"] / GRAM_PER_OUNCE,
            "adj_close": e["adj_close"] * e["kurs"] / GRAM_PER_OUNCE,
            "volume": 0.0, "dividen": 0.0,
        }, index=e.index)
        bulanan["EMAS_IDR"] = emas
        ASET["EMAS_IDR"] = ("Emas (Rp per gram)", "Emas", True)

    # 1. harga_bulanan.csv
    potongan = []
    for kode, m in bulanan.items():
        nama, kategori, _ = ASET[kode]
        t = m.reset_index()
        t.insert(1, "kode", kode)
        t.insert(2, "nama", nama)
        t.insert(3, "kategori", kategori)
        potongan.append(t)
    harga = pd.concat(potongan, ignore_index=True)
    harga.to_csv(f"{FOLDER}/harga_bulanan.csv", index=False)

    # 2. dividen.csv
    pd.DataFrame(dividen_rows).sort_values(["kode", "tanggal"]).to_csv(
        f"{FOLDER}/dividen.csv", index=False)

    # 3. makro_bulanan.csv
    makro = pd.DataFrame(index=sorted(set().union(*[m.index for m in bulanan.values()])))
    makro.index.name = "tanggal"
    if "IDR=X" in bulanan:
        makro["kurs_usdidr"] = bulanan["IDR=X"]["close"]
        makro["kurs_return_1m"] = makro["kurs_usdidr"].pct_change()
    if "^TNX" in bulanan:
        makro["yield_obligasi_as_10th"] = bulanan["^TNX"]["close"]
    if os.path.exists("inflasi_bulanan.csv"):
        inf = pd.read_csv("inflasi_bulanan.csv")
        inf["tanggal"] = pd.to_datetime(inf["tanggal"]).dt.to_period("M").dt.to_timestamp(how="end").dt.normalize()
        makro = makro.join(inf.set_index("tanggal")[["inflasi_mtm"]], how="left")
        print("  inflasi_bulanan.csv ikut digabung.")
    makro.reset_index().to_csv(f"{FOLDER}/makro_bulanan.csv", index=False)

    # 4. dataset_ml.csv (hanya aset yang bisa diinvestasi)
    fitur_semua = []
    for kode, m in bulanan.items():
        nama, kategori, bisa = ASET[kode]
        if not bisa:
            continue
        f = buat_fitur(m)
        f.insert(0, "kode", kode)
        f.insert(1, "kategori", kategori)
        fitur_semua.append(f.reset_index())
    ml = pd.concat(fitur_semua, ignore_index=True)
    ml = ml.merge(makro.reset_index(), on="tanggal", how="left")
    ml = ml.dropna(subset=["return_12m", "volatilitas_6m", "rsi_14"])  # buang baris awal yang belum punya fitur
    ml.to_csv(f"{FOLDER}/dataset_ml.csv", index=False)

    # 5. ringkasan_aset.csv
    baris = []
    for kode, m in bulanan.items():
        nama, kategori, bisa = ASET[kode]
        if not bisa:
            continue
        baris.append({"kode": kode, "nama": nama, "kategori": kategori, **ringkas(m)})
    pd.DataFrame(baris).to_csv(f"{FOLDER}/ringkasan_aset.csv", index=False)

    print(f"\nSelesai. {len(harga)} baris harga, {len(dividen_rows)} baris dividen, "
          f"{len(ml)} baris dataset ML.")
    print(f"File ada di folder: {os.path.abspath(FOLDER)}")


if __name__ == "__main__":
    main()