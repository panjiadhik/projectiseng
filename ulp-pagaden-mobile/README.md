# Aplikasi Mobile Android & Apple (iOS) — PLN III 09 ULP Pagaden 2026

Proyek native cross-platform **Flutter** untuk **Android (`.apk`/`.aab`)** dan **Apple iOS / iPadOS (`.ipa`)** dengan tema **Glassmorphism & Aurora Gradient** dan lambang resmi **Danantara Indonesia & PLN**.

## Fitur Lengkap
- **Kebijakan Akses**: Data numerik 7 sheet utama bersifat **Read-Only** (update hanya via Google Sheets / sistem lanjutan), sementara **3 Kolom Evaluasi Kinerja** (*Support UP3 Purwakarta*, *Lesson Learn*, *Strategi Tindak Lanjut*) dapat diedit langsung dari aplikasi per kinerja dan tersimpan otomatis.
- **Tab Ringkasan**:
  - **Executive Spotlight Card** (`Kinerja` | `Growth` | `Antrean`)
  - **4 Kartu KPI Utama** & **3 Kartu Growth vs Target 2026**
  - **Monitoring Daftar Tunggu** (`1 Phasa`, `6.600–197.000 VA`, `>197.000 VA`) dengan filter & pencarian
  - **ANEV PLG AMR (373 Pelanggan)** + **AI Gemini Insight** + **6 Daftar Top 20** (`kWh 2026`, `Jam Nyala 2026`, `kWh YoY`, `Rata² JN YoY`, `kWh MoM`, `JN MoM`) + **3 Daftar Anomali** (`Flat`, `< 40 JN`, `40–100 JN`) dengan rumus normalisasi PLN ($\text{kWh} / \text{kVA}$).
- **Tab Total kWh, Total VA (MVA/kVA/VA), & Penambahan Jumlah Pelanggan**: KPI, tren bulanan, dan editor **3 Kolom Evaluasi Kinerja**.
- **Format Chat WhatsApp**: 1 klik salin atau langsung kirim via `wa.me` (Android & iPhone).
- **Offline-Ready + Live Realtime Sync**: Sudah membawa snapshot live di dalam aplikasi dan siap dihubungkan ke Google Apps Script Web App URL (`Code.gs`) di tab **Sync**.

---

## Cara Build `.apk` (Android) & `.ipa` (Apple iOS)

### Opsi A — Otomatis via GitHub Actions (Tanpa Perlu Install Flutter / Tanpa Mac!)
1. Upload folder `ulp-pagaden-mobile` ke repository GitHub Anda.
2. Buka tab **Actions** → pilih workflow **Build Android APK & Apple iOS App** → klik **Run workflow**.
3. Setelah selesai (~4 menit), unduh langsung hasil build dari bagian **Artifacts**:
   - `ULP-Pagaden-2026-Android-APK` (`app-release.apk` — langsung bisa di-install di HP Android)
   - `ULP-Pagaden-2026-Apple-iOS` (`ULP-Pagaden-2026-iOS-Unsigned.ipa` — siap ditandatangani via Xcode / AltStore / Apple Developer Enterprise)

### Opsi B — Build Lokal (Jika Flutter SDK sudah terpasang)
```bash
cd ulp-pagaden-mobile
flutter create --org id.pln --project-name ulp_pagaden_monitoring --platforms=android,ios .
flutter pub get

# Build Android APK
flutter build apk --release

# Build Apple iOS (khusus macOS dengan Xcode)
flutter build ipa
```
