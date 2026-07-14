# Tenggo

<p align="center">
  <img src="mobile_flutter/assets/Tenggo.png" alt="Tenggo" width="128" />
</p>

Tenggo adalah aplikasi mobile untuk menyimpan dokumen penting, memantau masa
berlaku, mencatat langganan digital, dan menerima pengingat sebelum jatuh tempo.
Repository ini berisi aplikasi Flutter dan REST API NestJS dalam satu monorepo.

## Fitur Utama

- Login Google dengan Firebase Authentication.
- Register dan login Email/Password dengan verifikasi OTP email.
- Forgot password, change password, logout, dan delete account.
- Sesi login Firebase dipulihkan otomatis saat aplikasi dibuka kembali.
- Dashboard dokumen aktif, dokumen mendekati kedaluwarsa, langganan aktif, dan
  biaya bulanan.
- CRUD dokumen beserta status, tanggal berlaku, catatan, dan jadwal reminder.
- Scan OCR dari kamera atau galeri menggunakan Google ML Kit pada perangkat.
- CRUD tracker langganan dengan format mata uang Rupiah.
- Push notification FCM dan notifikasi sistem saat aplikasi sedang dibuka.
- Halaman pengaturan pengingat dan pengiriman notifikasi percobaan.
- AI Assistant untuk perintah dokumen, reminder, dan langganan.
- Paket Free, Premium Monthly, dan Premium Yearly.
- Integrasi Google Play Billing dan AdMob menggunakan ID pengujian selama
  development.
- Material Design 3, mode terang/gelap, loading, error, dan empty state.

## Struktur Repository

```text
Tenggo/
|-- backend_nestjs/   # NestJS, Prisma, PostgreSQL, Firebase Admin, scheduler
|-- mobile_flutter/   # Flutter, Riverpod, Firebase Auth/FCM, ML Kit, Billing
|-- firebase.json
|-- firestore.rules
`-- README.md
```

## Teknologi

### Mobile

- Flutter dan Dart
- Riverpod
- Firebase Authentication, Cloud Firestore, dan Firebase Messaging
- Google Sign-In
- Google ML Kit Text Recognition
- Google Mobile Ads
- Google Play In-App Purchase

### Backend

- NestJS dan TypeScript
- Prisma ORM
- PostgreSQL
- Firebase Admin SDK
- Nodemailer SMTP
- Google Cloud Vision untuk OCR server opsional

## Persyaratan Lokal

- Flutter SDK 3.38 atau lebih baru
- Android Studio dan Android SDK
- Node.js 18 atau lebih baru
- PostgreSQL 16, atau Docker Desktop
- Project Firebase dengan Authentication dan Cloud Firestore aktif

## Menjalankan Backend

1. Salin konfigurasi contoh:

   ```powershell
   Copy-Item backend_nestjs/.env.example backend_nestjs/.env
   ```

2. Isi `backend_nestjs/.env`. Konfigurasi minimum:

   ```env
   DATABASE_URL="postgresql://postgres:postgres@localhost:5432/tenggo?schema=public"
   PORT=3000

   MAIL_HOST=smtp.gmail.com
   MAIL_PORT=587
   MAIL_USERNAME=your-email@gmail.com
   MAIL_PASSWORD=your-app-password
   MAIL_ENCRYPTION=tls
   MAIL_FROM_ADDRESS=your-email@gmail.com
   OTP_PEPPER=generate-a-long-random-secret

   FIREBASE_PROJECT_ID=your-firebase-project-id
   GOOGLE_APPLICATION_CREDENTIALS=C:/secure/path/service-account.json
   ```

   Gunakan App Password untuk Gmail SMTP. Jangan memakai password akun utama.

3. Instal dependency, generate Prisma Client, dan sinkronkan database:

   ```powershell
   Set-Location backend_nestjs
   npm ci
   npm run prisma:generate
   npm run prisma:push
   ```

4. Jalankan API:

   ```powershell
   npm run start:dev
   ```

API tersedia di `http://localhost:3000/api`. Health check:

```powershell
Invoke-RestMethod http://localhost:3000/api
```

## Menjalankan Backend Dengan Docker

```powershell
Set-Location backend_nestjs
docker compose up --build
```

Docker Compose menjalankan PostgreSQL pada port `5432` dan API pada port
`3000`. Tambahkan konfigurasi SMTP dan Firebase melalui `.env` atau secret
manager sebelum memakai OTP, FCM, dan validasi pembelian.

## Menjalankan Flutter

Pastikan konfigurasi Firebase platform tersedia:

- Android: `mobile_flutter/android/app/google-services.json`
- iOS: `mobile_flutter/ios/Runner/GoogleService-Info.plist`
- Flutter: `mobile_flutter/lib/firebase_options.dart`

Kemudian jalankan:

```powershell
Set-Location mobile_flutter
flutter pub get
flutter run
```

Android Emulator memakai API lokal berikut secara default:

```text
http://10.0.2.2:3000/api
```

Untuk perangkat fisik, gunakan IP LAN komputer:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api
```

Pastikan firewall mengizinkan port `3000` dan perangkat berada di jaringan yang
sama.

## Autentikasi OTP

Alur register Email/Password:

1. Flutter membuat akun Firebase Authentication.
2. Backend membuat OTP enam digit secara kriptografis.
3. Database hanya menyimpan hash HMAC OTP, bukan kode asli.
4. OTP dikirim melalui SMTP dan berlaku selama 10 menit.
5. Pengiriman ulang dibatasi 60 detik dan verifikasi maksimal lima percobaan.
6. Firebase Admin menandai email sebagai terverifikasi setelah OTP benar.
7. Endpoint aplikasi menolak akun password yang belum terverifikasi.

Login Google tidak menggunakan OTP dan tetap mengikuti verifikasi akun Google.

## Firebase dan Firestore

Deploy security rules dari root repository:

```powershell
firebase use your-firebase-project-id
firebase deploy --only firestore:rules
```

Rules membatasi akses dokumen berdasarkan UID pengguna dan mencegah aplikasi
mobile mengubah status premium secara langsung.

Service-account JSON Firebase Admin harus disimpan di luar Git atau di folder
`backend_nestjs/firebase/`, yang sudah diabaikan oleh `.gitignore`.

## Endpoint Utama

### Auth

- `POST /api/auth/sync-user`
- `POST /api/auth/email-otp/request`
- `POST /api/auth/email-otp/verify`
- `DELETE /api/auth/account`

### Dashboard dan Data

- `GET /api/dashboard/summary`
- `GET|POST /api/documents`
- `GET|PATCH|DELETE /api/documents/:id`
- `GET|POST /api/subscriptions`
- `PATCH|DELETE /api/subscriptions/:id`
- `GET /api/reminders/upcoming`
- `PATCH /api/reminders/:id/done`

### Layanan

- `POST /api/ocr/extract`
- `POST /api/ai/chat`
- `POST /api/notifications/register-token`
- `POST /api/notifications/test`
- `GET /api/notifications/logs`
- `POST /api/purchases/verify`
- `GET /api/purchases/status`

Endpoint terproteksi menggunakan header berikut:

```http
Authorization: Bearer <firebase-id-token>
```

Token `dev:local-user` hanya tersedia pada build/debug environment dan ditolak
saat `NODE_ENV=production`.

## Pengujian

Backend:

```powershell
Set-Location backend_nestjs
npm run build
npm test -- --runInBand
```

Flutter:

```powershell
Set-Location mobile_flutter
flutter analyze
flutter test
flutter build apk --debug
```

## Konfigurasi Sebelum Rilis

- Ganti App ID dan Ad Unit ID pengujian AdMob dengan milik Tenggo.
- Buat produk Play Console `tenggo_premium_monthly` dan
  `tenggo_premium_yearly`.
- Hubungkan service account ke Google Play Console dan Android Publisher API.
- Siapkan release keystore; konfigurasi saat ini masih memakai debug signing.
- Simpan SMTP password, OTP pepper, dan service-account pada secret manager.
- Batasi API key Firebase berdasarkan package name, SHA certificate, dan API
  yang dipakai.
- Aktifkan backup, monitoring, crash reporting, dan kebijakan privasi.
- Jalankan pengujian pada perangkat fisik dan closed testing Play Console.

## Catatan Keamanan

File berikut tidak boleh di-commit:

- `backend_nestjs/.env`
- `backend_nestjs/firebase/*.json`
- release keystore dan file password signing
- file log, build, dependency, dan konfigurasi mesin lokal

Contoh konfigurasi aman tersedia di
`backend_nestjs/.env.example` tanpa kredensial nyata.
