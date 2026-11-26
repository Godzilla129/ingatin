# IngatIn

Aplikasi Flutter untuk mencatat kegiatan harian dan deadline tugas, lalu mengirim notifikasi sebelum waktunya tiba.

## Fitur

- Kegiatan dengan tanggal dan jam. Tab "Hari Ini" mengelompokkan kegiatan yang terlewat dari hari sebelumnya, hari ini, dan mendatang.
- Deadline dengan pengingat 3 hari sebelum, 1 hari sebelum, 2 jam sebelum, dan saat tenggat (bisa dipilih per tugas).
- Tombol "Tunda 15 menit" dan "Tandai selesai" langsung dari notifikasi, tanpa membuka aplikasi.
- Prioritas tinggi memakai kanal notifikasi berbunyi seperti alarm; prioritas sedang dan rendah memakai kanal biasa.
- Widget layar utama Android berisi 4 pengingat terdekat yang belum selesai.
- Tab "Status" untuk mengecek izin notifikasi, izin alarm tepat waktu, dan penghemat baterai.

## Menjalankan

```bash
flutter pub get
flutter run
flutter test
```

## Struktur

| Folder | Isi |
|---|---|
| `lib/models` | `ReminderItem` dan konstanta tipe |
| `lib/services` | SQLite (`db_service`), notifikasi, sinkronisasi widget, status baterai |
| `lib/providers` | State aplikasi (`ReminderProvider`) dan tema |
| `lib/screens` | Tab Hari Ini, Deadline, Status |
| `lib/widgets` | Kartu pengingat, form tambah/ubah, komponen bersama |
| `android/app/src/main/kotlin/IngatInWidgetProvider.kt` | Widget layar utama Android |

## Catatan teknis

- Database memakai skema versi 2 (kolom `snoozedUntil` dan `reminderAtDue`). Data versi 1 dimigrasikan otomatis saat aplikasi dibuka.
- Tiap pengingat memakai id notifikasi `id * 10 + offset`: 0 jadwal utama atau saat tenggat, 1 H-3, 2 H-1, 3 dua jam sebelum, 4 tunda.
- Semua alarm dijadwalkan ulang setiap aplikasi dibuka, jadi pengingat lama ikut diperbarui setelah update.
- Widget layar utama dan tombol aksi di notifikasi saat ini baru untuk Android. Di iOS keduanya butuh widget extension dan kategori notifikasi di Xcode.
