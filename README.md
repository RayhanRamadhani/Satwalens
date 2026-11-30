# SatwaLens: kerangka deteksi + klasifikasi hewan

Alur: kamera → ML Kit (kotak + trackingId) → stabil ±0,5 dtk → crop → MobileNetV3 TFLite → ambang 0,75 → label + jenis makanan.
Semua berjalan di perangkat, belum butuh backend. **Kode ini belum dikompilasi/diuji di mesin saya**, jadi siap-siap perbaikan kecil di run pertama.

## 1. Buat proyek dan pasang dependensi
```bash
flutter create --org id.ac.polindra satwalens
cd satwalens
flutter pub add camera image_picker image tflite_flutter \
  google_mlkit_object_detection google_mlkit_commons \
  flutter_bloc bloc_concurrency equatable get_it
```
Kode ditulis untuk `image` 4.x, `tflite_flutter` 0.11+, dan `google_mlkit_*` terbaru. Kalau ada signature yang beda, kabari error-nya.

## 2. Salin file
Timpa `lib/` dan `test/` dengan isi zip ini, salin `assets/animals.json`, lalu taruh:
- `assets/models/animal_classifier.tflite`
- `assets/models/labels.txt` (satu label per baris, urutan sama dengan kelas model)

`pubspec.yaml`:
```yaml
flutter:
  assets:
    - assets/animals.json
    - assets/models/
```

## 3. Konfigurasi platform
**Android**
- `android/app/build.gradle(.kts)`: `minSdk = 21` (naikkan ke 23 bila ML Kit protes).
- Agar model tidak dikompres: `aaptOptions { noCompress 'tflite' }` (Groovy) atau `androidResources { noCompress += "tflite" }` (Kotlin DSL).
- `AndroidManifest.xml`: `<uses-permission android:name="android.permission.CAMERA"/>`.

**iOS** (uji di perangkat asli, ML Kit tidak jalan di simulator arm64)
- `Info.plist`: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`.
- `Podfile`: `platform :ios, '15.5'` (ikuti README google_mlkit).

## 4. Urutan testing
1. `flutter run` di HP asli, lihat log `[SatwaLens] input shape=... type=...`. Harus `[1,224,224,3]` float32 dan jumlah label = jumlah output. Kalau tidak, aplikasi menampilkan pesan error yang jelas.
2. **Scan Foto** dulu: pilih foto hewan dari galeri. Kotak + label harus muncul.
3. **Kamera Langsung**: arahkan ke hewan (layar HP/gambar cetak juga boleh). Pojok kiri atas menampilkan ms/frame.
4. Ketuk kotak yang sudah berlabel untuk membuka kartu info (placeholder).

## 5. Kalau hasilnya aneh
| Gejala | Penyebab umum |
|---|---|
| Kotak bergeser/terputar di live | rotasi: cek `sensorOrientation`, aplikasi harus terkunci portrait |
| Semua "Tidak dikenali" atau salah terus | `AppConfig.inputScale` tidak sama dengan preprocessing di notebook (coba `zeroToOne`) |
| Error "Jumlah label != output" | `labels.txt` tidak sesuai model |
| Error tipe input | model int8 penuh; ekspor ulang float32/dynamic range |
| Kotak muncul di benda non-hewan | wajar: ML Kit mendeteksi objek apa saja; penyaringnya ambang 0,75 |
| Label tampil mentah (tanpa nama Indonesia) | kunci label tidak ada di `animals.json` |
| Frame lambat | turunkan resolusi, atau pindahkan inferensi ke isolate (TODO) |

## 6. Belum ada (tahap berikutnya)
Kartu info lengkap (`animal_details`), TTS (`flutter_tts`), Koleksi (`sqflite`), Jelajah + hewan mirip, backend FastAPI, inferensi di isolate.
Isi `animals.json` (terutama ayam, anjing, tupai) hanya placeholder, sesuaikan dengan buku IPA rujukanmu.
