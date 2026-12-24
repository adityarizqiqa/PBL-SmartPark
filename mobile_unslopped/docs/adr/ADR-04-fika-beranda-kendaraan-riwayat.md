# ADR-04 — Beranda Petugas, Kendaraan Aktif, dan Riwayat Sesi

| Item | Nilai |
|:----|:----------------|
| Status | Implemented |
| Pemilik presentasi | Fika |
| Modul | `features/dashboard`, `features/vehicles`, `features/history` |
| Tanggal | 2026-12-16 |

## Konteks

Petugas gerbang membutuhkan tiga layar utama setelah login:

1. **Beranda** — ringkasan kondisi pos dan aksi cepat.
2. **Kendaraan aktif** — kendaraan yang masih parkir.
3. **Riwayat** — sesi yang sudah selesai maupun yang masih aktif.

Data berasal dari endpoint yang berbeda:

- `GET /api/sessions/dashboard`
- `GET /api/sessions/active`
- `GET /api/sessions/history`
- `GET /api/sessions/history/meta`

Riwayat dapat bertambah terus, sedangkan daftar kendaraan aktif biasanya hanya berisi kendaraan yang sedang di dalam lahan.

## Keputusan

1. **Setiap layar memiliki controller sendiri.** `DashboardController`, `VehiclesController`, dan `HistoryController` memisahkan state dan aksi.
2. **Beranda hanya menampilkan angka yang dikirim backend.** Tidak ada perhitungan kapasitas lokal.
3. **Kendaraan aktif disaring di klien.** Pencarian mencakup NIM, plat masuk, area, dan nama petugas.
4. **Riwayat memakai paginasi server.** `limit` default 20, maksimum 200.
5. **Daftar dan metadata riwayat diambil bersamaan.** `Future.wait` memastikan total dan jumlah halaman tersedia saat daftar dirender.
6. **Pencarian riwayat memakai debounce 400 ms.** Setiap ketikan tidak langsung menjadi request.
7. **Saringan status dan periode dijalankan di klien.** Endpoint riwayat hanya menerima `q`.
8. **Waktu ditampilkan dalam WIB tetap (UTC+7).** Tidak mengikuti zona perangkat.
9. **Detail kendaraan dan detail sesi memakai bottom sheet.** Daftar tetap menjadi konteks utama.
10. **Shell petugas mempertahankan state tab.** Beranda, kendaraan, dan riwayat berada dalam satu route shell.

## Fitur

### Beranda petugas

- Identitas petugas dan pos.
- Jumlah kendaraan sedang parkir.
- Jumlah check-in hari ini.
- Jumlah check-out hari ini.
- Daftar aktivitas terakhir.
- Tombol cepat check-in.
- Tombol cepat check-out.
- Navigasi ke kendaraan dan riwayat.
- Status loading dan galat dengan retry.

### Kendaraan aktif

- Daftar kendaraan yang masih parkir.
- Pencarian NIM, plat, area, atau petugas.
- Detail kendaraan dalam bottom sheet.
- Aksi langsung menuju check-out untuk kendaraan terpilih.
- FAB untuk check-out tanpa kendaraan terpilih.
- Empty state dan error state.

### Riwayat sesi

- Daftar sesi dengan paginasi.
- Pencarian teks.
- Saringan status: semua, sesuai, verifikasi manual.
- Saringan periode: semua, hari ini, kemarin, tanggal tertentu.
- Ringkasan jumlah sesi, matched, manual, dan aktif pada halaman saat ini.
- Detail sesi dalam bottom sheet.
- Tombol halaman sebelumnya/berikutnya.
- Pull-to-refresh.

## Alur

### Beranda

1. `OfficerHomePage` membaca `officerIdentityProvider` dan `dashboardControllerProvider`.
2. `DashboardController.build` menjadwalkan `refresh()`.
3. `GetHomeSummary` memanggil `GET /api/sessions/dashboard`.
4. Respons dipetakan ke `Dashboard`:
   - `active_now`
   - `checked_in_today`
   - `checked_out_today`
   - `recent`
5. `HomeSummary` mengekspos angka tersebut tanpa agregasi tambahan.
6. Tombol check-in/check-out memanggil callback dari shell.

### Kendaraan aktif

1. `VehiclesController.build` menjadwalkan `refresh()`.
2. `GET /api/sessions/active` dipetakan ke `ActiveVehicle`.
3. `VehiclesState.visible` menyaring daftar berdasarkan query.
4. Pencarian mencocokkan:
   - `nim`
   - `plateIn`
   - `areaName`
   - `checkedInBy`
5. Tap kartu membuka `VehicleDetailSheet`.
6. Aksi check-out memakai data kendaraan sebagai seed: NIM, plat masuk, waktu masuk, dan area.
7. FAB membuka alur scan check-out tanpa kendaraan terpilih.

### Riwayat

1. `HistoryController.build` menjadwalkan `refresh()`.
2. `GetHistoryPage` memaksa `limit` ke rentang `1..200` dan `offset >= 0`.
3. Repository memanggil `GET /api/sessions/history` dan `GET /api/sessions/history/meta` secara paralel.
4. Hasil digabung menjadi `HistoryPage`.
5. Perubahan query:
   - state diperbarui segera,
   - timer 400 ms dijalankan,
   - setelah timer selesai, halaman dimuat ulang dari offset 0.
6. Tombol berikutnya/sebelumnya memuat offset baru.
7. `visibleItems` menerapkan saringan status dan periode pada item halaman saat ini.
8. Detail sesi dibuka lewat `SessionDetailSheet`.

## Mengapa dibuat seperti ini

| Keputusan | Alasan |
|---|---|
| Controller per layar | State beranda, kendaraan, dan riwayat tidak saling mengganggu. |
| Beranda tanpa kapasitas | Endpoint dashboard tidak mengirim kapasitas; menampilkannya akan butuh request tambahan dan logika campuran. |
| Pencarian kendaraan di klien | Jumlah kendaraan aktif biasanya kecil; respons instan tanpa request tambahan. |
| Paginasi riwayat di server | Riwayat tumbuh terus; memuat semuanya tidak skalabel. |
| List + meta paralel | UI butuh total halaman untuk tombol navigasi; satu request saja tidak cukup. |
| Debounce 400 ms | Mengurangi beban backend dan mencegah hasil pencarian saling menimpa. |
| Filter status/periode di klien | Endpoint hanya menyediakan `q`; filter lokal menghindari perubahan kontrak backend. |
| WIB tetap | Laporan server dan tampilan petugas harus membaca jam yang sama di perangkat mana pun. |
| Bottom sheet untuk detail | Pengguna tidak kehilangan konteks daftar saat melihat detail. |
| Satu route shell | Perpindahan tab tidak membuang state beranda. |

## Konsekuensi

### Positif

- Tiga layar utama memiliki tanggung jawab yang jelas.
- Riwayat tetap ringan untuk data besar.
- Pencarian kendaraan terasa instan.
- Format waktu konsisten di seluruh perangkat.

### Negatif / risiko

- Saringan status/periode riwayat hanya berlaku pada halaman yang sedang dimuat, bukan seluruh dataset.
- Ringkasan riwayat juga dihitung dari halaman saat ini.
- Pencarian kendaraan memuat seluruh daftar aktif terlebih dahulu.
- Beranda tidak menampilkan kapasitas lahan.
- Refresh manual diperlukan untuk melihat perubahan dari perangkat lain.

## Framework dan library

| Library | Dipakai untuk |
|---|---|
| `flutter_riverpod` | `Notifier` untuk state dashboard, kendaraan, dan riwayat. |
| `http` | Request ke endpoint dashboard, kendaraan aktif, dan riwayat. |
| `flutter` | `RefreshIndicator`, bottom sheet, form pencarian, dan pagination bar. |

Tidak ada library paginasi atau caching tambahan; paginasi dan filter diimplementasikan langsung di controller.

## File utama

### Beranda

- `lib/features/dashboard/presentation/pages/officer_home_page.dart`
- `lib/features/dashboard/presentation/providers/dashboard_controller.dart`
- `lib/features/dashboard/presentation/widgets/operational_stats.dart`
- `lib/features/dashboard/presentation/widgets/recent_activity_section.dart`
- `lib/features/dashboard/presentation/widgets/gate_action_card.dart`
- `lib/features/dashboard/domain/entities/dashboard.dart`
- `lib/features/dashboard/domain/entities/home_summary.dart`
- `lib/features/dashboard/data/repositories/dashboard_repository_impl.dart`

### Kendaraan aktif

- `lib/features/vehicles/presentation/pages/vehicles_page.dart`
- `lib/features/vehicles/presentation/providers/vehicles_controller.dart`
- `lib/features/vehicles/presentation/widgets/vehicle_card.dart`
- `lib/features/vehicles/presentation/widgets/vehicle_detail_sheet.dart`
- `lib/features/vehicles/domain/entities/active_vehicle.dart`
- `lib/features/vehicles/data/repositories/vehicle_repository_impl.dart`

### Riwayat

- `lib/features/history/presentation/pages/history_page_view.dart`
- `lib/features/history/presentation/providers/history_controller.dart`
- `lib/features/history/presentation/widgets/history_header.dart`
- `lib/features/history/presentation/widgets/session_card.dart`
- `lib/features/history/presentation/widgets/session_detail_sheet.dart`
- `lib/features/history/domain/entities/history_item.dart`
- `lib/features/history/domain/entities/history_filter.dart`
- `lib/features/history/domain/entities/history_page.dart`
- `lib/features/history/domain/usecases/get_history_page.dart`
- `lib/features/history/data/repositories/history_repository_impl.dart`

### Pendukung

- `lib/core/widgets/app_entry.dart`
- `lib/core/utils/formatters.dart`
- `lib/core/network/endpoints.dart`

## Cakupan pengujian

- `test/features/dashboard` — statistik, banner galat, dan aksi cepat.
- `test/features/vehicles` — daftar, saring, kosong, galat, dan detail.
- `test/features/history` — paginasi, saring status, pencarian, dan galat.
