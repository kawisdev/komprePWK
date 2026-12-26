\name{validasi_kompre}
\alias{validasi_kompre}
\alias{export_powerbi}
\alias{export_tableau}
\alias{export_excel}
\title{Validasi dan ekspor hasil ujian ke folder lokal}
\usage{
validasi_kompre(hasil, jumlah_peserta = NULL)

export_powerbi(hasil, folder = getwd(), timpa = FALSE)

export_tableau(hasil, folder = getwd(), timpa = FALSE)

export_excel(hasil, folder = getwd(), timpa = FALSE)
}
\arguments{
\item{hasil}{Objek dari \code{\link{kompre}} versi 0.2.0 atau lebih baru.}
\item{jumlah_peserta}{Opsional. Jumlah peserta Finished yang diharapkan.}
\item{folder}{Folder induk keluaran lokal. Hindari folder kode dan sumber data.}
\item{timpa}{Gunakan TRUE untuk mengganti keluaran lama dengan nama yang sama.}
}
\description{Memeriksa identitas, jumlah per kelas, pasangan soal dan CPL, skor,
bobot, kontribusi dan kelulusan. Setiap ekspor mengulang pemeriksaan sebelum menulis.}
\details{
Power BI memakai tujuh CSV privat dalam 01_Master_Data untuk satu tahun ujian.
Impor NIM dan ID_AIKEN sebagai teks. CSV menggunakan UTF-8 dan titik desimal.
Data Tableau hanya berupa agregat seluruh kelas dalam 03_Tableau_Public.
Template distribusi durasi memerlukan 0 sampai 75 menit. Durasi kosong atau
tidak terbaca menghentikan ekspor Tableau. Periksa risiko identifikasi kelompok
kecil dan urutan AIKEN sebelum publikasi.
Excel menghasilkan rekap privat dalam 05_Distribusi_Icksan dan pemeriksaan
internal dalam 06_Validasi. Tidak ada pengiriman otomatis.
}
\value{Validasi mengembalikan ringkasan satu baris atau menghentikan proses.
Ekspor mengembalikan vektor lokasi berkas bernama secara tak terlihat.}
\examples{
\dontrun{
h <- kompre(2026, 70)
validasi_kompre(h)
export_powerbi(h, "keluaran")
export_tableau(h, "keluaran")
export_excel(h, "keluaran")
}
}
