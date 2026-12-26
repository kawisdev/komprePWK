# Durasi Moodle dalam bahasa Inggris. Format lain tetap tersedia di Duration.
detik_kulon <- function(x) {
  vapply(tolower(x), function(s) {
    if (is.na(s) || !nzchar(trimws(s))) return(NA_real_)
    s <- trimws(s)
    if (grepl("^[0-9]+:[0-5][0-9]:[0-5][0-9]$", s))
      return(sum(as.numeric(strsplit(s, ":")[[1]]) * c(3600, 60, 1)))
    p <- "[0-9]+ *(hours?|hrs?|minutes?|mins?|seconds?|secs?)"
    if (nzchar(trimws(gsub(p, "", s)))) return(NA_real_)
    v <- regmatches(s, gregexpr(p, s))[[1]]
    sum(as.numeric(sub(" .*|[a-z]+", "", v)) *
          ifelse(grepl("h", v), 3600, ifelse(grepl("m", v), 60, 1)))
  }, numeric(1), USE.NAMES = FALSE)
}

validasi_kompre <- function(hasil, jumlah_peserta = NULL) {
  cek <- function(ok, pesan) {
    if (!isTRUE(all(ok))) stop(pesan, call. = FALSE)
  }
  sama <- function(x, y) {
    is.numeric(x) && length(x) == length(y) &&
      all(is.finite(x) & is.finite(y) & abs(x - y) < 1e-8)
  }
  h <- hasil
  cek(inherits(h, "hasil_kompre") && !is.null(h$peta) && !is.null(h$sumber_kelas),
      "Jalankan ulang kompre() dengan paket versi terbaru.")
  cek_argumen(h$tahun, h$batas_lulus, "total")
  m <- h$mahasiswa
  n <- nrow(m)
  kelas <- h$sumber_kelas
  cek(n > 0 && n == sum(kelas) && !anyDuplicated(names(kelas)) &&
        all(kelas > 0) && all(grepl("^[A-Z0-9_-]+$", names(kelas))) &&
        sama(as.numeric(table(factor(m$Kelas, levels = names(kelas)))), kelas),
      "Jumlah peserta per kelas berbeda dari sumber Finished.")
  if (h$tahun == 2026) cek(all(c("A","B","C","D","IUP") %in% names(kelas)),
                           "Kelas 2026 belum lengkap.")
  if (!is.null(jumlah_peserta)) cek(identical(as.numeric(n), as.numeric(jumlah_peserta)),
                                     "Jumlah peserta berbeda dari target.")
  cek(identical(h$kelulusan, m), "Kelulusan berbeda dari master.")
  cek(!anyNA(m[c("NIM","Nama","Kelas","Email")]) &&
        all(grepl("^[0-9]+$", m$NIM)) && all(nzchar(trimws(m$Nama))) &&
        all(grepl("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", m$Email)) &&
        !anyDuplicated(m$NIM) && !anyDuplicated(tolower(m$Email)),
      "Identitas tidak lengkap, NIM atau email tidak valid atau ganda.")
  ids <- sprintf("%03d", 1:100)
  cp <- paste0("CPL", 1:7)
  p <- h$peta
  cek(identical(p$ID_AIKEN, ids) && setequal(p$CPL, cp), "Pemetaan soal tidak lengkap.")
  b <- h$butir
  d <- h$cpl
  cek(nrow(b) == n * 100 && nrow(d) == n * 7, "Jumlah baris butir atau CPL salah.")
  urut <- function(df, kolom, kunci) {
    i <- match(df$NIM, m$NIM)
    j <- match(df[[kolom]], kunci)
    cek(!anyNA(i) && !anyNA(j) && !anyDuplicated((i - 1) * length(kunci) + j),
        "Kunci rincian hilang atau ganda.")
    df[order(i, j), , drop = FALSE]
  }
  b <- urut(b, "ID_AIKEN", ids)
  d <- urut(d, "CPL", cp)
  for (field in c("Nama", "Kelas")) {
    cek(identical(b[[field]], rep(m[[field]], each = 100)) &&
          identical(d[[field]], rep(m[[field]], each = 7)) &&
          identical(h$validasi[[field]], m[[field]]), "Identitas antartabel berbeda.")
  }
  cek(identical(b$Email, rep(m$Email, each = 100)) &&
        identical(h$validasi$Email, m$Email), "Email antartabel berbeda.")
  cek(identical(b$CPL, rep(p$CPL, n)), "CPL per butir berbeda dari mapping.")
  strip <- trimws(b$Skor_Asli) == "-"
  raw <- suppressWarnings(as.numeric(chartr(",", ".", ifelse(strip, "0", b$Skor_Asli))))
  cek(sama(b$Skor, raw) && all(raw >= 0 & raw <= 0.1) &&
        sama(raw * 100, round(raw * 100)) && identical(b$Tanda_Strip, strip),
      "Skor butir berbeda dari sumber atau di luar skala.")
  skor <- matrix(raw, nrow = n, byrow = TRUE)
  total <- rowSums(skor) * 10
  tanda <- matrix(strip, nrow = n, byrow = TRUE)
  cek(sama(h$validasi$Jumlah_Strip, rowSums(tanda)) &&
        sama(h$validasi$Grade, m$Grade), "Audit skor sumber berbeda.")
  cek(sama(m$Grade * 10, total) && sama(m$Nilai_Total, total) &&
        sama(b$Grade, rep(m$Grade, each = 100)) &&
        sama(m$Batas, rep(h$batas_lulus, n)) &&
        identical(m$Status, ifelse(m$Nilai_Total >= h$batas_lulus, "Lulus", "Tidak lulus")),
      "Total atau kelulusan berbeda dari nilai KULON.")
  cek(sama(h$validasi$Nilai_Asli_100, total) && sama(h$validasi$Total_CPL, total) &&
        identical(h$validasi$NIM, m$NIM) && all(h$validasi$Status == "SESUAI") &&
        sama(h$validasi$Selisih, rep(0, n)), "Audit nilai tidak sesuai.")
  for (k in cp) {
    ix <- p$CPL == k
    a <- d[d$CPL == k, ]
    w <- rep(sum(ix), n)
    poin <- rowSums(skor[, ix, drop = FALSE]) * 10
    benar <- rowSums(skor[, ix, drop = FALSE] == 0.1)
    cek(sama(a$Jumlah_Soal, w) && sama(a$Bobot_Persen, w) &&
          sama(a$Skor_KULON, poin / 10) && sama(a$Maksimum_KULON, w / 10) &&
          sama(a$Capaian_Persen, poin * 100 / w) && sama(a$Kontribusi_Poin, poin) &&
          sama(a$Jumlah_Strip, rowSums(tanda[, ix, drop = FALSE])) &&
          sama(a$Jumlah_Benar, benar) && sama(m[[paste0("Benar_", k)]], benar) &&
          sama(m[[paste0("Bobot_", k)]], w) && sama(m[[k]], a$Capaian_Persen) &&
          sama(m[[paste0("Kontribusi_", k)]], poin), paste("Rincian tidak sesuai:", k))
  }
  cek(sama(rowSums(m[paste0("Bobot_", cp)]), rep(100, n)) &&
        sama(rowSums(m[paste0("Kontribusi_", cp)]), total), "Total bobot atau kontribusi salah.")
  data.frame(Tahun = h$tahun, Peserta = n, Kelas = length(kelas), Soal = nrow(p),
             CPL = length(cp), Bobot_Persen = 100, Selisih_Maks = max(abs(h$validasi$Selisih)),
             Durasi_Tidak_Terbaca = sum(is.na(m$Durasi_Detik)), Status = "SESUAI")
}

# Tolak direktori sumber dan tautan yang mengarah ke sana sebelum menulis.
lokasi_ekspor <- function(folder, subfolder, nama, timpa) {
  stopifnot(is.character(folder), length(folder) == 1L, !is.na(folder), nzchar(folder),
            is.logical(timpa), length(timpa) == 1L, !is.na(timpa))
  aman <- function(p) {
    if (any(tolower(strsplit(chartr("\\", "/", p), "/", fixed = TRUE)[[1]]) %in%
            c("hasil", "..", ".git"))) stop("Tujuan ekspor tidak diizinkan.")
  }
  path <- file.path(path.expand(folder), subfolder)
  aman(path)
  parent <- path
  while (!dir.exists(parent)) {
    if (dirname(parent) == parent) stop("Tujuan tidak ditemukan.")
    parent <- dirname(parent)
  }
  aman(normalizePath(parent, mustWork = TRUE))
  if (!dir.exists(path) && !dir.create(path, recursive = TRUE, mode = "0700"))
    stop("Folder ekspor tidak dapat dibuat.")
  path <- normalizePath(path, mustWork = TRUE)
  aman(path)
  files <- file.path(path, nama)
  if (any(dir.exists(files)) || any(nzchar(Sys.readlink(files), keepNA = TRUE), na.rm = TRUE))
    stop("Tujuan berupa folder atau tautan.")
  if (!timpa && any(file.exists(files))) stop("Berkas sudah ada. Pilih folder lain atau timpa = TRUE.")
  files
}

simpan_csv <- function(tabel, folder, subfolder, timpa) {
  files <- lokasi_ekspor(folder, subfolder, paste0(names(tabel), ".csv"), timpa)
  for (i in seq_along(files)) {
    utils::write.csv(tabel[[i]], files[i], row.names = FALSE, na = "", fileEncoding = "UTF-8")
  }
  invisible(stats::setNames(files, names(tabel)))
}

export_powerbi <- function(hasil, folder = getwd(), timpa = FALSE) {
  validasi_kompre(hasil)
  m <- hasil$mahasiswa
  d <- hasil$cpl
  d$Tahun <- hasil$tahun
  b <- hasil$butir
  b$Tahun <- hasil$tahun
  m$Tahun <- hasil$tahun
  soal <- hasil$peta
  soal$Tahun <- hasil$tahun
  cp <- paste0("CPL", 1:7)
  tabel <- list(
    Dim_Mahasiswa = m[c("NIM","Nama","Email","Kelas")],
    Dim_Ujian = data.frame(Tahun = hasil$tahun, Batas = hasil$batas_lulus),
    Dim_Soal = soal,
    Dim_CPL = data.frame(CPL = cp, Label = paste("CPL", 1:7)),
    Fact_Jawaban = b[c("Tahun","NIM","ID_AIKEN","Skor","Tanda_Strip")],
    Fact_Nilai_CPL = d[c("Tahun","NIM","CPL","Jumlah_Soal","Jumlah_Benar",
                         "Bobot_Persen","Capaian_Persen","Kontribusi_Poin")],
    Fact_Hasil = m[c("Tahun","NIM","Grade","Nilai_Total","Batas","Status",
                     "Started","Completed","Duration","Durasi_Detik")]
  )
  simpan_csv(tabel, folder, "01_Master_Data", timpa)
}

export_tableau <- function(hasil, folder = getwd(), timpa = FALSE) {
  validasi_kompre(hasil)
  m <- hasil$mahasiswa
  b <- hasil$butir
  if (nrow(m) < 2L) stop("Agregat memerlukan lebih dari satu peserta.")
  if (any(!is.finite(m$Durasi_Detik) | m$Durasi_Detik < 0 | m$Durasi_Detik > 4500))
    stop("Periksa durasi. Template Tableau memerlukan durasi 0-75 menit.")
  # Hanya kolom dan kategori tetap. Tidak meneruskan teks bebas dari sumber.
  rentang <- function(x, cutoffs) tabulate(findInterval(x, cutoffs) + 1L,
                                           nbins = length(cutoffs) + 1L)
  cp <- paste0("CPL", 1:7)
  nomor <- 1:100
  benar <- tabulate(as.integer(b$ID_AIKEN[b$Skor == 0.1]), nbins = 100)
  kosong <- NA_real_
  ag <- data.frame(
    Bagian = rep(c("Nilai","Durasi","Capaian","Soal"), c(6,5,7,100)),
    Kategori = c("< 85","85\u201389","90\u201394","95\u201397","98\u201399","100",
                 "< 30","30\u201339","40\u201349","50\u201359","60\u201375",
                 paste("CPL", 1:7), rep(NA_character_,100)),
    "Jumlah peserta" = c(rentang(m$Nilai_Total, c(85,90,95,98,100)),
                         rentang(m$Durasi_Detik, 60 * c(30,40,50,60)), rep(kosong,107)),
    "Nilai CPL" = c(rep(kosong,11), round(colMeans(m[cp]),4), rep(kosong,100)),
    "Bobot persen" = c(rep(kosong,11), as.numeric(table(factor(hasil$peta$CPL, cp))),
                       rep(kosong,100)),
    "Kontribusi" = c(rep(kosong,11), round(colMeans(m[paste0("Kontribusi_",cp)]),4),
                     rep(kosong,100)),
    Butir = c(rep(NA_character_,18), sprintf("S%03d", nomor)),
    CPL = c(rep(NA_character_,18), sub("CPL", "CPL ", hasil$peta$CPL)),
    Benar = c(rep(kosong,18), benar),
    "Persentase benar" = c(rep(kosong,18), round(100 * benar / nrow(m),4)),
    Baris = c(rep(NA_character_,18), paste0("R", (nomor - 1) %/% 10)),
    Kolom = c(rep(NA_character_,18), paste0("K", (nomor - 1) %% 10)),
    check.names = FALSE)
  nama <- paste0("Komprehensif_PWK_", hasil$tahun)
  simpan_csv(stats::setNames(list(ag), nama), folder, "03_Tableau_Public", timpa)
}

export_excel <- function(hasil, folder = getwd(), timpa = FALSE) {
  audit <- validasi_kompre(hasil)
  th <- hasil$tahun
  file <- lokasi_ekspor(folder, "05_Distribusi_Icksan", paste0("Rekap_Nilai_", th, ".xlsx"), timpa)
  cek <- lokasi_ekspor(folder, "06_Validasi", paste0("Validasi_Nilai_", th, ".xlsx"), timpa)
  tulis <- function(tabs, path) {
    wb <- openxlsx::createWorkbook(creator = "komprePWK")
    style <- openxlsx::createStyle(fgFill = "#123349", fontColour = "#FFFFFF",
                                   textDecoration = "bold")
    for (nm in names(tabs)) {
      x <- tabs[[nm]]
      openxlsx::addWorksheet(wb, nm)
      openxlsx::writeData(wb, nm, x, headerStyle = style, withFilter = TRUE)
      openxlsx::freezePane(wb, nm, firstRow = TRUE, firstCol = TRUE)
      openxlsx::setColWidths(wb, nm, seq_along(x), widths = "auto")
    }
    openxlsx::saveWorkbook(wb, path, overwrite = timpa)
  }
  tulis(list(Kelulusan = hasil$kelulusan, CPL = hasil$cpl), file)
  tulis(list(Ringkasan = audit, Pemeriksaan = hasil$validasi), cek)
  invisible(c(rekap = file, validasi = cek))
}
