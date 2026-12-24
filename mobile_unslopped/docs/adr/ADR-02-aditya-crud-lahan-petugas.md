# ADR-02 — CRUD Lahan dan CRUD Petugas

| Item | Nilai |
|:----|:----------------|
| Status | Implemented |
| Pemilik presentasi | Aditya |
| Modul | `features/supervisor/areas`, `features/supervisor/officers` |
| Tanggal | 2026-12-16 |

## Konteks

Pengawas perlu mengelola dua master data:

- **Lahan parkir** — kode, nama, kapasitas, dan status aktif.
- **Akun petugas** — identitas, peran, kata sandi, dan status aktif.

Keduanya dipakai oleh alur operasional lain. Lahan menjadi target shift dan sesi parkir; petugas menjadi aktor check-in/check-out. Karena itu, perubahan master data tidak boleh merusak data historis.

Backend menyediakan:

- `GET/POST /api/areas`, `PATCH/DELETE /api/areas/{id}`
- `GET/POST /api/officers`, `PATCH /api/officers/{id}`
- `GET /api/shifts?open_only=true` untuk mengetahui petugas yang sedang bertugas

## Keputusan

1. **Satu repository per aggregate.** `AreaRepository` dan `OfficerRepository` memisahkan kontrak domain dari HTTP.
2. **Controller mengembalikan pesan galat, bukan melempar exception ke UI.** Method CRUD mengembalikan `Future<String?>`; `null` berarti sukses.
3. **Setiap mutasi diikuti `refresh()`.** Daftar diambil ulang dari server agar state tidak menyimpang dari sumber kebenaran.
4. **Form mengembalikan value object.** `AreaFormDialog` mengembalikan `AreaFormValue`; `OfficerFormDialog` mengembalikan `OfficerFormValue`.
5. **Kode lahan tidak dapat diubah saat edit.** Backend tidak menyediakan penggantian kode.
6. **Penghapusan lahan dijaga di klien.** Lahan yang masih punya shift terbuka ditolak lebih awal dengan pesan yang jelas; backend tetap menjadi penjaga terakhir.
7. **Nonaktifkan, bukan hapus, untuk data yang sudah dipakai.** `is_active` dipakai agar riwayat sesi/shift tetap valid.
8. **Kata sandi bersifat write-only.** Daftar petugas hanya menerima `has_password`; kata sandi lama tidak pernah dibaca.
9. **Status “sedang bertugas” dihitung dari shift terbuka.** `OfficersController` mengumpulkan `assignment.officerId` yang belum `leftAt`.
10. **Petugas yang sedang bertugas tidak bisa dinonaktifkan dari klien.** Kontrol ini mencegah akun aktif kehilangan akses di tengah shift.

## Fitur

### Lahan

- Daftar seluruh lahan, termasuk yang nonaktif.
- Tambah lahan: kode, nama, kapasitas.
- Ubah nama dan kapasitas.
- Aktifkan/nonaktifkan lahan.
- Hapus lahan.
- Penolakan nonaktif/hapus bila masih ada shift terbuka.
- Penolakan hapus dari backend bila lahan sudah punya riwayat; ditampilkan sebagai dialog.
- Statistik jumlah lahan, aktif, dan nonaktif.

### Petugas

- Daftar seluruh petugas, termasuk yang nonaktif.
- Tambah petugas: NIP (opsional), nama, nomor HP (opsional), peran, kata sandi.
- Ubah peran petugas gerbang ↔ pengawas.
- Atur ulang kata sandi.
- Aktifkan/nonaktifkan akun.
- Indikator `Aktif`, `Nonaktif`, dan `Sedang aktif`.
- Pencegahan nonaktifkan petugas yang sedang bertugas.

## Alur

### Lahan

1. `AreasController.build` menjadwalkan `refresh()`.
2. `refresh()` mengambil `GET /api/areas?include_inactive=true`, lalu `GET /api/shifts?open_only=true`.
3. `AreaDetailPage` mencocokkan shift terbuka ke lahan lewat `openShiftOf(areaId)`.
4. Tambah/ubah:
   - Dialog mengembalikan `AreaFormValue`.
   - Controller memanggil repository.
   - Controller memanggil `refresh()`.
   - UI menampilkan snackbar sukses atau pesan galat.
5. Hapus:
   - Klien menolak bila `hasOpenShift(area.id)`.
   - `DELETE /api/areas/{id}` dipanggil.
   - Bila backend menolak karena riwayat, alasan ditampilkan dalam dialog, bukan snackbar.
6. Aktif/nonaktif:
   - Klien menolak nonaktif bila ada shift terbuka.
   - `PATCH /api/areas/{id}` dengan `is_active`.

### Petugas

1. `OfficersController.refresh()` mengambil `GET /api/officers?include_inactive=true`.
2. Controller juga mengambil shift terbuka untuk membangun `onDutyOfficerIds`.
3. Kegagalan mengambil shift diabaikan agar daftar petugas tetap tampil.
4. Tambah petugas:
   - Form memvalidasi nama, kata sandi minimal 6 karakter, dan peran.
   - `POST /api/officers` dengan `employee_no`, `name`, `phone`, `role`, `password`.
5. Ubah data:
   - `PATCH /api/officers/{id}` hanya mengirim field yang berubah (`password`, `is_active`, atau `role`).
6. Nonaktifkan:
   - Klien menolak bila petugas sedang bertugas.
   - `PATCH` dengan `is_active=false`.

## Mengapa dibuat seperti ini

| Keputusan | Alasan |
|---|---|
| Repository + controller terpisah | Presentasi tidak menyentuh HTTP; controller menjadi tempat aturan alur. |
| Error dikembalikan sebagai `String?` | Dialog cukup menampilkan pesan; tidak perlu `try/catch` di setiap tombol. |
| Refresh setelah mutasi | Menghindari state lokal yang berbeda dari server, terutama setelah perubahan dari perangkat lain. |
| Kode lahan immutable | Kode dipakai sebagai identitas pos; backend tidak menyediakan perubahan kode. |
| Soft deactivate | Riwayat shift/sesi harus tetap merujuk lahan dan petugas yang valid. |
| Guard di klien | Pesan lebih cepat dan spesifik; backend tetap memegang aturan final. |
| Password write-only | Mengurangi risiko kata sandi terbaca di UI/log; `has_password` cukup untuk status. |
| On-duty dari shift terbuka | Tidak perlu endpoint khusus; data assignment sudah tersedia di shift. |
| Nonaktifkan diblokir saat bertugas | Mencegah petugas kehilangan akses saat masih memegang sesi aktif. |

## Konsekuensi

### Positif

- Master data dikelola dari satu tempat.
- Data historis tetap utuh karena penghapusan keras dibatasi.
- Pesan galat dapat ditampilkan langsung di dialog/snackbar.
- UI dan aturan alur terpisah dari detail HTTP.

### Negatif / risiko

- Setiap mutasi menambah satu putaran request `refresh`.
- Daftar lahan/petugas diambil seluruhnya; belum ada paginasi.
- Guard klien dapat berbeda dari aturan backend bila backend berubah.
- Perubahan peran tidak langsung memaksa sesi petugas keluar.
- Penghapusan lahan yang punya riwayat hanya bisa diselesaikan dengan menonaktifkan lahan.

## Framework dan library

| Library | Dipakai untuk |
|---|---|
| `flutter_riverpod` | `Notifier` untuk `AreasController` dan `OfficersController`. |
| `http` | Request `GET`, `POST`, `PATCH`, `DELETE` lewat `ApiClient`. |
| `flutter` | Form, dialog modal, dropdown peran, validasi, snackbar. |

Repository mengandalkan `ApiException → Failure`; tidak ada code generation, ORM, atau state management tambahan.

## File utama

### Lahan

- `lib/features/supervisor/areas/domain/repositories/area_repository.dart`
- `lib/features/supervisor/areas/data/repositories/area_repository_impl.dart`
- `lib/features/supervisor/areas/presentation/providers/areas_controller.dart`
- `lib/features/supervisor/areas/presentation/widgets/area_form_dialog.dart`
- `lib/features/supervisor/areas/presentation/pages/areas_page.dart`
- `lib/features/supervisor/areas/presentation/pages/area_detail_page.dart`

### Petugas

- `lib/features/supervisor/officers/domain/repositories/officer_repository.dart`
- `lib/features/supervisor/officers/data/repositories/officer_repository_impl.dart`
- `lib/features/supervisor/officers/presentation/providers/officers_controller.dart`
- `lib/features/supervisor/officers/presentation/widgets/officer_form_dialog.dart`
- `lib/features/supervisor/officers/presentation/widgets/officer_password_dialog.dart`
- `lib/features/supervisor/officers/presentation/pages/officers_page.dart`

### Pendukung

- `lib/core/network/api_client.dart`
- `lib/core/network/endpoints.dart`
- `lib/core/utils/validators.dart`
- `lib/core/entities/area.dart`
- `lib/core/entities/officer.dart`
- `lib/core/entities/shift.dart`
- `lib/core/entities/assignment.dart`

## Cakupan pengujian

- `test/features/supervisor` — ringkasan konsol, tambah lahan, buka shift, dan tambah petugas.
