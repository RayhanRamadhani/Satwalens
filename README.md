# SatwaLens

Aplikasi Flutter untuk mengenali satwa dari kamera langsung atau foto. Deteksi
objek di perangkat memakai ML Kit, sedangkan klasifikasi hewan dilakukan oleh
backend FastAPI (`POST /predict`).

## Alur aplikasi

1. Splash / auth gate membaca JWT dari `flutter_secure_storage`.
2. Jika belum login, pengguna membuka halaman login atau register.
3. Setelah login, token dipasang otomatis sebagai
   `Authorization: Bearer <token>` pada setiap request.
4. Pengguna mengatur domain server di halaman Pengaturan (tanpa API key).
5. Scan kamera/foto mengirim gambar ke `/predict`; hasil `yakin` otomatis
   dicatat sebagai riwayat oleh backend.
6. Bookmark dan riwayat scan dibaca dari `/bookmarks` dan `/history`.

## Dependensi

```bash
flutter pub get
```

Dependensi utama: `camera`, `image_picker`, `image`, `dio`,
`flutter_secure_storage`, `google_mlkit_object_detection`, `flutter_bloc`,
`bloc_concurrency`, `equatable`, `get_it`, dan `flutter_tts`.

## Konfigurasi

### Domain server

Domain diatur dari dalam aplikasi, bukan hardcoded. Nilai dinormalisasi:

- `contoh.com` → `https://contoh.com`
- `https://contoh.com/docs/` → `https://contoh.com`
- `http://` hanya diizinkan untuk `localhost`, `10.0.2.2`, `127.0.0.1`, dan
  `192.168.*` (untuk pengembangan lokal).

### Android

- `minSdk = 23` (dibutuhkan `flutter_secure_storage`).
- `AndroidManifest.xml` memuat izin `CAMERA` dan `INTERNET`.
- `usesCleartextTraffic="true"` disiapkan untuk server lokal HTTP.

### iOS

Tambahkan `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription` di
`Info.plist`, lalu sesuaikan `platform :ios` dengan kebutuhan ML Kit.

## Menjalankan

```bash
flutter run
```

Pastikan backend dapat diakses dari perangkat. Untuk emulator Android, domain
lokal biasanya `http://10.0.2.2:8000`.

## Pengujian

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Test mencakup normalisasi domain, penyuntikan Bearer token, pemetaan error
401, parsing `/predict`, dedupe hasil, dan alur login/register.

## Catatan

- Jangan menyimpan password, token di log, atau kredensial hardcoded.
- `x-api-key` sudah tidak dipakai di aplikasi maupun dokumentasi API.
- Format response `/predict` tidak berubah.
