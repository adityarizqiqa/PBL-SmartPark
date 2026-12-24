# ADR-03 — Check-In, Check-Out, dan ALPR On-Device

| Item | Nilai |
|:----|:----------------|
| Status | Implemented |
| Pemilik presentasi | Radit |
| Modul | `features/session_ops`, `core/alpr` |
| Tanggal | 2026-12-16 |

## Konteks

Petugas gerbang harus mencatat kendaraan masuk dan keluar secepat mungkin, dengan bukti identitas dan plat yang dapat diverifikasi.

Kendala operasional:

- Koneksi di gerbang bisa lambat atau tidak stabil.
- Plat kendaraan dapat kotor, miring, atau tertutup.
- Kesalahan plat saat check-in harus bisa dikoreksi tanpa membatalkan seluruh alur.
- Check-out perlu membandingkan plat keluar dengan plat masuk dan menyimpan bukti foto.

Backend menyediakan:

- `POST /api/sessions/check-in` (multipart, foto opsional)
- `GET /api/sessions/lookup` → plat persis, plat mirip, lalu NIM
- `GET /api/sessions/{id}` dan `GET /api/sessions/{id}/photo/{side}`
- `POST /api/sessions/{id}/check-out` (multipart)
- `POST /api/sessions/{id}/reject`
- `POST /api/sessions/{id}/void`

## Keputusan

1. **ALPR dijalankan di perangkat** memakai dua model TFLite:
   - `assets/ml/plate_detector.tflite` — deteksi plat.
   - `assets/ml/plate_ocr.tflite` — pembacaan karakter plat.
2. **Deteksi dan OCR memakai pipeline Dart murni** di `core/alpr/plate_pipeline.dart`, tanpa server.
3. **Kamera hanya satu yang aktif pada satu waktu.** Perpindahan step menstop kamera sebelumnya sebelum menginisialisasi kamera berikutnya.
4. **QR KTM memakai `mobile_scanner`; plat memakai `camera`.** Keduanya dipisah karena kebutuhan frame berbeda.
5. **Setiap hasil otomatis dapat dikoreksi manual.**
   - NIM dari QR dapat diedit.
   - Plat hasil OCR dapat diedit lewat “Koreksi Plat Manual”.
   - Bila kamera/ML gagal, petugas dapat mengetik plat.
6. **Check-in memiliki empat state:** `ktm`, `manualNim`, `plate`, `confirm`.
7. **Verifikasi manual check-out wajib disertai catatan.** Plat yang berbeda tidak boleh dilepas tanpa jejak audit.
8. **Check-out memakai satu gerbang keputusan:**
   - Plat sama → `status=matched`, `match_method=plate_exact`.
   - Plat berbeda → dialog manual, `status=manual_verified`, catatan wajib.
9. **Tolak check-out tidak menutup sesi.** `reject` hanya mencatat penolakan; sesi tetap aktif.
10. **Void membatalkan sesi check-in yang salah.** Setelah void, state pencarian dibersihkan.

## Fitur

### Check-in

- Scan QR/barcode KTM untuk mengisi NIM.
- Input NIM manual dengan centang verifikasi KTM fisik.
- Edit NIM setelah terisi.
- Scan plat dari kamera belakang.
- OCR plat on-device dan normalisasi format.
- Koreksi plat manual.
- Pratinjau foto dan ambil ulang.
- Konfirmasi NIM, plat, pos, dan waktu.
- Submit multipart beserta foto plat.
- Dialog sukses dan reset form.
- Penanganan galat validasi, jaringan, dan bentrok 409.

### Check-out

- Pintu masuk kamera untuk scan plat.
- Lookup sesi aktif berdasarkan plat.
- Daftar kandidat bila plat mirip.
- Pencarian manual berdasarkan plat atau NIM.
- Perbandingan plat masuk vs plat keluar.
- Perbandingan foto check-in vs foto keluar.
- Centang pemeriksaan KTM sebelum konfirmasi.
- Check-out normal bila plat sama.
- Verifikasi manual dengan catatan wajib bila plat berbeda.
- Tolak check-out.
- Void check-in.
- Ambil ulang foto keluar.

## Alur

### Check-in

1. Layar dibuka pada step `ktm`.
2. `MobileScanner` membaca QR. NIM terisi otomatis.
3. Petugas dapat:
   - lanjut ke scan plat, atau
   - membuka input NIM manual dan mencentang verifikasi KTM fisik.
4. Pada step plat, `CameraController` diinisialisasi.
5. Shutter:
   - `takePicture()`
   - `pausePreview()`
   - baca bytes file
   - `PlateRecognizer.recognize(bytes)`
6. Hasil OCR dinormalisasi dengan `Validators.normalizePlate`, lalu ditampilkan.
7. Petugas dapat mengoreksi plat sebelum lanjut.
8. Step konfirmasi menampilkan NIM, plat, pos, dan waktu.
9. Submit memanggil `SessionRepository.checkIn`:
   - `POST /api/sessions/check-in`
   - field `nim`, `plate`, foto `photo`
10. Sukses menampilkan dialog sesi dan tombol selesai.

### Check-out

1. `CheckOutScanPage` membuka kamera.
2. Shutter menjalankan pipeline ALPR yang sama.
3. Plat hasil OCR dipakai untuk `GET /api/sessions/lookup`.
4. Hasil lookup:
   - `session != null` → langsung buka `CheckOutPage`.
   - `candidates` tidak kosong → petugas memilih kandidat, lalu `GET /api/sessions/{id}`.
   - kosong → tampilkan pesan dan opsi pencarian manual.
5. `CheckOutPage` menampilkan:
   - data sesi,
   - foto check-in,
   - kamera/foto keluar,
   - perbandingan plat.
6. Petugas mencentang pemeriksaan KTM.
7. Bila plat sama:
   - `checkOut(status: 'matched', matchMethod: 'plate_exact')`.
8. Bila plat berbeda:
   - dialog manual meminta catatan,
   - `checkOut(status: 'manual_verified', note: ...)`.
9. `reject` dan `void` memakai dialog catatan masing-masing.

## Pipeline ALPR

### Deteksi plat

- Decode JPEG/image dan terapkan orientasi EXIF.
- Resize letterbox ke `1280 × 1280`.
- Normalisasi RGB ke `0..1`, padding `114/255`.
- Jalankan model detektor.
- Output `5 × 33600` anchor:
  - `cx`, `cy`, `w`, `h`, `confidence`.
- Filter confidence `< 0.40`.
- Non-maximum suppression dengan IoU `0.45`.
- Kembalikan bounding box ke koordinat gambar asli.

### OCR plat

- Crop plat dengan padding `8%`.
- Konversi grayscale BT.601.
- Crop tinggi bila rasio terlalu lebar.
- CLAHE untuk kontras lokal.
- Resize ke `192 × 48`.
- Normalisasi ke `0..1`.
- Jalankan model OCR.
- Greedy CTC decode:
  - 48 timestep,
  - vocabulary 37,
  - blank index 0.
- Hitung confidence rata-rata token.
- Validasi format dengan regex `^[A-Z]{1,2}[0-9]{1,4}[A-Z]{1,3}$`.

## Mengapa dibuat seperti ini

| Keputusan | Alasan |
|---|---|
| ALPR on-device | Tidak bergantung pada koneksi gerbang; hasil keluar tanpa round-trip server. |
| Dua model terpisah | Deteksi lokasi plat dan pembacaan karakter punya input/preprocessing berbeda. |
| Pipeline Dart murni | Mudah diuji tanpa platform channel dan konsisten di Android/iOS. |
| Satu kamera aktif | Menghindari konflik resource dan mempercepat inisialisasi kamera. |
| QR untuk KTM | NIM dapat diisi tanpa mengetik dan lebih tahan salah input. |
| Fallback manual selalu ada | OCR dan QR tidak selalu berhasil; petugas tetap bisa menyelesaikan transaksi. |
| Normalisasi plat | Menyatukan format `B 1234 XYZ`, `b1234xyz`, dan hasil OCR. |
| Dua status check-out | Perbedaan plat adalah risiko operasional; harus terlihat di data, bukan disamarkan. |
| Catatan wajib pada manual | Menjaga audit atas pelepasan kendaraan yang tidak cocok. |
| Reject ≠ void | Menolak keluar berbeda dari membatalkan sesi masuk yang salah. |

## Konsekuensi

### Positif

- Check-in/check-out tetap berjalan tanpa koneksi untuk bagian OCR.
- Petugas tidak perlu mengetik plat bila hasil deteksi bagus.
- Setiap penyimpangan plat memiliki status dan catatan.
- Bukti foto masuk dan keluar tersimpan.

### Negatif / risiko

- Ukuran APK bertambah karena dua model TFLite.
- Inference membutuhkan CPU/RAM; perangkat kelas bawah lebih lambat.
- Akurasi bergantung pada pencahayaan, sudut, dan kebersihan plat.
- Interpreter TFLite hidup selama provider aktif dan tidak ditutup otomatis.
- Unggah check-in/check-out tetap membutuhkan jaringan.
- Model hanya untuk inferensi; tidak ada pembelajaran on-device.

## Framework dan library

| Library | Dipakai untuk |
|---|---|
| `camera` | Preview, ambil foto plat, torch, lifecycle kamera. |
| `mobile_scanner` | Membaca QR/barcode KTM. |
| `tflite_flutter` | Menjalankan model detektor dan OCR. |
| `image` | Decode, resize, rotasi EXIF, grayscale, resize OCR. |
| `flutter_riverpod` | State alur check-in/check-out dan provider `PlateRecognizer`. |
| `http` | Multipart check-in/check-out dan lookup sesi. |

## File utama

- `lib/features/session_ops/presentation/pages/check_in_page.dart`
- `lib/features/session_ops/presentation/pages/check_in_step_ktm.dart`
- `lib/features/session_ops/presentation/pages/check_in_step_manual_nim.dart`
- `lib/features/session_ops/presentation/pages/check_in_step_plate.dart`
- `lib/features/session_ops/presentation/pages/check_in_step_confirm.dart`
- `lib/features/session_ops/presentation/pages/check_out_scan_page.dart`
- `lib/features/session_ops/presentation/pages/check_out_page.dart`
- `lib/features/session_ops/presentation/pages/check_out_lookup.dart`
- `lib/features/session_ops/presentation/pages/check_out_verification.dart`
- `lib/features/session_ops/presentation/pages/check_out_dialogs.dart`
- `lib/features/session_ops/data/repositories/session_repository_impl.dart`
- `lib/core/alpr/plate_recognizer.dart`
- `lib/core/alpr/plate_pipeline.dart`
- `lib/core/network/api_client.dart`
- `lib/core/utils/validators.dart`
- `assets/ml/plate_detector.tflite`
- `assets/ml/plate_ocr.tflite`

## Cakupan pengujian

- `test/features/session_ops` — check-in sukses, galat jaringan, dan bentrok 409.
- `test/widget_test.dart` — alur check-in dan check-out.
