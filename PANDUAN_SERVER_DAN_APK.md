# Panduan Mudah: Install Aplikasi di HP (`.apk`) & Pasang Server Gratis (TANPA Docker Berbayar)

> **Pembaruan Penting:** Hugging Face Spaces sekarang mewajibkan akun berbayar (*Pro*) untuk memakai *Docker*. Sebagai gantinya, kita memakai **Render.com dengan mode Native Python 3 (TANPA Docker & TANPA Kartu Kredit — 100% Gratis Rp0)**, ditambah cadangan Wi-Fi/Hotspot lokal.

---

## 1. Cara Install Aplikasi di HP Android

1. Ambil file **`Financial_Freedom_Planner.apk`** di folder utama `D:\Tugas UAS\`.
2. Kirim file `.apk` tersebut ke HP Android kamu (lewat **WhatsApp**, **Telegram**, **Google Drive**, atau **kabel USB**).
3. Di HP, ketuk file `Financial_Freedom_Planner.apk` → pilih **Instal / Pasang**.
   - Jika muncul peringatan *Google Play Protect* (wajar untuk APK tugas kuliah yang belum didaftarkan ke Play Store), ketuk **"Detail selengkapnya"** → **"Tetap instal"**.
4. Aplikasi **Financial Freedom** siap dibuka di HP kamu!

---

## 2. Pilihan Utama — Server Online 24 Jam Gratis di Render.com (Python 3 Tanpa Docker & Tanpa Kartu Bank)

Render menyediakan paket **Free ($0/bulan)** untuk menjalankan server Python FastAPI langsung dari GitHub tanpa Docker dan tanpa kartu kredit.

### Langkah 1 — Upload Proyek ke GitHub
*(File `.gitignore`, `.python-version`, `requirements.txt`, dan `render.yaml` sudah disiapkan otomatis agar file besar seperti `.apk` dan `app/build` tidak ikut ter-upload).*

Jalankan perintah ini di terminal folder `D:\Tugas UAS` (setelah membuat repository kosong baru di akun GitHub kamu):
```powershell
git init
git add .
git commit -m "Deploy server Financial Freedom Planner"
git branch -M main
git remote add origin https://github.com/USERNAME_KAMU/NAMA_REPO_KAMU.git
git push -u origin main
```
*(Atau upload lewat aplikasi **GitHub Desktop** — jauh lebih mudah tanpa ketik perintah!).*

### Langkah 2 — Nyalakan Server Gratis di Render.com
1. Buka **https://render.com** → klik **Get Started for Free** → masuk dengan akun **GitHub** (*Sign in with GitHub* — tidak perlu isi kartu kredit).
2. Di halaman Dashboard Render, klik tombol **"New +"** di kanan atas → pilih **"Web Service"**.
3. Pilih repository GitHub yang baru kamu upload tadi → klik **Connect**.
4. Isi pengaturannya seperti ini (**JANGAN pilih Docker, pilih Python 3**):
   - **Name:** `financial-freedom-planner-api` (atau nama bebas)
   - **Region:** pilih **Singapore (Southeast Asia)** supaya paling dekat & cepat dari Indonesia
   - **Language / Runtime:** pilih **`Python 3`**
   - **Branch:** `main`
   - **Build Command:**
     ```bash
     pip install -r requirements.txt
     ```
   - **Start Command:**
     ```bash
     uvicorn api.main:app --host 0.0.0.0 --port $PORT
     ```
   - **Instance Type:** pilih **`Free` ($0 / month)**!
5. Klik **"Create Web Service"** di bagian paling bawah.
6. Tunggu sekitar 2–4 menit sampai proses instalasi selesai dan muncul badge hijau **"Live"**.
7. Salin alamat server kamu di bagian atas halaman Render, bentuknya seperti:
   `https://financial-freedom-planner-api.onrender.com`

### Langkah 3 — Hubungkan ke Aplikasi di HP
1. Buka aplikasi **Financial Freedom** di HP Android kamu.
2. Ketuk tombol **`Server`** di pojok kanan atas.
3. Tempel alamat `https://financial-freedom-planner-api.onrender.com` tadi → ketuk **"Simpan & Hubungkan"**.
4. Titik di tombol **`Server`** akan berubah jadi **hijau**, dan aplikasi di HP bisa dipakai dari mana saja dengan kuota internet biasa!
   - *Tips penting Render Gratis:* Kalau server tidak dibuka selama 15 menit, server otomatis "istirahat". Saat pertama kali dibuka lagi, tunggu sekitar **30–50 detik** sampai server bangun, setelah itu klik berikutnya langsung cepat (< 1 detik). Saat mau maju presentasi ke dosen, buka aplikasinya 1 menit sebelum mulai supaya servernya sudah bangun duluan!

---

## 3. Pilihan Cadangan Anti-Gagal Saat Demo Dosen (Hotspot HP + Laptop — Tanpa Internet Luar)

Kalau sinyal internet kampus sedang lambat saat presentasi, pakai cara cadangan ini (100% gratis dan instan):

1. Nyalakan **Hotspot** di HP Android kamu, lalu sambungkan **Wi-Fi Laptop** ke Hotspot HP tersebut.
2. Di Laptop, buka folder `D:\Tugas UAS\` lalu klik 2 kali file **`jalankan_server_lokal.bat`**.
3. Akan muncul alamat IP Laptop kamu di layar hitam, contohnya:
   ```text
   -->  http://192.168.43.128:8000
   ```
4. Buka aplikasi **Financial Freedom** di HP → ketuk tombol **`Server`** di kanan atas → ketik alamat `http://192.168.43.128:8000` tersebut → ketuk **"Simpan & Hubungkan"**.
5. Titik berubah **hijau** dan HP kamu langsung terhubung super cepat ke server di laptop!
