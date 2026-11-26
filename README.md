# IngatIn

Aplikasi Flutter untuk mencatat kegiatan harian dan deadline tugas, lalu mengingatkan sebelum waktunya tiba.

Unduh APK terbaru: <https://github.com/Godzilla129/ingatin/releases/latest/download/IngatIn.apk>

## Fitur

- Kegiatan dengan tanggal dan jam, dikelompokkan jadi terlewat, hari ini, dan mendatang.
- Deadline dengan pengingat 3 hari sebelum, 1 hari sebelum, 2 jam sebelum, dan saat tenggat (bisa dipilih per tugas), dikelompokkan jadi terlewat, hari ini, 7 hari ke depan, dan nanti.
- Prioritas tinggi berbunyi seperti alarm: nada alarm, getar panjang, berulang sampai ditanggapi, dan layar penuh saat HP terkunci. Prioritas lain memakai notifikasi heads-up dengan getar.
- Tombol "Tunda 15 menit" dan "Tandai selesai" langsung dari notifikasi, tanpa membuka aplikasi.
- Geser kartu ke kanan untuk selesai, ke kiri untuk hapus (bisa diurungkan).
- Widget layar utama Android berisi 3 pengingat terdekat yang belum selesai, ikut mode gelap.
- 6 tema warna (Indigo, Pink, Peach, Lavender, Mint, Biru Langit) dengan mode terang, gelap, atau ikut HP. Widget ikut tema.
- Tab "Pengaturan" untuk tema dan untuk mengecek izin notifikasi, alarm tepat waktu, alarm layar penuh, dan penghemat baterai.

## Menjalankan

```bash
flutter pub get
flutter run
flutter test
```

## Merilis versi baru

Rilis dibuat otomatis oleh GitHub Actions (`.github/workflows/release.yml`).

1. Naikkan `version` di `pubspec.yaml`. Angka setelah `+` harus selalu naik, misalnya `1.5.0+2` ke `1.6.0+3`.
2. Tulis catatan rilis di `release-notes/<tag>.md`. Versi `1.6.0` menjadi tag `v1.6`, versi `1.6.1` menjadi `v1.6.1`.
3. Commit dan push ke `main`.

Workflow membuat tag, membangun APK, menandatanganinya dengan kunci rilis, lalu menerbitkannya sebagai `IngatIn.apk` di GitHub Releases. Versi yang sudah punya rilis dilewati, jadi push berikutnya tidak membuat rilis ganda. Butuh dua secret di Settings > Secrets and variables > Actions:

| Secret | Isi |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | File `.jks` kunci rilis dalam bentuk base64 |
| `ANDROID_KEYSTORE_PASSWORD` | Password kunci rilis (alias `ingatin`, password key sama dengan password keystore) |

Tanpa kedua secret itu workflow berhenti, supaya tidak pernah terbit APK yang ditandatangani kunci debug. Untuk build lokal, buat `android/key.properties` (sudah masuk `.gitignore`):

```
storePassword=...
keyPassword=...
keyAlias=ingatin
storeFile=D:/path/ke/ingatin-release.jks
```

## Halaman unduhan

`site/index.html` adalah halaman unduhan statis. Tombolnya selalu mengarah ke APK rilis terbaru, dan versi serta ukuran file diambil dari GitHub API saat halaman dibuka. Halaman ini dipasang di Cloudflare Pages dengan output directory `site`.

## Struktur

| Folder | Isi |
|---|---|
| `lib/models` | `ReminderItem` dan konstanta tipe |
| `lib/services` | SQLite (`db_service`), notifikasi, sinkronisasi widget, status baterai |
| `lib/providers` | State aplikasi (`ReminderProvider`) dan pilihan tema (`ThemeProvider`) |
| `lib/screens` | Tab Hari Ini, Deadline, Pengaturan, dan halaman pengingat yang dibuka dari notifikasi |
| `lib/theme` | Palet 6 tema (`app_palette.dart`) dan `ThemeData` yang dibangun darinya |
| `lib/widgets` | Kartu pengingat, kartu "Berikutnya", form tambah/ubah, komponen bersama |
| `lib/utils` | Teks waktu relatif ("Sisa 25 menit", "Besok 08:00") |
| `android/app/src/main/kotlin/IngatInWidgetProvider.kt` | Widget layar utama Android |

## Catatan teknis

- Database memakai skema versi 2 (kolom `snoozedUntil` dan `reminderAtDue`). Data versi 1 dimigrasikan otomatis.
- Tiap pengingat memakai id notifikasi `id * 10 + offset`: 0 jadwal utama atau saat tenggat, 1 H-3, 2 H-1, 3 dua jam sebelum, 4 tunda.
- Kanal notifikasi Android tidak bisa diubah setelah dibuat. Mengganti bunyi atau getar berarti membuat id kanal baru dan menghapus yang lama (lihat `NotificationService.init`).
- Semua alarm dijadwalkan ulang setiap aplikasi dibuka, jadi pengingat lama ikut memakai pengaturan baru setelah update.
- Palet tema diuji kontrasnya (WCAG AA, minimal 4,5:1) di `test/palette_test.dart`. Tema baru wajib lolos tes itu.
- Widget membaca warna tema dari key `widget_mode` dan `widget_{l|d}_*` yang disimpan `WidgetSyncService.syncTheme`.
- `MainActivity` memakai `showWhenLocked` agar alarm layar penuh tampil di atas layar kunci.
- Widget layar utama dan tombol aksi di notifikasi saat ini baru untuk Android. Di iOS keduanya butuh widget extension dan kategori notifikasi di Xcode.
