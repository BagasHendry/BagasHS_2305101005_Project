# SiJadwal — Sistem Informasi Jadwal dan Tugas Mahasiswa

Aplikasi mobile Android berbasis Flutter dan Firebase untuk membantu mahasiswa dan dosen mengelola kegiatan perkuliahan secara terintegrasi.

## Identitas Mahasiswa

- **Nama:** Bagas Hendry Sutikno
- **NIM:** 2305101005
- **Kelas:** 7B
- **Program Studi:** Teknik Informatika
- **Mata Kuliah:** Pemrograman Mobile
- **Tahun Akademik:** 2026/2027 *(sementara, sesuaikan dengan tahun akademik resmi mata kuliah)*

## Deskripsi Proyek

SiJadwal merupakan aplikasi mobile yang dikembangkan untuk memudahkan pengelolaan jadwal perkuliahan, tugas, dan perubahan jadwal antara mahasiswa dan dosen. Aplikasi ini menyediakan informasi akademik dalam satu sistem yang dapat diakses menggunakan perangkat Android.

Permasalahan yang ingin diselesaikan adalah informasi jadwal dan tugas yang tersebar di berbagai media komunikasi, kesulitan memantau batas pengumpulan tugas, serta kurangnya informasi terpusat ketika terjadi perubahan jadwal kuliah. Kondisi tersebut dapat menyebabkan mahasiswa melewatkan kegiatan perkuliahan atau deadline tugas.

Adapun tujuan pengembangan aplikasi ini adalah:

1. Memudahkan mahasiswa melihat jadwal kuliah dan daftar tugas sesuai kelas.
2. Membantu dosen mengelola jadwal serta tugas perkuliahan.
3. Memfasilitasi pengajuan dan persetujuan perubahan jadwal secara terstruktur.
4. Menyediakan kalender akademik dan notifikasi informasi perkuliahan.
5. Menerapkan autentikasi dan pembatasan akses berdasarkan peran pengguna.

SiJadwal memiliki dua jenis pengguna, yaitu **mahasiswa** dan **dosen**. Dashboard mahasiswa menggunakan tema biru, sedangkan dashboard dosen menggunakan tema hijau. Data disimpan di Cloud Firestore sehingga kedua pengguna dapat mengakses informasi dari proyek Firebase yang sama.

## Fitur Aplikasi

### Fitur Umum

1. **Login dan logout:** autentikasi menggunakan email dan password melalui Firebase Authentication.
2. **Dashboard berdasarkan role:** menu disesuaikan dengan jenis pengguna, yaitu mahasiswa atau dosen.
3. **Profil pengguna:** menampilkan nama, email, kelas, dan role akun yang sedang login.
4. **Notifikasi dalam aplikasi:** menampilkan informasi relevan dengan pengguna, jumlah notifikasi belum dibaca, serta status baca.

### Fitur Mahasiswa

1. **Jadwal Kuliah:** melihat mata kuliah, ruangan, tanggal, jam mulai, dan jam selesai berdasarkan kelas.
2. **Daftar Tugas:** melihat judul tugas, mata kuliah, deskripsi, serta deadline. Mahasiswa dapat menandai tugas sebagai sudah atau belum dikerjakan.
3. **Pengajuan Perubahan Jadwal:** memilih jadwal mendatang dan mengusulkan waktu baru disertai alasan. Status pengajuan dapat berupa menunggu, disetujui, atau ditolak.
4. **Kalender Akademik:** kalender bulanan yang menampilkan jadwal kuliah dan deadline tugas berdasarkan tanggal yang dipilih.
5. **Notifikasi Akademik:** informasi tugas, pengingat deadline dalam 48 jam, perubahan jadwal, dan hasil validasi pengajuan.

### Fitur Dosen

1. **Kelola Jadwal:** menambah, membaca, mengedit, dan menghapus jadwal sesuai kewenangan dosen.
2. **Validasi Bentrok Jadwal:** memeriksa irisan waktu jadwal pada kelas yang sama sebelum menyimpan perubahan.
3. **Kelola Tugas:** menambah, mengedit, dan menghapus tugas milik dosen serta menentukan deadline.
4. **Validasi Pengajuan:** menyetujui atau menolak usulan mahasiswa dengan catatan. Pengajuan yang disetujui memperbarui jadwal asli dan mencatat riwayat.
5. **Riwayat Perubahan Jadwal:** menampilkan informasi sebelum dan sesudah perubahan jadwal.
6. **Notifikasi Pengajuan:** menampilkan pengajuan baru yang masih menunggu keputusan dosen.

> Status pengerjaan tugas merupakan catatan pribadi mahasiswa, bukan pengumpulan berkas atau penilaian tugas. Notifikasi berjalan di dalam aplikasi, belum berupa push notification ketika aplikasi ditutup. Pemeriksaan bentrok pada klien belum menjamin pencegahan bentrok akibat penulisan bersamaan.

## Teknologi yang Digunakan

### Mobile

- **Bahasa Pemrograman:** Dart.
- **Framework:** Flutter.
- **Antarmuka:** Material Design / package `material_ui`.
- **Tools:** Visual Studio Code, Android Studio, Android SDK, Android Emulator, ADB, Gradle, dan Git (opsional).
- **Platform target:** Android.

### Backend

- **Layanan Backend:** Firebase (Backend as a Service).
- **Bahasa Pemrograman:** Dart untuk integrasi klien dan Firebase Security Rules untuk aturan akses database.
- **Framework:** tidak menggunakan framework server mandiri seperti Laravel atau Express.
- **API:** Firebase SDK for Flutter (FlutterFire), khususnya Firebase Authentication dan Cloud Firestore. Tidak menggunakan REST API buatan sendiri.
- **Autentikasi:** Firebase Authentication dengan metode email/password.
- **Manajemen akses:** Cloud Firestore Security Rules berdasarkan UID, role, kelas, dan kepemilikan data.

### Database

- **DBMS:** Google Cloud Firestore.
- **Jenis Database:** NoSQL berbasis dokumen.
- **Nama Proyek Firebase:** JADWAL.
- **Project ID:** `jadwal-f1092`.
- **Database:** `(default)`.
- **Collection utama:** `users`, `jadwal`, `tugas`, `pengajuan`, dan `perubahan_jadwal`.

### Dependensi Utama

| Dependensi | Fungsi |
|---|---|
| `flutter` | Framework dan komponen aplikasi mobile |
| `material_ui` | Komponen antarmuka Material |
| `firebase_core` | Inisialisasi dan koneksi proyek Firebase |
| `firebase_auth` | Login, logout, dan identitas pengguna |
| `cloud_firestore` | Membaca, menulis, serta memantau perubahan data |
| `cupertino_icons` | Kumpulan ikon tambahan |
| `flutter_test` | Pengujian aplikasi |
| `flutter_lints` | Pemeriksaan kualitas dan konsistensi kode Dart |

Versi dependensi yang digunakan dapat dilihat pada `pubspec.yaml` dan `pubspec.lock` di repository.

## Arsitektur Aplikasi

SiJadwal menggunakan arsitektur client-server berbasis layanan Firebase. Aplikasi Flutter bertindak sebagai klien yang menampilkan antarmuka, menangani input, dan berkomunikasi dengan layanan Firebase menggunakan SDK FlutterFire. Firebase mengelola autentikasi dan penyimpanan data tanpa memerlukan server lokal tersendiri.

```mermaid
flowchart TD
    M[Mahasiswa] --> A[SiJadwal - Flutter Android]
    D[Dosen] --> A
    A -->|Email dan password| F[Firebase Authentication]
    F -->|UID dan sesi autentikasi| A
    A -->|Query, SDK, data pengguna| R[Firestore Security Rules]
    R -->|Permintaan diizinkan| C[(Cloud Firestore)]
    C -->|Snapshot dan data| A
```

Alur kerja aplikasi:

1. Pengguna membuka aplikasi dan melakukan login.
2. Firebase Authentication memverifikasi kredensial dan memberikan identitas pengguna berupa UID.
3. Aplikasi mengambil profil dari dokumen `users/{uid}` untuk mengetahui nama, role, dan kelas.
4. Dashboard menampilkan menu sesuai role pengguna.
5. Aplikasi mengirim permintaan pembacaan atau penulisan data ke Cloud Firestore melalui FlutterFire SDK.
6. Security Rules memeriksa izin berdasarkan pengguna yang sedang login.
7. Data yang diizinkan ditampilkan pada aplikasi, dan perubahan snapshot memperbarui halaman secara otomatis.

Pada kode Flutter, halaman antarmuka berada di folder `screens`, logika autentikasi dan validasi jadwal berada di `services`, sedangkan komponen yang dapat digunakan kembali berada di `widgets`.

## Struktur Repository

```text
jadwal_kuliah_app/
├── android/
│   ├── app/
│   │   ├── src/
│   │   ├── build.gradle.kts
│   │   └── google-services.json
│   ├── gradle/
│   ├── build.gradle.kts
│   └── settings.gradle.kts
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── jadwal_screen.dart
│   │   ├── tambah_jadwal_screen.dart
│   │   ├── edit_jadwal_screen.dart
│   │   ├── perubahan_jadwal_screen.dart
│   │   ├── tugas_screen.dart
│   │   ├── tambah_tugas_screen.dart
│   │   ├── pengajuan_screen.dart
│   │   ├── validasi_pengajuan_screen.dart
│   │   ├── kalender_screen.dart
│   │   ├── notifikasi_screen.dart
│   │   └── profil_screen.dart
│   ├── services/
│   │   ├── auth_service.dart
│   │   └── jadwal_service.dart
│   └── widgets/
│       └── status_tugas_mahasiswa.dart
├── test/
│   └── widget_test.dart
├── .gitignore
├── analysis_options.yaml
├── firebase.json
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

Struktur di atas merangkum source code utama yang digunakan untuk Android. Folder platform lain dan file konfigurasi tambahan dapat tersedia pada proyek lokal. Salinan Firebase Rules dapat ditambahkan sebagai `firestore.rules` apabila belum tersimpan di repository.

### Penjelasan Folder dan File Utama

| Folder atau File | Fungsi |
|---|---|
| `android/` | Source Android, konfigurasi Gradle, dan pengaturan build APK |
| `android/app/google-services.json` | Konfigurasi aplikasi Android untuk Firebase |
| `lib/` | Source code utama aplikasi Flutter |
| `main.dart` | Entry point aplikasi, inisialisasi Firebase, tema, dan halaman awal |
| `firebase_options.dart` | Konfigurasi Firebase yang dihasilkan FlutterFire CLI |
| `lib/screens/` | Seluruh halaman antarmuka aplikasi |
| `lib/services/` | Logika layanan aplikasi yang digunakan oleh halaman |
| `lib/widgets/` | Komponen antarmuka yang dapat digunakan kembali |
| `test/` | File pengujian Flutter |
| `pubspec.yaml` | Informasi proyek, dependensi, dan konfigurasi aset |
| `pubspec.lock` | Versi dependensi hasil resolusi |
| `firebase.json` | Konfigurasi Firebase CLI/FlutterFire |
| `analysis_options.yaml` | Aturan analisis kode Dart |
| `.gitignore` | Daftar file lokal/cache yang tidak perlu disimpan dalam Git |
| `README.md` | Dokumentasi proyek |

### Penjelasan Source Code Dart

| File | Fungsi |
|---|---|
| `login_screen.dart` | Form login dan penanganan kegagalan autentikasi |
| `dashboard_screen.dart` | Navigasi menu berdasarkan role serta logout |
| `jadwal_screen.dart` | Daftar jadwal yang terfilter berdasarkan kelas |
| `tambah_jadwal_screen.dart` | Form penambahan jadwal |
| `edit_jadwal_screen.dart` | Form edit jadwal dan pencatatan perubahan |
| `perubahan_jadwal_screen.dart` | Tampilan riwayat perubahan jadwal |
| `tugas_screen.dart` | Daftar tugas dan kontrol pengelolaan/pengerjaan tugas |
| `tambah_tugas_screen.dart` | Form tambah dan edit tugas sesuai implementasi |
| `pengajuan_screen.dart` | Form dan daftar status pengajuan mahasiswa |
| `validasi_pengajuan_screen.dart` | Halaman persetujuan atau penolakan pengajuan oleh dosen |
| `kalender_screen.dart` | Kalender bulanan dan kegiatan berdasarkan tanggal |
| `notifikasi_screen.dart` | Daftar notifikasi dan status sudah dibaca |
| `profil_screen.dart` | Informasi profil akun yang sedang login |
| `auth_service.dart` | Integrasi Firebase Auth dan pembacaan profil pengguna |
| `jadwal_service.dart` | Pemeriksaan bentrok waktu jadwal pada kelas yang sama |
| `status_tugas_mahasiswa.dart` | Checkbox dan penyimpanan status pengerjaan pribadi |

## Persyaratan Menjalankan Aplikasi

Persiapkan perangkat lunak dan lingkungan berikut:

1. Windows dengan PowerShell, atau lingkungan lain yang mendukung Flutter Android.
2. Flutter SDK dan Dart SDK. Versi yang digunakan saat pengembangan: Flutter 3.50.3 dan Dart 3.14.3. Gunakan versi yang kompatibel dengan `pubspec.yaml`.
3. Visual Studio Code dengan extension Flutter dan Dart.
4. Android Studio dan Android SDK, termasuk Platform-Tools, Build-Tools, Command-line Tools, dan emulator.
5. Android SDK/API 36 dan NDK sesuai versi yang dibutuhkan Gradle proyek.
6. JDK yang kompatibel dengan Android Gradle Plugin (proyek menggunakan target Java/Kotlin 17).
7. Emulator Android, misalnya Pixel 7, atau HP Android dengan USB Debugging aktif.
8. Koneksi internet untuk mengunduh dependensi dan mengakses Firebase.
9. Akses yang diizinkan ke proyek Firebase yang telah dikonfigurasi.
10. Git dan Firebase CLI/FlutterFire CLI, bila diperlukan untuk mengambil repository atau memperbarui konfigurasi.

## Cara Menjalankan Aplikasi

### 1. Siapkan Flutter dan Android SDK

Pastikan Flutter SDK telah terpasang dan folder `bin` Flutter sudah masuk PATH. Jalankan:

```powershell
flutter --version
dart --version
flutter doctor -v
flutter doctor --android-licenses
```

Selesaikan masalah pada Android toolchain dan setujui lisensi yang diperlukan.

### 2. Buka Folder Proyek

Ekstrak ZIP source atau clone repository jika tersedia, lalu buka folder `jadwal_kuliah_app` di VS Code. Pastikan terminal berada pada folder yang memuat `pubspec.yaml`.

```powershell
cd "$env:USERPROFILE\jadwal_kuliah_app"
Test-Path pubspec.yaml
```

Sesuaikan path dengan lokasi proyek pada perangkat yang digunakan.

### 3. Instal Dependensi

```powershell
flutter pub get
```

Periksa source code dan jalankan pengujian yang tersedia:

```powershell
flutter analyze
flutter test
```

### 4. Pastikan Konfigurasi Firebase

Pastikan file `lib/firebase_options.dart` dan `android/app/google-services.json` tersedia dan menunjuk ke proyek Firebase yang benar. Jika konfigurasi hilang, ikuti bagian Konfigurasi Database.

### 5. Jalankan Emulator atau Hubungkan HP

Buka Android Studio → Device Manager → jalankan emulator, kemudian:

```powershell
flutter devices
```

### 6. Jalankan Aplikasi Mobile

```powershell
flutter run -d emulator-5554
```

Ganti `emulator-5554` dengan ID perangkat yang tampil pada `flutter devices`. Setelah aplikasi dibuka, login dengan akun mahasiswa atau dosen yang tersedia di Firebase Authentication.

### 7. Menjalankan Backend

Tidak perlu menjalankan server lokal, XAMPP, atau perintah seperti `php artisan serve`. Backend SiJadwal menggunakan Firebase yang berjalan di cloud. Aplikasi dapat terhubung ketika konfigurasi Firebase valid, internet tersedia, dan hak akses telah diberikan.

### 8. Memindahkan Proyek Antara Laptop dan Komputer

1. Simpan dan cadangkan proyek di perangkat sumber.
2. Salin folder proyek, atau buat ZIP/clone repository Git privat. Sertakan `lib/`, `android/`, `test/`, `pubspec.yaml`, `pubspec.lock`, konfigurasi Firebase klien, dan salinan Firestore Rules terkini.
3. Cache seperti `build/`, `.dart_tool/`, `.gradle/` serta `android/local.properties` tidak perlu dipindahkan. Jangan membagikan kredensial, password, service-account key, dan keystore signing.
4. Ekstrak pada folder baru di perangkat tujuan. Gunakan Flutter dan Android SDK yang sudah terinstal di perangkat tersebut.
5. Jika lokasi SDK berbeda, sesuaikan konfigurasi. Contoh untuk komputer dengan SDK di Drive D:

```powershell
flutter config --android-sdk "D:\Android\Sdk"
```

   Jika laptop memakai lokasi SDK default, gunakan path yang sesuai, misalnya:

```powershell
flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
```

6. Jalankan kembali:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d emulator-5554
```

7. Gunakan project Firebase yang sama agar data tetap tersinkronisasi. Jangan hapus salinan lama sampai aplikasi berhasil berjalan pada perangkat tujuan.

Prosedur ini berlaku untuk laptop ke komputer maupun komputer ke laptop. Data Firestore tersimpan di cloud dan tidak ikut tersalin dalam ZIP source.

## Konfigurasi Database

SiJadwal menggunakan **Cloud Firestore**, bukan MySQL atau PostgreSQL. Oleh karena itu, tidak diperlukan pembuatan database SQL maupun import file `database/database.sql`. Gunakan langkah berikut sebagai pengganti sesuai arsitektur Firebase.

### 1. Siapkan Proyek Firebase

1. Buka [Firebase Console](https://console.firebase.google.com/).
2. Pilih proyek yang sudah ada, yaitu JADWAL, dengan ID `jadwal-f1092`. Jangan membuat proyek baru apabila ingin menggunakan data yang sudah tersedia.
3. Pastikan aplikasi Android terdaftar dengan application ID yang sesuai dengan konfigurasi Gradle (pada arsip proyek: `com.example.jadwal_kuliah_app`).
4. Aktifkan Firebase Authentication dengan metode Email/Password dan Cloud Firestore jika belum tersedia.

### 2. Hubungkan Flutter dengan Firebase

Jika file konfigurasi sudah benar dan tersedia, langkah ini tidak perlu diulang. Jika konfigurasi hilang atau proyek Firebase berubah, pasang Firebase CLI dan FlutterFire CLI, kemudian jalankan dari root proyek:

```powershell
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=jadwal-f1092 --platforms=android
flutter pub get
```

Pastikan memilih proyek yang benar. Jangan mengubah atau menimpa konfigurasi lama tanpa backup.

### 3. Siapkan Data Pengguna

Buat akun mahasiswa dan dosen melalui Authentication jika belum ada. Salin UID setiap akun, kemudian buat dokumen pada collection `users` dengan ID dokumen yang sama persis dengan UID.

Contoh struktur data profil mahasiswa:

| Field | Tipe | Contoh Nilai |
|---|---|---|
| `nama` | string | Bagas Hendry Sutikno |
| `role` | string | mahasiswa |
| `kelasId` | string | TI-7B |
| `email` | string (opsional) | Email akun yang terdaftar |

Untuk pengguna dosen, gunakan `role` bernilai `dosen`. Password hanya dikelola oleh Firebase Authentication, bukan disimpan pada collection `users`.

### 4. Struktur Collection Firestore

| Collection / Path | Fungsi |
|---|---|
| `users/{uid}` | Profil mahasiswa dan dosen |
| `jadwal/{jadwalId}` | Jadwal mata kuliah, kelas, UID dosen, ruangan, dan waktu |
| `tugas/{tugasId}` | Judul, deskripsi, mata kuliah, deadline, kelas, serta UID dosen |
| `pengajuan/{pengajuanId}` | Data usulan perubahan jadwal, alasan, status, dan catatan dosen |
| `perubahan_jadwal/{perubahanId}` | Riwayat data sebelum dan sesudah perubahan |
| `users/{uid}/status_tugas/{tugasId}` | Status pengerjaan pribadi mahasiswa |
| `users/{uid}/notifikasi_dibaca/{notifikasiId}` | Status notifikasi yang telah dibaca |

Data tanggal seperti `waktuMulai`, `waktuSelesai`, `deadline`, dan `createdAt` menggunakan tipe Timestamp. Collection aktivitas dan subcollection terbentuk melalui aplikasi ketika data disimpan, sesuai Security Rules.

### 5. Konfigurasi Firestore Security Rules

Gunakan salinan Firestore Rules terbaru yang sesuai dengan implementasi aplikasi. Pastikan akses profil bersifat pribadi, mahasiswa tidak dapat mengubah jadwal atau tugas secara langsung, dan dosen hanya dapat mengelola data yang sesuai kewenangannya. Jangan menggunakan aturan baca/tulis terbuka untuk semua pengguna. Uji akses lintas kelas dan role sebelum aplikasi digunakan untuk data nyata.

## File APK

File APK release final belum dilampirkan atau diverifikasi pada dokumentasi ini.

Untuk menghasilkan APK pengujian Android, jalankan:

```powershell
flutter build apk --debug
```

Lokasi hasil build debug:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

Setelah konfigurasi signing release dan pengujian selesai, jalankan:

```powershell
flutter build apk --release
```

Lokasi hasil build release:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Jika APK sudah diunggah ke GitHub Releases atau media pengumpulan resmi, tambahkan tautan unduhan yang sebenarnya pada bagian ini. Jangan menganggap APK siap distribusi resmi sebelum signing dan pengujian perangkat fisik selesai.

## Referensi

1. [Flutter Documentation](https://docs.flutter.dev/) — framework, pengembangan, dan pengujian aplikasi.
2. [Flutter — Set up Android development](https://docs.flutter.dev/platform-integration/android/setup) — konfigurasi SDK dan emulator Android.
3. [Dart Documentation](https://dart.dev/guides) — bahasa pemrograman Dart.
4. [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup) — integrasi dan konfigurasi FlutterFire.
5. [Firebase Authentication](https://firebase.google.com/docs/auth/flutter/start) — autentikasi pengguna.
6. [Cloud Firestore](https://firebase.google.com/docs/firestore) — penyimpanan data berbasis dokumen.
7. [Cloud Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started) — pengaturan akses database.
8. [Flutter — Build and release an Android app](https://docs.flutter.dev/deployment/android) — proses pembuatan APK dan signing.

---

Dokumentasi disusun berdasarkan implementasi SiJadwal yang telah dikembangkan dan ditampilkan pada pengujian sebelumnya. Struktur dan versi konfigurasi lokal dapat berbeda jika terdapat perubahan source code setelah dokumentasi tersebut disusun. Pengujian akhir dan peninjauan Security Rules tetap diperlukan sebelum rilis.