# Dashboard Analisis & Presentasi Keuangan BUMDes Pundung Wangi (Flutter Windows .EXE)

Aplikasi Flutter Desktop Windows (`.exe`) yang siap di-upload ke GitHub dan di-build otomatis menggunakan GitHub Actions.

## Fitur Utama
- **Impor Backup JSON** (mendukung format `booksCatalog` + `booksData` v5.22-patched maupun format array `coa` + `jurnal`).
- **Mode Baca-Saja (Offline)** dengan data contoh bawaan.
- **4 Indikator Kondisi Keuangan** di Ringkasan Eksekutif:
  1. **Neraca** (`Seimbang` / `Selisih`)
  2. **Kewajiban belum lunas** (`Perlu perhatian` / `Nihil / Lunas`)
  3. **Pemeriksaan piutang** (`Perlu verifikasi` / `Nihil` + deteksi piutang negatif)
  4. **Kelengkapan periode** (`Lengkap (12 bln)` / `X bln aktif` / `Kosong`)
- **Grafik Tren Pendapatan vs Beban per Bulan** (`fl_chart`).
- **Laba Rugi, Neraca, Rasio Keuangan, Audit & Jurnal** dengan dialog telusur bukti asli (BKM/BKK/BM).
- **Mode Presentasi Musdes** layar penuh.

## Cara Upload ke GitHub & Download .EXE
1. Ekstrak folder `dashboard_bumdes_flutter`.
2. Buat repository baru di GitHub, lalu upload seluruh isi folder ini (termasuk folder `.github/workflows/build.yml`).
3. Buka tab **Actions** di GitHub, tunggu proses `Build Flutter Windows EXE` selesai.
4. Download artifact **`dashboard-bumdes-windows-exe`**, ekstrak, lalu jalankan file `.exe` di dalamnya.
