# Financial Freedom Planner

Aplikasi perencana **bebas finansial** (*financial freedom*) berbasis **Optimasi Portofolio Markowitz**, **Simulasi Monte Carlo**, **Compounding Dividen**, dan **Machine Learning** — dilengkapi backend **FastAPI (Python)** dan aplikasi mobile **Flutter (Android)**.

Proyek ini membantu menghitung:
- Pembagian aset terbaik sesuai profil risiko (**Aman**, **Sedang**, atau **Berani**).
- Peluang sukses mencapai target bebas finansial lewat **5.000 simulasi Monte Carlo**.
- Nilai **daya beli riil** setelah memperhitungkan **inflasi**.
- Dampak **reinvestasi dividen** (*compounding*) dari tahun ke tahun.
- Prediksi *return* bulanan 17 aset menggunakan model Machine Learning.

---

## Tampilan Aplikasi

| 1. Umur | 2. Uang | 3. Impian | 4. Karakter | 5. Hasil Simulasi |
| :---: | :---: | :---: | :---: | :---: |
| <img src="screenshots/01_langkah_umur.jpg" width="180" alt="Langkah 1 Umur" /> | <img src="screenshots/02_langkah_uang.jpg" width="180" alt="Langkah 2 Uang" /> | <img src="screenshots/03_langkah_impian.jpg" width="180" alt="Langkah 3 Impian" /> | <img src="screenshots/04_langkah_karakter.jpg" width="180" alt="Langkah 4 Karakter" /> | <img src="screenshots/05_hasil_simulasi.jpg" width="180" alt="Hasil Simulasi" /> |

---

## Fitur Utama

- **Optimasi Portofolio Markowitz** — Menghitung bobot aset optimal untuk profil risiko `aman`, `sedang`, dan `berani`.
- **Simulasi Monte Carlo & Inflasi** — Menguji ribuan skenario pergerakan pasar untuk melihat peluang tercapainya target (baik target *jumlah uang* maupun *penghasilan pasif* bulanan), sekaligus menyesuaikan nilai akhir dengan inflasi tahunan.
- **Compounding Dividen** — Membandingkan pertumbuhan kekayaan saat dividen diputar ulang vs tidak diputar ulang.
- **Saran Setoran Otomatis** — Jika peluang sukses masih di bawah 70%, API otomatis menyarankan besaran setoran bulanan tambahan agar peluang tercapai lebih tinggi.
- **Panduan Keuangan Praktis** — Termasuk pengingat dana darurat, peringatan kemampuan menabung, dan strategi mulai dari nominal kecil (`< Rp1 juta`).
- **Evaluasi & Prediksi ML** — Perbandingan model *Linear Regression* dan *Random Forest* untuk memprediksi *return* bulan depan menggunakan pembagian data kronologis (tanpa *data leakage*).
- **Aplikasi Mobile Flutter** — Tampilan modern dengan grafik interaktif, mendukung koneksi ke server lokal/online (`Render.com`) serta memiliki *fallback* data lokal di dalam aplikasi.

---

## Teknologi yang Digunakan

| Bagian | Teknologi |
| :--- | :--- |
| **Backend API** | Python 3.13, FastAPI, Uvicorn, Pydantic |
| **Optimasi & Simulasi** | NumPy, Pandas, SciPy |
| **Machine Learning** | Scikit-learn, Joblib |
| **Aplikasi Mobile** | Flutter (Dart 3), `http` |
| **Deployment** | Render.com (Native Python 3) / Docker |

---

## Struktur Proyek

```text
FinancialFreedomPlanner/
├── api/
│   ├── main.py              # Backend REST API (FastAPI)
│   └── test_api.py          # Pengujian endpoint API
├── app/                     # Source code aplikasi mobile Flutter
│   ├── lib/
│   │   ├── screens/         # Halaman Rencana, Hasil, dan Prediksi ML
│   │   ├── services/        # Koneksi API & mesin lokal (offline fallback)
│   │   ├── widgets/         # Komponen UI & grafik
│   │   └── utils/           # Format Rupiah
│   └── pubspec.yaml
├── dataset/                 # Dataset historis bulanan (harga, dividen, makro, dataset ML)
├── engine/
│   ├── markowitz.py         # Mesin optimasi portofolio Markowitz
│   ├── simulator.py         # Simulasi Monte Carlo & compounding dividen
│   ├── uji_simulasi.py      # Skrip pengujian simulasi
│   └── grafik_*.png         # Grafik hasil alokasi & simulasi
├── ml/
│   ├── train_model.py       # Skrip pelatihan & evaluasi model ML
│   ├── metrics.json         # Metrik evaluasi model & prediksi terbaru
│   ├── model_*.joblib       # Model ML terlatih
│   └── grafik_*.png         # Grafik perbandingan & prediksi model
├── dataset.py               # Skrip pengumpulan/pembentukan dataset
├── screenshots/             # Tangkapan layar tampilan aplikasi mobile
├── jalankan_server_lokal.bat # Shortcut menjalankan server di Windows (Hotspot/LAN)
├── requirements.txt         # Daftar dependensi Python
├── render.yaml              # Konfigurasi deploy gratis ke Render.com
├── Dockerfile               # Konfigurasi Docker (opsional)
└── PANDUAN_SERVER_DAN_APK.md # Panduan lengkap install APK & deploy server
```

---

## Ringkasan Model Machine Learning

Dataset mencakup **17 aset** (Saham Indonesia, Indeks `^JKSE`, Saham Global `^GSPC`, Obligasi `TLT`, Emas, dan Kripto `BTC-USD`) dengan pembagian waktu **kronologis tanpa acak** untuk mencegah kebocoran waktu:
- **Data Latih (80%):** `2011-03-31` s/d `2023-08-31` (150 bulan, 2.494 baris)
- **Data Uji (20%):** `2023-09-30` s/d `2026-10-31` (38 bulan, 646 baris)

| Model | MAE (Uji) | RMSE (Uji) | Akurasi Arah (Uji) |
| :--- | :---: | :---: | :---: |
| **Random Forest** *(terbaik)* | `0.06355` | `0.086563` | `52.94%` |
| Linear Regression | `0.066165` | `0.091802` | `56.35%` |

> Model terbaik dipilih berdasarkan **RMSE terkecil pada data uji kronologis** (`ml/model_terbaik.joblib`).

### Visualisasi Hasil

| Alokasi Portofolio per Profil | Simulasi Pertumbuhan (Contoh Rp1 Miliar) |
| :---: | :---: |
| ![Alokasi Profil](engine/grafik_alokasi_profil.png) | ![Simulasi 1 Miliar](engine/grafik_simulasi_1miliar.png) |

| Perbandingan Model ML | Prediksi vs Kenyataan |
| :---: | :---: |
| ![Perbandingan Model](ml/grafik_perbandingan_model.png) | ![Prediksi vs Kenyataan](ml/grafik_prediksi_vs_kenyataan.png) |

---

## Cara Menjalankan di Komputer Lokal

### 1. Jalankan Backend API (FastAPI)

Pastikan Python **3.13** (atau versi kompatibel) sudah terpasang.

```bash
# Install dependensi Python
pip install -r requirements.txt

# Jalankan server lokal
uvicorn api.main:app --host 0.0.0.0 --port 8000 --reload
```

> **Khusus Windows:** Kamu juga bisa cukup klik dua kali file `jalankan_server_lokal.bat` untuk langsung menyalakan server lokal (cocok saat demo memakai Hotspot HP).

Setelah server berjalan, buka dokumentasi interaktif Swagger UI di browser:
- `http://127.0.0.1:8000/docs`

### 2. Jalankan Aplikasi Mobile (Flutter)

```bash
cd app
flutter pub get
flutter run
```

Untuk menghubungkan aplikasi Android (`.apk`) ke server online gratis di **Render.com** atau via **Hotspot lokal**, ikuti panduan langkah demi langkah di [PANDUAN_SERVER_DAN_APK.md](PANDUAN_SERVER_DAN_APK.md).

---

## Daftar Endpoint API

| Method | Endpoint | Fungsi |
| :---: | :--- | :--- |
| `GET` | `/` | Mengecek status server API |
| `GET` | `/evaluasi` | Mengambil metrik evaluasi model ML (`ml/metrics.json`) |
| `POST` | `/rekomendasi` | Menghitung alokasi aset, simulasi Monte Carlo, inflasi, proyeksi tahunan, dan saran setoran |

Contoh body request untuk `POST /rekomendasi`:

```json
{
  "umur": 22,
  "umur_target": 40,
  "penghasilan_per_bulan": 8000000,
  "pengeluaran_per_bulan": 4500000,
  "jenis_target": "penghasilan_pasif",
  "nilai_target": 5000000,
  "modal_awal": 10000000,
  "profil_risiko": "sedang",
  "reinvestasi_dividen": true,
  "inflasi_tahunan_persen": 3.5,
  "jumlah_simulasi": 5000
}
```

---

## Melatih Ulang Model ML (Opsional)

Jika kamu ingin menjalankan ulang proses pelatihan model dan memperbarui `ml/metrics.json`:

```bash
python ml/train_model.py
```

---

## Catatan Penting

- File besar seperti `*.apk` dan hasil build Flutter (`app/build/`) sudah otomatis diabaikan oleh `.gitignore` agar upload ke GitHub tetap ringan.
- Proyek ini dibuat untuk **keperluan edukasi dan simulasi perencanaan keuangan**, bukan merupakan saran investasi resmi.
