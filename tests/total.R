library(komprePWK)
# Data sintetis. Peserta pertama lulus tepat di batas meski CPL7 nol.
d <- data.frame("Last name" = c("001","002","003"), "First name" = LETTERS[1:3],
                "Email address" = paste0(1:3,"@example.org"), Status = "Finished",
                "Grade/10.00" = c("6","5.90","7"), check.names = FALSE)
for (i in 1:100) d[[sprintf("Q. %d /0.10", i)]] <- ifelse(i <= c(60,59,70), "0.10", "0")
d[1,105] <- "-"
m <- paste(sprintf("%03d,CPL%d,x", 1:100, as.integer(ceiling((1:100)*7/100))), collapse = "\n")
src <- list(data = list(A = d), csv = paste("ID_AIKEN,CPL,Pertanyaan",m,sep = "\n"))
x <- komprePWK:::olah(src,60)
y <- komprePWK:::olah(src,70)
stopifnot(identical(x$mahasiswa$Status, c("Lulus","Tidak lulus","Lulus")),
          identical(y$mahasiswa$Status, c("Tidak lulus","Tidak lulus","Lulus")),
          x$mahasiswa$CPL7[1] == 0, nrow(x$cpl) == 21, nrow(x$butir) == 300,
          all(x$validasi$Selisih == 0), sum(x$cpl$Jumlah_Strip) == 1,
          identical(x$cpl,y$cpl))
gagal <- function(expr) inherits(try(expr, silent = TRUE), "try-error")
stopifnot(gagal(kompre(2026,-1)), gagal(kompre(2026,101)), gagal(kompre(2026,60,"cpl")))
rusak <- src
rusak$data$A[1,5] <- "7"
stopifnot(gagal(komprePWK:::olah(rusak,60)))
rusak <- src
rusak$csv <- sub("001,", "002,", src$csv)
stopifnot(gagal(komprePWK:::olah(rusak,60)))

# Buat semua masukan pengujian saat dijalankan, tanpa koneksi atau data riil.
src$data$A$Duration <- c("43 mins 37 secs", "1 hour", "00:59:59")
h <- komprePWK:::olah(src, 60)
h$tahun <- 2027L
class(h) <- "hasil_kompre"
stopifnot(validasi_kompre(h, 3)$Status == "SESUAI",
          gagal(validasi_kompre(h, 4)), identical(h$kelulusan, h$mahasiswa),
          all(h$mahasiswa$Durasi_Detik == c(2617, 3600, 3599)))
for (field in c("NIM","Email","CPL1","Nilai_Total","Status","Bobot_CPL1","Kontribusi_CPL2")) {
  z <- h
  z$mahasiswa[[field]][1] <- if (field %in% c("NIM","Email")) z$mahasiswa[[field]][2] else NA
  z$kelulusan <- z$mahasiswa
  stopifnot(gagal(validasi_kompre(z)))
}
z <- h
z$butir$ID_AIKEN[1] <- "002"
stopifnot(gagal(validasi_kompre(z)))
z <- h
z$peta$CPL[1] <- "CPL7"
dest <- tempfile()
stopifnot(gagal(export_excel(z, dest)), gagal(export_powerbi(z, dest)),
          gagal(export_tableau(z, dest)), gagal(export_excel(h, file.path(dest,"hasil"))),
          !dir.exists(dest))
p <- export_powerbi(h, dest)
a <- export_tableau(h, dest)
e <- export_excel(h, dest)
pub <- read.csv(a, check.names = FALSE)
stopifnot(length(p) == 7, nrow(read.csv(p["Fact_Jawaban"])) == 300,
          nrow(read.csv(p["Fact_Nilai_CPL"])) == 21,
          nrow(pub) == 118, sum(pub[["Jumlah peserta"]], na.rm = TRUE) == 6,
          !any(c("Nama","Email","NIM","Kelas","Pertanyaan") %in% names(pub)),
          !any(grepl("@", readLines(a))), length(e) == 2,
          identical(readxl::read_excel(e["rekap"])$NIM, h$mahasiswa$NIM),
          gagal(export_tableau(h, dest)), file.exists(export_tableau(h, dest, TRUE)))
unlink(dest, recursive = TRUE)
