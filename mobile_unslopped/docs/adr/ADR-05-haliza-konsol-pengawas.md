# ADR-05 — Konsol Pengawas: Beranda, Lahan & Shift, dan Petugas

| Item | Nilai |
|:----|:----------------|
| Status | Implemented |
| Pemilik presentasi | Haliza |
| Modul | `features/supervisor/home`, `features/supervisor/areas`, `features/supervisor/shifts`, `features/supervisor/officers`, `core/widgets/app_entry.dart` |
| Tanggal | 2026-12-16 |

## Konteks

Pengawas tidak melayani transaksi gerbang. Tugasnya memantau dan mengendalikan operasional:

- Melihat ringkasan lahan dan shift.
- Mengelola lahan serta shift jaga.
- Melihat riwayat shift.
- Mengelola akun petugas.

Konsol harus tetap bisa dipakai ketika sebagian data gagal dimuat, misalnya endpoint kapasitas belum tersedia. Pengawas juga membutuhkan jalan keluar yang konsisten dari semua tab.

## Keputusan

1. **Shell pengawas memiliki tiga tab:** Beranda, Lahan, dan Petugas. Tab “Lahan” membuka halaman Lahan & Shift.
2. **Beranda menjadi pintu masuk konsol.** Menu dan ringkasan berada di satu halaman; tab lain adalah tujuan pengelolaan.
3. **Ringkasan beranda memakai tiga angka:** jumlah lahan, lahan aktif, dan shift berjalan.
4. **Kapasitas per lahan bersifat opsional.** Hanya ditampilkan bila `capacity > 0`; tidak ada kapasitas default.
5. **Gagal mengambil occupancy tidak menggagalkan beranda.** Bagian lain tetap tampil dengan pesan galat terpisah.
6. **Lahan dan shift berada dalam satu alur.** Daftar lahan menjadi pintu masuk; detail lahan menampilkan shift berjalan beserta petugas yang belum keluar.
7. **Aksi lahan dipindahkan ke halaman detail.** Daftar tetap ringkas dan mudah dipindai.
8. **Riwayat shift menjadi halaman terpisah.** Daftar lahan fokus pada shift yang masih berjalan.
9. **Daftar petugas menampilkan status kehadiran.** “Sedang aktif” dihitung dari assignment pada shift terbuka.
10. **Logout dipusatkan di shell.** Halaman tab tidak menduplikasi logika konfirmasi dan sign-out.

## Fitur

### Beranda pengawas

- Identitas pengawas.
- Menu “Lahan & Shift”.
- Menu “Kelola Petugas”.
- Ringkasan jumlah lahan.
- Ringkasan lahan aktif.
- Ringkasan shift berjalan.
- Kapasitas dan okupansi per lahan.
- Pesan galat occupancy tanpa memblokir bagian lain.

### Daftar lahan & shift

- Statistik lahan: total, aktif, nonaktif.
- Daftar seluruh lahan, termasuk nonaktif.
- Kartu lahan menampilkan nama, kode, dan status aktif/nonaktif.
- Tombol tambah lahan.
- Navigasi ke detail lahan.
- Navigasi ke riwayat shift.
- Pull-to-refresh.

### Detail lahan & shift

- Identitas lahan: nama, kode, status, kapasitas.
- Status shift: terbuka/tertutup.
- Shift aktif beserta petugas yang belum keluar.
- Buka shift untuk lahan aktif.
- Tutup shift dengan catatan wajib.
- Ubah nama dan kapasitas.
- Aktifkan/nonaktifkan lahan.
- Hapus lahan.
- Tautan ke riwayat shift.

### Riwayat shift

- Daftar shift yang sudah ditutup.
- Urutan terbaru lebih dulu.
- Filter area.
- Filter tanggal.
- Ringkasan riwayat.
- Pull-to-refresh.

### Daftar petugas

- Daftar seluruh petugas, termasuk nonaktif.
- Status: aktif, nonaktif, sedang aktif.
- Tombol tambah petugas.
- Aksi ubah peran.
- Aksi atur password.
- Aksi aktifkan/nonaktifkan.
- Indikator petugas yang sedang bertugas.

## Alur

### Masuk ke konsol

1. Login SPV menghasilkan `SupervisorSignedIn`.
2. `EntryPoint` membuka `SupervisorShell`.
3. Shell menampilkan tab Beranda pada indeks 0.
4. Tab Lahan dan Petugas dibuka dari menu beranda atau bottom navigation.

### Beranda

1. `SupervisorHomeController.build` menjadwalkan `refresh()`.
2. Controller mengambil:
   - `GET /api/areas?include_inactive=true`
   - `GET /api/shifts?open_only=true`
   - `GET /api/sessions/occupancy`
3. Dua request pertama menentukan ringkasan lahan dan shift.
4. Request occupancy dipisah dalam `try/catch`; kegagalan disimpan di `occupancyError`.
5. `parkedByArea` dipetakan dari `areaId` ke `activeCount`.
6. `occupancyPercentOf` mengembalikan `null` bila kapasitas belum diisi.

### Lahan & shift

1. `AreasController.refresh()` mengambil seluruh lahan dan shift terbuka.
2. `AreasPage` menampilkan statistik dan kartu lahan.
3. Tap kartu membuka `AreaDetailPage`.
4. `AreaDetailPage` mencari shift terbuka dengan `openShiftOf(areaId)`.
5. Buka shift:
   - hanya untuk lahan aktif,
   - ditolak bila sudah ada shift terbuka,
   - `POST /api/shifts/open` dengan `parking_area_id`.
6. Tutup shift:
   - dialog catatan wajib,
   - `POST /api/shifts/{id}/close`.
7. Setiap aksi memanggil `refresh()` agar kartu dan shift langsung sinkron.

### Riwayat shift

1. `ShiftHistoryController.refresh()` mengambil `GET /api/shifts`.
2. `closed` menyaring `is_open == false` dan mengurutkan berdasarkan `endedAt` menurun.
3. `ShiftHistoryPage` menyaring lagi berdasarkan area dan tanggal.
4. Filter area dibangun dari area yang muncul di riwayat.
5. Tanggal awal pemilih dibatasi pada shift paling awal atau dua tahun ke belakang.

### Petugas

1. `OfficersController.refresh()` mengambil seluruh petugas.
2. Controller juga mengambil shift terbuka untuk membangun `onDutyOfficerIds`.
3. Kegagalan mengambil shift diabaikan; daftar petugas tetap tampil.
4. `OfficersPage` menampilkan status dan aksi per petugas.
5. Aksi CRUD didelegasikan ke `OfficersController`.
6. Petugas yang sedang aktif tidak bisa dinonaktifkan dari UI.

## Mengapa dibuat seperti ini

| Keputusan | Alasan |
|---|---|
| Tiga tab | Sesuai model mental pengawas: pantau, kelola lahan/shift, kelola orang. |
| Beranda sebagai pintu masuk | Ringkasan dan menu berada di satu tempat sebelum masuk ke daftar panjang. |
| Kapasitas opsional | Data kapasitas belum tentu diisi; angka default akan menyesatkan. |
| Occupancy gagal tidak fatal | Konsol tetap berguna walau endpoint tambahan belum tersedia. |
| Aksi lahan dan shift di halaman detail | Daftar lahan tetap ringkas; shift berjalan dan aksi destruktif tidak mudah tersentuh. |
| Riwayat shift terpisah | Mencegah daftar lahan dipenuhi data historis. |
| Filter riwayat di klien | Jumlah shift yang dimuat kecil dan endpoint tidak menyediakan filter area/tanggal. |
| Status petugas dari assignment | Tidak memerlukan endpoint kehadiran tambahan. |
| Logout di shell | Semua tab memiliki perilaku keluar yang sama. |

## Konsekuensi

### Positif

- Navigasi konsol konsisten dan mudah dipresentasikan.
- Beranda tetap dapat digunakan saat data kapasitas bermasalah.
- Aksi berisiko berada di halaman detail, bukan di daftar.
- Riwayat shift tidak mengganggu tampilan shift berjalan.

### Negatif / risiko

- Data lahan dan shift diambil ulang di beranda, daftar lahan, dan daftar petugas.
- Tidak ada pembaruan real-time; pengawas perlu pull-to-refresh.
- Riwayat shift difilter di klien setelah seluruh daftar diambil.
- Occupancy yang gagal hanya ditampilkan sebagai pesan, bukan data parsial.
- Perubahan peran/petugas tidak langsung terlihat oleh sesi petugas yang sedang berjalan.

## Framework dan library

| Library | Dipakai untuk |
|---|---|
| `flutter_riverpod` | `Notifier` untuk beranda, lahan, shift history, dan petugas. |
| `http` | Request ke endpoint area, shift, occupancy, dan officer. |
| `flutter` | Bottom navigation, dialog, date picker, daftar, dan form. |

Tidak ada library charting, realtime, atau state management tambahan; ringkasan ditampilkan sebagai angka dan daftar.

## File utama

### Shell dan beranda

- `lib/core/widgets/app_entry.dart`
- `lib/core/widgets/app_bottom_nav.dart`
- `lib/features/supervisor/home/presentation/pages/supervisor_home_page.dart`
- `lib/features/supervisor/home/presentation/providers/supervisor_home_controller.dart`

### Lahan dan shift

- `lib/features/supervisor/areas/presentation/pages/areas_page.dart`
- `lib/features/supervisor/areas/presentation/pages/area_detail_page.dart`
- `lib/features/supervisor/areas/presentation/providers/areas_controller.dart`
- `lib/features/supervisor/areas/presentation/widgets/area_form_dialog.dart`
- `lib/features/supervisor/areas/data/repositories/area_repository_impl.dart`
- `lib/features/supervisor/shifts/presentation/pages/shift_history_page.dart`
- `lib/features/supervisor/shifts/presentation/providers/shift_history_controller.dart`
- `lib/features/supervisor/shifts/data/repositories/shift_repository_impl.dart`

### Petugas

- `lib/features/supervisor/officers/presentation/pages/officers_page.dart`
- `lib/features/supervisor/officers/presentation/providers/officers_controller.dart`
- `lib/features/supervisor/officers/presentation/widgets/officer_form_dialog.dart`
- `lib/features/supervisor/officers/presentation/widgets/officer_password_dialog.dart`
- `lib/features/supervisor/officers/data/repositories/officer_repository_impl.dart`

### Pendukung

- `lib/core/entities/area.dart`
- `lib/core/entities/area_occupancy.dart`
- `lib/core/entities/shift.dart`
- `lib/core/entities/officer.dart`
- `lib/core/utils/formatters.dart`

## Cakupan pengujian

- `test/features/supervisor` — ringkasan konsol, tambah lahan, buka shift, dan tambah petugas.
