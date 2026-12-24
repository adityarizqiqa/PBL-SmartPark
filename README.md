# PBL-SmartPark

Sistem verifikasi check-in dan check-out parkir motor mahasiswa berbasis QR KTM
dan pengenalan plat nomor kendaraan.

## Struktur

| Folder | Isi |
|---|---|
| `backend/` | API FastAPI + SQLAlchemy + SQLite |
| `ml/` | Model deteksi plat dan OCR |
| `mobile_unslopped/` | **Aplikasi Android final** yang diuji QA (versi 0.2.0-beta.1+2) |
| `mobile/` | Salinan pengembangan aplikasi mobile |
| `mobile_html/` | Prototipe HTML untuk video panduan |
| `video/` | Video panduan Remotion (sumber visual: `mobile_html/`) |
| `pmpl/` | Manajemen proyek, test case, dan dokumentasi QA |
| `laporan_akhir/` | Laporan akhir, dokumen PMPL, poster, dan aset rilis |
| `docs/` | Dokumen perencanaan dan integrasi |

## Menjalankan aplikasi

```bash
cd mobile_unslopped
flutter pub get
flutter run --dart-define=API_BASE_URL=https://smartpark.bold-fox.nyc.boxd.sh
```

Untuk emulator dengan backend lokal:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Build APK:

```bash
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```

## Menjalankan backend

```bash
cd backend
python -m venv .venv
.venv/Scripts/activate
pip install -r requirements.txt
cp .env.example .env
python -m app.seed --reset
python -m app
```

Dokumentasi API: <http://127.0.0.1:8000/docs>

## Akun uji

Data awal dibuat oleh `python -m app.seed --reset`. Kata sandi mengikuti data
seed demonstrasi pada `backend/app/seed.py`.

| Peran | Nama | Lahan |
|---|---|---|
| Petugas gerbang | Budi Santoso | POS-UTAMA |
| Petugas gerbang | Sari Wulandari | POS-UTAMA |
| Petugas gerbang | Agus Prasetyo | POS-FT |
| Pengawas (SPV) | Dewi Kartika | — |

## Rilis

- Tag: `milestone-3`
- APK: `M3_TI-3E_SmartPark.apk` pada halaman release GitHub
- Backend: commit `2dd7933`
- APK release masih ditandatangani debug key untuk uji internal/demo.

## ML

- [`ml/ocr-tf/`](ml/ocr-tf/) — OCR CNN-2D + TCN + CTC untuk mobile (TFLite FP16)
- [`ml/ocr/`](ml/ocr/) — eksperimen PARSeq (pembanding riset)
- [`ml/deteksi-plat/`](ml/deteksi-plat/) — detektor plat YOLOv8n
