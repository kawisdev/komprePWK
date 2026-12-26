# komprePWK

Paket R internal untuk Ujian Komprehensif PWK. Kelulusan memakai nilai total KULON pada skala 100. Nilai tepat pada batas dinyatakan lulus. Tidak ada ambang per CPL.

## Instalasi satu kali

Gunakan R 4.1 atau lebih baru. Sediakan token GitHub pribadi dengan izin Contents **Read-only** untuk repo data tahun terkait. Simpan sebagai GITHUB_PAT di ~/.Renviron pribadi dan buka ulang R. Jangan menyimpan token atau data peserta dalam repo paket.

```r
install.packages("remotes")
remotes::install_github("kawisdev/komprePWK", upgrade = "never")
```

## Penggunaan

```r
library(komprePWK)
hasil <- kompre(tahun = 2026, batas_lulus = 60)
print(hasil)
View(hasil$mahasiswa)
View(hasil$cpl)
View(hasil$validasi)
# Alternatif untuk ambang 70
# hasil <- kompre(2026, 70)
```

| Objek | Isi |
|---|---|
| mahasiswa | Identitas, Grade dari 10, Nilai_Total dari 100, CPL1–CPL7 dalam persen, Kontribusi_CPL1–7 dalam poin, batas dan status |
| cpl | Tujuh baris per mahasiswa. Tiap baris memuat jumlah soal, skor KULON, maksimum, capaian persen, kontribusi poin dan jumlah tanda minus |
| butir | ID soal, CPL, skor asli, penanda minus dan skor perhitungan |
| kelulusan | Nilai total, ambang dan keputusan |
| validasi | Perbandingan nilai asli dengan jumlah kontribusi dan selisih |
| rekap_kelas | Jumlah peserta, lulus, tidak lulus dan rata-rata nilai total serta setiap CPL |
| commit | Versi data GitHub yang dipakai |

Contoh jika 12 dari 14 soal benar, skor KULON CPL tersebut 1,20 dari 1,40. Capaiannya 85,71% dan kontribusinya 12 poin. Jumlahkan tujuh kontribusi tanpa pembulatan untuk memperoleh nilai total.

## Sumber dan pemeriksaan

Paket hanya melakukan GET ke GitHub. Setiap pemanggilan mengambil satu commit main di kawisdev/komprehensif-TAHUN. Berkas Excel sementara dihapus sesudah dibaca. Tidak ada penulisan ke sumber atau ekspor otomatis.

- hasil/Kompre KELAS TAHUN.xlsx, misalnya hasil/Kompre IUP 2026.xlsx. Tahun 2026 memerlukan A, B, C, D dan IUP.
- Mapping_Soal_CPL_TAHUN.csv dalam UTF-8 berisi ID_AIKEN 001–100, CPL1–CPL7 di kolom CPL dan Pertanyaan.
- Format KULON 100 soal, maksimum 0,10 per soal. Last name berisi NIM, First name berisi nama. Hanya Finished dihitung. Tanda minus dihitung nol dan ditandai. Skor kosong, duplikasi identitas, mapping tidak lengkap atau selisih total menghentikan analisis.

**Periksa urutan soal untuk tiap kelas.** Paket mengaitkan Q. 1 dengan 001 hingga Q. 100 dengan 100. Saat tampilan ujian diacak, pastikan nomor pada ekspor mengikuti urutan ID AIKEN. Kecocokan total belum membuktikan ketepatan rincian CPL.

## Validasi dan ekspor lokal (0.2.0)

Jalankan ulang kompre() setelah pembaruan. Parameter kedua adalah batas_lulus.
Pilih folder privat di luar repositori, terpisah untuk setiap tahun.

```r
library(komprePWK)
hasil <- kompre(2026, 70)
validasi_kompre(hasil, jumlah_peserta = 201)
tujuan <- file.path(path.expand("~"), "KUKODU", as.character(hasil$tahun))
powerbi <- export_powerbi(hasil, tujuan)
tableau <- export_tableau(hasil, tujuan)
excel <- export_excel(hasil, tujuan)
```

Jumlah peserta opsional dapat disesuaikan dengan daftar hadir. Tanpa target eksternal,
pemeriksaan memakai jumlah Finished per kelas saat impor. Setiap ekspor memvalidasi
ulang, menolak folder hasil dan menolak penggantian berkas kecuali timpa = TRUE.
Simpan hasil privat di lokasi terbatas. Jangan commit keluaran, token atau data ujian.

- **01_Master_Data** berisi tujuh CSV privat. Di Power BI gunakan UTF-8, koma sebagai
  pemisah dan titik desimal. Tetapkan NIM dan ID_AIKEN sebagai teks sebelum konversi.
  Hubungkan Dim_Mahasiswa dan Dim_Ujian ke ketiga tabel fakta melalui NIM dan Tahun.
  Hubungkan Dim_Soal ke Fact_Jawaban melalui ID_AIKEN. Hubungkan Dim_CPL ke
  Dim_Soal serta Fact_Nilai_CPL melalui CPL. Gunakan relasi satu ke banyak satu arah.
  Satu model ini untuk satu ujian. Jangan membuka CSV identitas langsung di Excel.
- **03_Tableau_Public** berisi Komprehensif_PWK_TAHUN.csv yang cocok dengan
  dashboard agregat. Tidak ada nama, NIM, email, teks soal, kunci atau rincian kelas.
  Periksa kelompok kecil sebelum publikasi. Durasi harus terbaca dalam rentang 0-75 menit.
- **05_Distribusi_Icksan** berisi Rekap_Nilai_TAHUN.xlsx dengan sheet Kelulusan dan CPL.
- **06_Validasi** berisi Validasi_Nilai_TAHUN.xlsx untuk pengelola saja.

Kelulusan memuat semua kolom mahasiswa termasuk waktu asli KULON, Durasi_Detik,
Benar_CPL1 sampai Benar_CPL7 dan Bobot_CPL1 sampai Bobot_CPL7 dalam persen.
Skor penuh dihitung sebagai jawaban benar. Skor parsial tetap masuk ke kontribusi.
Durasi dikenali dalam bahasa Inggris atau jam:menit:detik.
Tidak ada pengiriman, unggahan, atau publikasi otomatis.
