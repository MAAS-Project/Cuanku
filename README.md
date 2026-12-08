# CuanKu — Aplikasi Pencatat Keuangan (Android)

Aplikasi Android (Flutter) untuk mencatat pengeluaran & pemasukan, cocok untuk uang saku harian maupun kiriman bulanan. Semua data tersimpan di HP pengguna (offline) dan bisa di-backup.

## Fitur

| Fitur | Keterangan |
|---|---|
| Beranda | Total saldo, pemasukan/pengeluaran periode ini, ringkasan **hari ini** + batas jajan harian, perkiraan "saldo cukup berapa hari lagi", grafik 7 hari, pengingat |
| Catat transaksi | Pengeluaran, pemasukan, **transfer antar dompet**, nominal cepat, tanggal & jam, catatan, "Simpan & Lagi" |
| Dompet | Tunai, DANA, ShopeePay, GoPay, OVO, bank, dll. Saldo otomatis, penyesuaian saldo, arsip |
| Kategori | 44 kategori pengeluaran + 16 pemasukan (uang saku, part-time, hadiah lomba, beasiswa, freelance, dll.), bisa ditambah/diubah, 60+ ikon & 18 warna |
| Riwayat | Dikelompokkan per hari, pencarian, filter jenis/dompet/kategori, geser untuk hapus |
| Statistik | Per hari/minggu/bulan/tahun, grafik batang arus kas, donat per kategori, per dompet, perbandingan dengan periode lalu, insight (kategori paling boros, hari paling boros, dll.) |
| Anggaran | Harian/mingguan/bulanan per kategori atau total, peringatan saat 80% dan saat terlewati, saran "aman dipakai per hari" |
| Target tabungan | Target + tenggat, saran nabung per hari/bulan, riwayat setor/ambil |
| Transaksi rutin & tagihan | Harian/mingguan/bulanan/tahunan. Mode **Otomatis** (misal uang saku harian) atau **Pengingat** (misal bayar kos) |
| Utang & piutang | Cicilan, jatuh tempo, pengingat, opsi ikut tercatat ke dompet |
| Patungan (split bill) | Bagi rata/manual, tandai yang sudah bayar, bagikan rincian ke WhatsApp |
| Keamanan | PIN 4 digit (terkunci lagi setelah 30 detik di background), sembunyikan saldo |
| Data | Backup & pulihkan (file .json), ekspor CSV untuk Excel/Google Sheets, atur tanggal mulai periode bulanan |

---

## Cara mendapatkan APK (tanpa install apa pun di laptop)

APK dibuat otomatis oleh GitHub Actions (gratis).

1. Buat akun di https://github.com (kalau belum punya).
2. Klik **+** → **New repository**. Beri nama `cuanku`, pilih **Private** atau **Public**, lalu klik **Create repository**.
3. Di halaman repo baru, klik **uploading an existing file**. Ekstrak `CuanKu-source.zip`, lalu seret **semua isi folder `cuanku`** (folder `lib`, `test`, `branding`, `.github`, `pubspec.yaml`, dll.) ke halaman itu, kemudian klik **Commit changes**.
   - Folder `.github` kadang tersembunyi. Pastikan ikut terunggah. Kalau tidak terlihat, buat file baru lewat **Add file → Create new file** dengan nama `.github/workflows/build-apk.yml`, lalu tempel isi file tersebut.
4. Buka tab **Actions**. Proses **Build APK CuanKu** akan berjalan otomatis (sekitar 5–10 menit). Kalau belum berjalan, klik workflow tersebut lalu klik **Run workflow**.
5. Setelah muncul centang hijau ✅, klik proses tersebut lalu unduh **CuanKu-APK** di bagian **Artifacts**. Isinya file zip berisi `CuanKu.apk`.
6. Kirim `CuanKu.apk` ke HP, buka file tersebut, lalu izinkan **Instal dari sumber tidak dikenal**. Selesai.

Kalau prosesnya gagal (tanda ❌), buka log langkah yang merah, salin pesan errornya, lalu tanyakan ke Claude untuk diperbaiki.

## Cara build di laptop sendiri (opsional)

1. Install [Flutter](https://docs.flutter.dev/get-started/install) dan Android Studio.
2. Buka terminal di folder `cuanku`, lalu jalankan:
   ```
   flutter create . --platforms=android --org com.cuanku --project-name cuanku
   flutter pub get
   flutter run                 # coba langsung di HP (aktifkan USB debugging)
   flutter build apk --release # hasilnya di build/app/outputs/flutter-apk/
   ```
3. Untuk ikon & nama aplikasi: salin isi `branding/android/res/` ke `android/app/src/main/res/`, lalu ubah `android:label` di `android/app/src/main/AndroidManifest.xml` menjadi `CuanKu`.

## Kalau mau dipublikasikan ke Play Store

- Buat akun Google Play Console (biaya pendaftaran sekali bayar).
- Ganti `--org com.cuanku` dengan ID unik milikmu, misalnya `com.namakamu.cuanku`. ID ini tidak bisa diganti setelah terbit.
- Buat keystore untuk menandatangani aplikasi, lalu build dengan `flutter build appbundle` (file .aab). Panduannya ada di https://docs.flutter.dev/deployment/android
- Siapkan **kebijakan privasi**. Poin penting: aplikasi ini tidak mengirim data ke internet; semua data tersimpan di HP pengguna.
- Ikon 512×512 untuk Play Store tersedia di `branding/icon_playstore_512.png`.

## Struktur kode

```
lib/
  main.dart            # tema, navigasi bawah, kunci PIN, perkenalan
  models.dart          # model data (dompet, kategori, transaksi, anggaran, dll.)
  store.dart           # penyimpanan lokal (JSON) & semua logika
  defaults.dart        # kategori & pilihan dompet bawaan
  utils.dart           # warna, format Rupiah, tanggal Indonesia, ikon
  widgets/common.dart  # komponen UI, grafik donat & batang
  screens/             # semua layar
```

Paket yang dipakai: provider, path_provider, share_plus, file_picker, crypto.
