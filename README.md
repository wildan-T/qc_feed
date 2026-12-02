# qc_feed (Flutter) - tahap 1: login + daftar data

## Memasang
1. `flutter create --org com.perusahaan --project-name qc_feed .`  (di folder kosong)
2. Timpa `pubspec.yaml` dan seluruh folder `lib/` dengan yang ada di zip ini.
3. `flutter pub get`

## Android (APK) - wajib untuk koneksi ke server pabrik via http
Edit `android/app/src/main/AndroidManifest.xml`:
- tambahkan di dalam `<manifest>` (di atas `<application>`):
  `<uses-permission android:name="android.permission.INTERNET"/>`
- tambahkan atribut pada tag `<application>`:
  `android:usesCleartextTraffic="true"`

## Menjalankan
- Web (dev):  `flutter run -d chrome --web-port 8080`  lalu di layar login klik ikon gerigi, isi `http://localhost:5000`
- APK:        `flutter build apk --release`  (hasil: build/app/outputs/flutter-apk/app-release.apk)
- Web (produksi): `flutter build web` lalu salin isi `build/web` ke folder `wwwroot` API.
