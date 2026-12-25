\name{kompre}
\alias{kompre}
\title{Analisis Ujian Komprehensif PWK}
\usage{kompre(tahun, batas_lulus, metode = "total")}
\arguments{
\item{tahun}{Tahun ujian empat digit.}
\item{batas_lulus}{Angka 0 sampai 100. Nilai tepat pada batas lulus.}
\item{metode}{Hanya \code{"total"}.}
}
\description{Membaca hasil ujian dari GitHub privat kawisdev dan memeriksa nilai sebelum menetapkan kelulusan.}
\details{Siapkan GITHUB_PAT dengan akses baca. Ekspor harus memiliki 100 butir bernilai maksimum 0,10 dan total maksimum 10. Pastikan nomor kolom sesuai ID AIKEN. Skor tanda minus dihitung nol dan ditandai. Hanya peserta Finished diproses.}
\value{Objek hasil_kompre dengan mahasiswa, cpl (tujuh baris per peserta), butir, kelulusan, validasi, rekap_kelas, batas_lulus, tahun dan commit.}
\examples{
\dontrun{
hasil <- kompre(2026, 60)
hasil$mahasiswa
hasil$cpl
}
}
