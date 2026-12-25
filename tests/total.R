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
