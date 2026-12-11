# Latihan Firebase Mobile — Integrasi REST API & Push Notification (Materi 9)

Aplikasi mobile berbasis **Flutter** yang terhubung dengan backend **REST API (`notification_api` — Flask + MySQL)** menggunakan autentikasi **Firebase Authentication (Firebase ID Token / Bearer)** serta dukungan **Push Notification** melalui **Firebase Cloud Messaging (FCM)** dan **Flutter Local Notifications**.

---

## 🔐 Akun Uji Coba (Test User)

Gunakan akun berikut untuk login dan melakukan pengujian aplikasi:

| Field | Nilai |
| :--- | :--- |
| **Email** | `rajaiblis@test.com` *(sesuaikan dengan akun tes di Firebase kamu)* |
| **Password** | `123456` *(sesuaikan dengan password akun tes kamu)* |

---

## 📱 Tangkapan Layar (Screenshots)

### 1. Autentikasi, Dashboard, Profil & Kotak Masuk
| Login Aplikasi | Dashboard (Profil Belum Lengkap) | Ubah Profil (`Profil Saya`) | Kotak Masuk |
| :---: | :---: | :---: | :---: |
| ![Login Aplikasi](screenshots/login_screen.jpg) | ![Dashboard Azriel](screenshots/dashboard_azriel.jpg) | ![Profil Saya](screenshots/profile_screen.jpg) | ![Kotak Masuk](screenshots/inbox_screen.jpg) |

### 2. Pengujian Multi-Device (Dashboard & FCM Token)
| Device 1 (`Deny Dermawan`) | Device 2 (`rafly kurniawan` & FCM Token) | Device 3 (`Ahmad ilyas`) | Device 4 (`anggara`) | Device 5 (`Muhammad Nathan Jouvasta`) |
| :---: | :---: | :---: | :---: | :---: |
| ![Device 1 Deny](screenshots/device_1_deny.jpg) | ![Device 2 Rafly](screenshots/device_2_rafly.jpg) | ![Device 3 Ahmad](screenshots/device_3_ahmad.jpg) | ![Device 4 Anggara](screenshots/device_4_anggara.jpg) | ![Device 5 Nathan](screenshots/device_5_nathan.jpg) |

### 3. Pengujian Push Notification (FCM dengan Gambar)
| Notifikasi 1 (`info masuk gk`) | Notifikasi 2 (`udah masuk blum wok`) | Notifikasi 3 (`masuk gk - AWAS OMBAK`) | Notifikasi 4 (`masuk gk sekarang`) | Notifikasi 5 (`masuk gk - isapkan dulu le`) |
| :---: | :---: | :---: | :---: | :---: |
| ![Notifikasi 1](screenshots/notif_1_gintama.jpg) | ![Notifikasi 2](screenshots/notif_2_rafly.jpg) | ![Notifikasi 3](screenshots/notif_3_ahmad.jpg) | ![Notifikasi 4](screenshots/notif_4_anggara.jpg) | ![Notifikasi 5](screenshots/notif_5_nathan.jpg) |

### 4. Web Admin (`Notifikasi Kampus`)
| Data User (Web Admin) | Device Terdaftar (Web Admin) |
| :---: | :---: |
| ![Data User](screenshots/data_users.png) | ![List Devices](screenshots/list_devices.png) |

#### Keterangan Screenshot
- `screenshots/login_screen.jpg` — Halaman login menggunakan Firebase Authentication (Email & Password).
- `screenshots/dashboard_azriel.jpg` — Halaman Dashboard (`azriel@test.com`) dengan banner pengingat *Lengkapi profil Anda*, detail profil, menu Kotak Masuk, dan tombol Ubah Profil.
- `screenshots/profile_screen.jpg` — Halaman *Profil Saya* untuk melengkapi/mengubah data mahasiswa (Nama lengkap, NIM, Program Studi, Angkatan, dan No. HP).
- `screenshots/inbox_screen.jpg` — Halaman *Kotak Masuk* dengan filter *Belum dibaca saja* serta daftar notifikasi dari Web Admin.
- `screenshots/device_1_deny.jpg` — Dashboard terisi lengkap pada perangkat *Deny Dermawan* (`denykurniawan@test.com`).
- `screenshots/device_2_rafly.jpg` — Dashboard pada perangkat *rafly kurniawan* (`rapli@test.com`) beserta kartu *Info teknis: FCM Token* yang menampilkan token dan tombol *Salin Token*.
- `screenshots/device_3_ahmad.jpg` — Dashboard pada perangkat *Ahmad ilyas* (`binonghama@test.com`) setelah menyimpan profil (*Profil tersimpan*).
- `screenshots/device_4_anggara.jpg` — Dashboard terisi lengkap pada perangkat *anggara* (`anggara@test.com`).
- `screenshots/device_5_nathan.jpg` — Dashboard terisi lengkap pada perangkat *Muhammad Nathan Jouvasta* (`nathan@test.com`).
- `screenshots/notif_1_gintama.jpg` s.d. `screenshots/notif_5_nathan.jpg` — Bukti penerimaan Push Notification (FCM) lengkap dengan gambar pada berbagai perangkat uji coba (notifikasi panel & lock screen).
- `screenshots/data_users.png` — Halaman *Data User* di Web Admin (`Notifikasi Kampus`) yang menampilkan daftar user mahasiswa yang tersinkronisasi di database.
- `screenshots/list_devices.png` — Halaman *Device Terdaftar* di Web Admin yang menampilkan daftar 5 perangkat Android dan FCM Token aktif.

---

## ✨ Fitur Utama

- **Autentikasi & REST API (`ApiService`):**
  - Login menggunakan Firebase Authentication dan otomatis menyinkronkan profil user ke database MySQL (`POST /api/me/login`) dengan header `Authorization: Bearer <Firebase_ID_Token>`.
  - Registrasi FCM token perangkat otomatis saat login (`POST /api/me/devices`), pembaruan otomatis saat `onTokenRefresh`, dan penghapusan token saat logout (`DELETE /api/me/devices/{token}`).
  - Konfigurasi alamat server dinamis lewat `ApiConfig` (`--dart-define=API_BASE_URL=...` atau URL tunnel HTTPS `ngrok`).
- **Dashboard & Manajemen Profil (`DashboardScreen` & `ProfileScreen`):**
  - Menampilkan data mahasiswa (Nama, Email, NIM, Program Studi, Angkatan, No. HP, Role), banner pengingat profil belum lengkap, serta badge jumlah notifikasi yang belum dibaca.
  - Pembaruan profil (`PUT /api/me`) dilengkapi dropdown Program Studi (`GET /api/prodi-list`), validasi lokal pada form, dan penanganan validasi server (`422` / `409` untuk NIM duplikat).
- **Kotak Masuk & Detail Notifikasi (`InboxScreen` & `NotificationDetailScreen`):**
  - Daftar riwayat notifikasi (`GET /api/me/notifications`) dengan filter *Belum dibaca saja*, *pull-to-refresh*, fitur *Tandai semua dibaca* (`PATCH /api/me/notifications/read-all`), serta tampilan preview gambar pada notifikasi bergambar.
  - Penandaan status dibaca otomatis (`PATCH /api/me/notifications/{id}/read`) ketika halaman Detail Notifikasi dibuka, baik dari klik pop-up push notification maupun dari Kotak Masuk.
- **Push Notification 3 Kondisi (`NotificationService`):**
  - Mendukung penerimaan notifikasi dan navigasi otomatis ke halaman Detail pada kondisi **Foreground** (`flutter_local_notifications`), **Background** (`onMessageOpenedApp`), maupun **Terminated** (`getInitialMessage`).

---

## 📂 Struktur Proyek

```text
lib/
├── api/
│   ├── api_config.dart                  # Konfigurasi Base URL API & timeout
│   └── api_service.dart                 # Client HTTP, Bearer token & seluruh endpoint API
├── models/
│   ├── user_profile.dart                # Model data profil mahasiswa (fromJson)
│   └── app_notification.dart            # Model data notifikasi & NotificationPage
├── screens/
│   ├── dashboard_screen.dart            # Dashboard profil, badge notifikasi & logout
│   ├── profile_screen.dart              # Form ubah profil & dropdown Program Studi
│   └── inbox_screen.dart                # Kotak masuk, filter unread & preview gambar
├── main.dart                            # Entry point, inisialisasi Firebase & AuthWrapper
├── notification_service.dart            # Konfigurasi FCM (foreground/background/terminated)
├── notification_detail_screen.dart      # Halaman detail notifikasi & auto mark-as-read
└── fcm_token_card.dart                  # Kartu informasi & tombol salin FCM Token