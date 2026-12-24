# ADR-01 — Login Terpadu Petugas Gerbang dan Pengawas

| Item | Nilai |
|:----|:----------------|
| Status | Implemented |
| Pemilik presentasi | Singgih |
| Modul | `features/auth`, `core/session`, `core/widgets/app_entry.dart` |
| Tanggal | 2026-12-16 |

## Konteks

Aplikasi dipakai dua peran dengan hak akses berbeda:

- **Petugas gerbang** harus terikat pada satu lahan dan satu shift jaga sebelum bisa melakukan check-in/check-out.
- **Pengawas (SPV)** hanya butuh sesi akun untuk membuka konsol pengelolaan.

Backend menyediakan dua pintu masuk yang berbeda:

- `POST /api/auth/sign-in` → token sesi petugas/pengawas.
- `POST /api/shifts/join` → token penugasan shift untuk petugas gerbang.

Aplikasi juga harus tetap bisa melanjutkan sesi setelah proses aplikasi dimatikan, karena shift di server tetap terbuka sampai petugas keluar.

## Keputusan

1. **Satu halaman login untuk dua peran.** Peran ditentukan dari data petugas yang dipilih (`officer.isSupervisor`), bukan dari pemilih peran terpisah.
2. **Petugas gerbang wajib memilih lahan; pengawas tidak.** Field lahan disembunyikan sepenuhnya untuk SPV.
3. **Login petugas langsung melakukan join shift.** `SignIn` memilih endpoint berdasarkan peran:
   - SPV → `signInSupervisor`
   - Petugas → `joinShift`
4. **Sesi disimpan sebagai dua token terpisah** di `SessionStore`:
   - `shiftToken` → header `X-Shift-Token`
   - `officerToken` → header `X-Officer-Token`
5. **Sesi dipulihkan sebelum UI dibangun.** `main()` memanggil `SessionStorage.restoreInto(store)` sebelum `runApp`.
6. **Setelah login berhasil, state milik sesi lama dibuang** lewat `resetSessionScopedState`, lalu pengguna diarahkan ke shell sesuai peran.
7. **Galat tidak bocor sebagai kode HTTP.** `ApiException` dipetakan menjadi `Failure` bertipe, lalu ditampilkan sebagai pesan siap pakai.

## Fitur

- Memuat daftar petugas dan lahan aktif secara paralel.
- Pemilihan petugas lewat dropdown, dengan lencana `SPV` untuk pengawas.
- Input kata sandi dengan validasi wajib isi.
- Pemilihan lahan hanya untuk petugas gerbang.
- Tombol submit menampilkan status loading dan mencegah submit ganda.
- Retry saat daftar pilihan gagal dimuat.
- Pesan galat login ditampilkan lewat snackbar.
- Auto-resume sesi saat aplikasi dibuka kembali.
- Logout pengawas dan akhir shift petugas beserta konfirmasi.

## Alur

### 1. Memuat pilihan

1. `LoginPage.initState` memanggil `LoginController.loadOptions()`.
2. `LoadLoginOptions` memanggil `GET /api/officers` dan `GET /api/areas` secara paralel.
3. Hasil disaring di klien: hanya petugas dan lahan `is_active`.
4. Bila pilihan lama masih ada, dicocokkan ulang berdasarkan `id` agar dropdown tidak menerima nilai yang sudah tidak ada di daftar.

### 2. Submit

1. Form memvalidasi kata sandi.
2. `LoginController.submit` memvalidasi petugas dan lahan.
3. `SignIn` memilih jalur:
   - `officer.isSupervisor == true` → `AuthRepository.signInSupervisor`
   - selain itu → `AuthRepository.joinShift`
4. Hasil masuk disimpan:
   - SPV → `SessionStore.setOfficerSession`
   - Petugas → `SessionStore.setShiftSession`
5. `SessionStore` memberi tahu listener dan menulis sesi ke `SharedPreferences`.
6. `resetSessionScopedState` membuang state dashboard, kendaraan, riwayat, dan konsol SPV milik sesi sebelumnya.
7. `EntryPoint` membuka `OfficerShell` atau `SupervisorShell` sesuai hasil.

### 3. Resume dan keluar

1. Saat aplikasi start, `SessionStorage.restoreInto` membaca token dan identitas.
2. `EntryPoint` memeriksa `hasShift` atau `hasOfficerSession` dan langsung membuka shell terkait.
3. Logout SPV memanggil `POST /api/auth/sign-out`.
4. Logout petugas memanggil `POST /api/shifts/leave` dengan catatan.
5. Bila server tidak pasti (jaringan/timeout), sesi lokal **tidak** dibuang agar shift tidak menggantung di server.

## Mengapa dibuat seperti ini

| Keputusan | Alasan |
|---|---|
| Satu halaman login | Mengurangi duplikasi UI dan mencegah pengguna memilih peran yang salah. |
| Peran dari data petugas | Backend sudah menyimpan `role`; tidak perlu sumber kebenaran kedua di klien. |
| Join shift saat login | Operasi parkir membutuhkan `X-Shift-Token`; join di awal memastikan token tersedia sebelum layar operasional dibuka. |
| Dua token | Otorisasi shift dan otorisasi akun punya cakupan berbeda; `ApiClient` mengirim keduanya bila ada. |
| Filter aktif di klien | Endpoint daftar tidak memfilter aktif; backend tetap memvalidasi saat login. |
| Simpan sesi lokal | Shift di server tetap terbuka sampai `leave`; memaksa login ulang dapat membuat petugas terkunci. |
| Invalidasi state setelah login | Controller berumur aplikasi dibangun malas; token baru harus dipakai untuk mengambil ulang data. |
| Tidak invalidate saat logout | `build()` controller langsung mengambil data; invalidate tanpa sesi hanya menghasilkan galat 401 untuk login berikutnya. |

## Konsekuensi

### Positif

- Satu alur login untuk dua peran.
- Petugas tidak perlu melakukan join shift manual.
- Sesi bertahan setelah aplikasi ditutup.
- Pesan galat konsisten dan dapat ditindaklanjuti.

### Negatif / risiko

- Token disimpan di `SharedPreferences`, bukan secure storage.
- Resume sesi hanya memeriksa keberadaan token, belum memvalidasi ulang ke `GET /api/auth/me`.
- Daftar petugas/lahan diambil ulang setiap halaman login dibuka.
- Perubahan peran di server baru terasa setelah login berikutnya.

## Framework dan library

| Library | Dipakai untuk |
|---|---|
| `flutter_riverpod` | `Notifier` untuk state form login dan dependency injection repository. |
| `http` | `ApiClient` untuk seluruh request autentikasi. |
| `shared_preferences` | `SessionStorage` menyimpan token dan identitas sesi. |
| `flutter` | Form, dropdown, validasi, snackbar, dan navigasi. |

`go_router` tercantum di `pubspec.yaml` tetapi tidak dipakai pada alur ini; navigasi memakai `MaterialPageRoute` dan `Navigator`.

## File utama

- `lib/features/auth/presentation/pages/login_page.dart`
- `lib/features/auth/presentation/providers/login_controller.dart`
- `lib/features/auth/presentation/providers/auth_actions.dart`
- `lib/features/auth/presentation/widgets/login_card.dart`
- `lib/features/auth/presentation/widgets/officer_picker_field.dart`
- `lib/features/auth/presentation/widgets/area_picker_field.dart`
- `lib/features/auth/presentation/widgets/password_field.dart`
- `lib/features/auth/domain/usecases/sign_in.dart`
- `lib/features/auth/data/repositories/auth_repository_impl.dart`
- `lib/features/auth/data/datasources/auth_remote_datasource.dart`
- `lib/core/session/session_store.dart`
- `lib/core/session/session_storage.dart`
- `lib/core/widgets/app_entry.dart`
- `lib/core/network/api_client.dart`

## Cakupan pengujian

- `test/features/auth` — pilihan petugas/lahan, jalur petugas dan SPV, serta galat.
- `test/core/**` — pemetaan `Failure` dan header token.
