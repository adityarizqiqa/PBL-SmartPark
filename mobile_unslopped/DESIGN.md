# SmartPark Kampus: arah visual

Dokumen ini menetapkan arah dan alasan keputusan visual aplikasi mobile.
Filter antislop diterapkan di atas dokumen ini.

Reading this as: aplikasi operasional parkir kampus untuk petugas gerbang dan
pengawas, dengan bahasa visual tenang dan padat informasi, dial
ENERGY 1 / RHYTHM 1 / MOTION 1.

## Identitas

- Biru navy kampus sebagai warna utama, bukan gradien dekoratif.
- Satu aksen: biru terang untuk aksi utama dan indikator progres.
- Netral abu-biru untuk latar dan garis; teks memakai tiga tingkat tinta.

## Peran warna

| Peran | Token | Alasan |
|---|---|---|
| Aksi utama | `spPrimary` | Kontras 12.67:1 dengan teks putih |
| Aksen interaktif | `spPrimary600` | Aksi sekunder seperti check-out |
| Teks utama | `spInk`, `spInk2` | Informasi yang dibaca pertama |
| Teks sekunder | `spInk3` | Label, metadata (4.76:1 di putih) |
| Latar tint | `spTint1..3` | Tiga tingkat saja; tidak ada tint tambahan |
| Status | `spSuccess`, `spWarn`, `spDanger` + latar masing-masing | Status selalu disertai teks, bukan warna saja |

Tint duplikat (`spTint4`, `spTint5`, `spInfo*`) dihapus; pemakaian lama
diarahkan ke tiga tint yang tersisa.

## Tipografi

Skala: 12 untuk label, 13 sampai 15 untuk isi, 18 untuk judul kartu, 20 sampai
24 untuk angka ringkasan. Tidak ada label kapital bertracking lebar sebagai
judul seksi; judul seksi memakai huruf biasa 15/700.

## Bentuk dan elevasi

- Radius dari token: `sm` 8, `md` 12, `lg` 16, `xl` 24, `pill`.
- Hanya dialog (`AppModalDialog`) yang memakai bayangan. Semua permukaan lain
  memakai garis 1 px `spBorder`; kartu tidak mengambang.
- Gradien hanya dipakai bila punya fungsi yang tertulis:
  - scrim gelap pada bingkai kamera, agar kontrol putih tetap terbaca;
  - glow tipis pada garis pindai KTM, satu-satunya animasi.

## Komposisi

- Beranda pengawas: identitas, menu berisi dua tujuan, ringkasan tiga angka
  dalam satu panel, lalu kapasitas per lahan.
- Lahan dan Petugas: satu panel ringkasan di atas daftar; tidak ada baris kartu
  statistik yang identik dan tidak ada kartu informasi dekoratif.
- Angka yang tidak tersedia tidak ditampilkan. Kapasitas lahan hanya muncul
  setelah pengawas mengisinya; tidak ada kapasitas default.
