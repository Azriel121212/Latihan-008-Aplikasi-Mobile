# Latihan Firebase Mobile (Flutter)

Repositori ini berisi proyek latihan integrasi aplikasi mobile Flutter dengan layanan **Firebase Authentication** (Email dan Password), **Firebase Cloud Messaging (FCM)** untuk *push notification*, **Cloud Firestore** untuk sinkronisasi token perangkat secara otomatis, serta **Backend PHP** untuk pengiriman notifikasi melalui FCM HTTP v1 API.

## Identitas Mahasiswa
- **Nama:** Chaerul Azriel Ardiansyah
- **NIM:** 1124160129
- **Kelas:** TI24PSE1
- **Program Studi:** Teknik Informatika (Software Engineering)
- **Institusi:** Institut Teknologi dan Bisnis Bina Sarana Global (Global Institute)

## Fitur Utama
- **SplashScreen & Autentikasi Firebase:** Tampilan pembuka diikuti login Email/Password yang terhubung ke Firebase Authentication.
- **AuthWrapper:** Pemantauan status login secara *real-time* menggunakan `StreamBuilder` (`authStateChanges`) untuk navigasi otomatis antara halaman Login dan Dashboard.
- **Dashboard Pengguna:** Menampilkan informasi akun aktif (UID, Nama, Email, status verifikasi, waktu login terakhir) serta fitur Logout.
- **Push Notification (FCM):** Menerima notifikasi pada kondisi *foreground*, *background*, maupun *terminated* menggunakan `firebase_messaging` dan `flutter_local_notifications`, lengkap dengan navigasi ke halaman detail saat notifikasi diketuk.
- **Manajemen Token & Topic (`FcmTokenCard`):** Menampilkan FCM Token perangkat beserta tombol salin dan tombol *toggle* untuk **Subscribe / Unsubscribe** topic `kelas`.
- **Sinkronisasi Token ke Cloud Firestore:** Menyimpan dan memperbarui data pengguna (`displayName`, `email`, `fcmToken`, `updatedAt`) secara otomatis ke koleksi `users/{uid}` saat login maupun ketika token diperbarui (`onTokenRefresh`).
- **Backend Pengirim Notifikasi (PHP):** Antarmuka web lokal di folder `backend/php` untuk mengirim notifikasi personal (via token) maupun siaran (via topic) ke FCM HTTP v1 API menggunakan *Service Account*.

## Langkah Singkat Integrasi Firebase
1. Aktifkan layanan **Authentication (Email/Password)** dan **Cloud Firestore** pada Firebase Console.
2. Instal Firebase CLI dan FlutterFire CLI, lalu hubungkan proyek Flutter dengan proyek Firebase:
   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project=flutter-projectse1-cbcaf
   ```
3. Tambahkan dependensi Firebase dan notifikasi lokal pada proyek Flutter:
   ```bash
   flutter pub add firebase_core firebase_auth firebase_messaging flutter_local_notifications cloud_firestore
   ```
4. Inisialisasi Firebase, `FirebaseMessaging.onBackgroundMessage`, dan `NotificationService.init()` di dalam fungsi `main()` pada berkas `lib/main.dart`.
5. Terapkan sinkronisasi FCM Token ke koleksi `users/{uid}` di Firestore pada `UserInfoScreen`, serta atur *Security Rules* Firestore agar pengguna yang terautentikasi diizinkan membaca dan menulis data.
6. Unduh berkas *Service Account* JSON dari **Project Settings > Service accounts** dan simpan sebagai `backend/php/service-account.json` (tidak ikut di-commit ke Git demi keamanan).

## Daftar Tugas dan Progres Pengerjaan
| No | Deskripsi Tugas | Status |
| :---: | :--- | :---: |
| 1 | Konfigurasi Firebase CLI, FlutterFire, `firebase_core`, dan `firebase_auth` | Selesai |
| 2 | Pembuatan `SplashScreen`, `LoginPage`, `AuthWrapper`, dan `UserInfoScreen` | Selesai |
| 3 | Integrasi FCM (`NotificationService`) untuk penanganan notifikasi *foreground*, *background*, dan *terminated* | Selesai |
| 4 | Penambahan `FcmTokenCard` (salin token & tombol *toggle* subscribe/unsubscribe topic `kelas`) | Selesai |
| 5 | Pembuatan backend PHP (`backend/php`) untuk kirim notifikasi via FCM HTTP v1 API | Selesai |
| 6 | Integrasi Cloud Firestore untuk menyimpan dan sinkronisasi FCM Token otomatis ke `users/{uid}` | Selesai |
| 7 | Penyusunan dan pembaruan dokumentasi proyek pada berkas `README.md` | Selesai |

## Cara Menjalankan Proyek

### 1. Aplikasi Flutter
1. Pastikan seluruh dependensi sudah terpasang:
   ```bash
   flutter pub get
   ```
2. Jalankan aplikasi pada perangkat Android atau emulator:
   ```bash
   flutter run
   ```

### 2. Backend Pengirim Notifikasi (PHP)
1. Pastikan berkas kredensial `service-account.json` sudah berada di dalam folder `backend/php/`.
2. Jalankan server lokal PHP dari root proyek:
   ```bash
   php -S localhost:8000 -t backend/php
   ```
3. Buka `http://localhost:8000` di browser untuk mengirim notifikasi uji coba.