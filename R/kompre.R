# Antarmuka publik. Kelulusan hanya memakai nilai total resmi.
kompre <- function(tahun, batas_lulus, metode = "total") {
  cek_argumen(tahun, batas_lulus, metode)
  sumber <- baca_github(as.integer(tahun))
  hasil <- olah(sumber, batas_lulus)
  hasil$tahun <- as.integer(tahun)
  hasil$commit <- sumber$commit
  message("Pastikan nomor Q. di ekspor KULON sesuai ID_AIKEN untuk membaca CPL.")
  structure(hasil, class = "hasil_kompre")
}

cek_argumen <- function(tahun, batas_lulus, metode) {
  tunggal <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!tunggal(tahun) || tahun != floor(tahun) || tahun < 1000 || tahun > 9999)
    stop("Tahun harus empat digit.")
  if (!tunggal(batas_lulus) || batas_lulus < 0 || batas_lulus > 100)
    stop("Batas lulus harus angka 0-100.")
  if (!identical(metode, "total")) stop("Hanya metode 'total' yang tersedia.")
}

print.hasil_kompre <- function(x, ...) {
  cat("Komprehensif", x$tahun, "| Lulus bila total >=", x$batas_lulus, "\n")
  print(x$rekap_kelas, row.names = FALSE)
  cat("Rincian per mahasiswa: $mahasiswa, $cpl, $butir dan $validasi\n")
  invisible(x)
}

daftar_kelas <- function(isi, tahun) {
  if (length(isi) >= 1000L) stop("Daftar berkas mungkin terpotong.")
  files <- Filter(function(x) identical(x$type, "file"), isi)
  nama <- vapply(files, function(x) x$name, character(1))
  pola <- sprintf("^Kompre ([A-Za-z0-9_-]+) %d[.]xlsx$", tahun)
  pilih <- grep(pola, nama, value = TRUE)
  if (!length(pilih)) stop("Tidak ada Excel kelas untuk tahun ini.")
  if (any(grepl("[.]xlsx$", nama, ignore.case = TRUE) & !nama %in% pilih))
    warning("Ada file Excel di luar pola nama kelas, tidak dibaca.")
  kelas <- toupper(sub(pola, "\\1", pilih))
  if (anyDuplicated(kelas)) stop("Kode kelas ganda.")
  if (tahun == 2026 && !all(c("A","B","C","D","IUP") %in% kelas))
    stop("Data lima kelas tahun 2026 belum lengkap.")
  stats::setNames(paste0("hasil/", pilih), kelas)[order(kelas)]
}

# 1. GET saja. Semua file mengacu pada satu commit cabang main.
baca_github <- function(tahun) {
  token <- trimws(Sys.getenv("GITHUB_PAT"))
  if (!nzchar(token)) token <- trimws(Sys.getenv("GITHUB_TOKEN"))
  if (!nzchar(token) && requireNamespace("gitcreds", quietly = TRUE)) {
    token <- tryCatch(gitcreds::gitcreds_get("https://github.com")$password,
                      error = function(e) "")
  }
  if (!nzchar(token)) stop("Atur GITHUB_PAT pribadi dengan akses baca repositori lalu mulai ulang R.")
  for (pkg in c("httr2", "readxl")) {
    if (!requireNamespace(pkg, quietly = TRUE)) stop("Pasang paket R: ", pkg)
  }
  api <- sprintf("https://api.github.com/repos/kawisdev/komprehensif-%d/", tahun)
  ambil <- function(endpoint, tipe = "application/vnd.github+json") {
    req <- httr2::request(paste0(api, endpoint))
    req <- httr2::req_auth_bearer_token(req, token)
    req <- httr2::req_headers(req, Accept = tipe, `User-Agent` = "Komprehensif-2026-R")
    req <- httr2::req_options(req, followlocation = FALSE)
    req <- httr2::req_timeout(req, 60)
    req <- httr2::req_error(req, is_error = function(resp) FALSE)
    resp <- httr2::req_perform(req)
    status <- httr2::resp_status(resp)
    if (status != 200L) stop("GitHub HTTP ", status, " - ", endpoint,
      ". Periksa token, izin Contents: Read-only, batas API dan nama berkas.")
    resp
  }
  sha <- httr2::resp_body_json(ambil("commits/main"))$sha
  if (length(sha) != 1L || !grepl("^[a-f0-9]{40}$", sha)) stop("Commit main tidak valid.")
  unduh <- function(nama) {
    endpoint <- paste0("contents/", utils::URLencode(nama, reserved = FALSE), "?ref=", sha)
    httr2::resp_body_raw(ambil(endpoint, "application/vnd.github.raw+json"))
  }
  baca_excel <- function(nama) {
    # readxl memerlukan path lokal. Salinan sementara dihapus juga jika gagal.
    path <- tempfile(fileext = ".xlsx")
    on.exit(unlink(path), add = TRUE)
    writeBin(unduh(nama), path)
    as.data.frame(readxl::read_excel(path, col_types = "text", .name_repair = "minimal"))
  }
  isi <- httr2::resp_body_json(ambil(paste0("contents/hasil?ref=", sha)))
  berkas <- daftar_kelas(isi, tahun)
  berkas_map <- sprintf("Mapping_Soal_CPL_%d.csv", tahun)
  list(commit = sha, data = lapply(berkas, baca_excel),
       csv = rawToChar(unduh(berkas_map)))
}

olah <- function(sumber, batas_lulus) {
  data_raw <- sumber$data
  kelas <- names(data_raw)
  # 2. Bersihkan salinan. Satu unit = 0,01 pada skala nilai KULON 0-10.
  soal <- sprintf("Q. %d /0.10", 1:100)
  identitas <- c("Last name", "First name", "Email address", "Status", "Grade/10.00")
  unit_skor <- function(x, maksimum) {
    angka <- suppressWarnings(as.numeric(chartr(",", ".", trimws(x))))
    if (any(!is.finite(angka) | angka < 0 | angka > maksimum |
            abs(angka * 100 - round(angka * 100)) > 1e-8))
      stop("Ada skor kosong, tidak valid, atau di luar skala. Periksa sumber.")
    as.integer(round(angka * 100))
  }
  bersihkan <- function(k) {
    d <- data_raw[[k]]
    if (anyDuplicated(names(d)) || !all(identitas %in% names(d)) ||
        !setequal(grep("^Q[.]", names(d), value = TRUE), soal))
      stop("Header atau 100 kolom skor tidak sesuai di kelas ", k)
    kosong <- apply(d, 1, function(x) all(is.na(x) | trimws(x) == ""))
    d <- d[!kosong & !(trimws(d[["Last name"]]) %in% "Overall average"), , drop = FALSE]
    selesai <- trimws(d$Status) %in% "Finished"
    if (any(!selesai)) warning(k, " - dikecualikan karena belum Finished: ", sum(!selesai))
    d <- d[selesai, , drop = FALSE]
    if (!nrow(d)) stop("Tidak ada peserta selesai di kelas ", k)
    id <- data.frame(NIM = trimws(d[["Last name"]]), Nama = trimws(d[["First name"]]),
                     Email = trimws(d[["Email address"]]), Kelas = k,
                     Grade = unit_skor(d[["Grade/10.00"]], 10) / 100)
    if (anyNA(id) || any(id$Nama == "" | id$Email == "" | !grepl("^[0-9]+$", id$NIM)))
      stop("Identitas tidak lengkap di kelas ", k)
    for (field in c("Started", "Completed", "Duration")) {
      id[[field]] <- if (field %in% names(d)) trimws(as.character(d[[field]])) else NA_character_
    }
    id$Durasi_Detik <- detik_kulon(id$Duration)
    asli <- as.matrix(d[soal])
    strip <- !is.na(asli) & trimws(asli) == "-"
    angka <- asli
    angka[strip] <- "0"
    angka[] <- unit_skor(angka, 0.10)
    storage.mode(angka) <- "integer"
    list(peserta = id, skor = angka / 100, asli = asli, strip = strip)
  }
  data_clean <- lapply(stats::setNames(kelas, kelas), bersihkan)

  # 3. Gabungkan tanpa memilih percobaan atau menghapus duplikat diam-diam.
  gabung <- function(nama) do.call(rbind, unname(lapply(data_clean, "[[", nama)))
  peserta <- gabung("peserta")
  if (anyDuplicated(peserta$NIM) || anyDuplicated(tolower(peserta$Email)))
    stop("NIM atau email berulang. Periksa percobaan ganda sebelum melanjutkan.")
  skor <- gabung("skor")


  # 4. Cocokkan ID, bukan posisi baris CSV. Simpan juga nilai asli tiap butir.
  mapping_cpl <- utils::read.csv(text = sumber$csv, colClasses = "character", encoding = "UTF-8",
                          check.names = FALSE, na.strings = "")
  names(mapping_cpl) <- sub("^\uFEFF", "", names(mapping_cpl))
  id_soal <- sprintf("%03d", 1:100)
  cpl <- paste0("CPL", 1:7)
  if (!all(c("ID_AIKEN", "CPL", "Pertanyaan") %in% names(mapping_cpl)) ||
      nrow(mapping_cpl) != 100 || !setequal(mapping_cpl$ID_AIKEN, id_soal) ||
      !setequal(mapping_cpl$CPL, cpl) || anyNA(mapping_cpl$CPL))
    stop("Mapping harus memuat 001-100 masing-masing sekali dan hanya CPL1-CPL7.")
  mapping_cpl <- mapping_cpl[match(id_soal, mapping_cpl$ID_AIKEN), ]
  i <- rep(seq_len(nrow(peserta)), each = 100)
  j <- rep(1:100, times = nrow(peserta))
  data_long <- data.frame(peserta[i, ], mapping_cpl[j, c("ID_AIKEN", "CPL")],
                          Skor_Asli = as.vector(t(gabung("asli"))),
                          Tanda_Strip = as.vector(t(gabung("strip"))),
                          Skor = as.vector(t(skor)), row.names = NULL)

  # 5. Persentase capaian dan kontribusi berbobot pada skala 100.
  # Jangan menjumlahkan persentase atau merata-ratakan CPL tanpa bobot.
  kelompok <- split(1:100, factor(mapping_cpl$CPL, levels = cpl))
  jumlah_soal <- lengths(kelompok)
  unit <- round(skor * 100)
  per_cpl <- do.call(cbind, lapply(kelompok, function(idx) rowSums(unit[, idx, drop = FALSE])))
  capaian <- sweep(per_cpl, 2, jumlah_soal * 10, "/") * 100
  kontribusi <- per_cpl / 10
  colnames(kontribusi) <- paste0("Kontribusi_", cpl)


  # 6. Audit per mahasiswa dalam unit bulat, tanpa mengubah nilai asal.
  asal <- round(peserta$Grade * 100)
  total <- rowSums(per_cpl)
  bobot <- drop(capaian %*% (jumlah_soal / 100))
  cocok <- total == asal & rowSums(unit) == asal & abs(bobot - asal / 10) < 1e-8
  validasi <- data.frame(peserta, Nilai_Asli_100 = asal / 10, Total_CPL = total / 10,
                         Selisih = (total - asal) / 10, Jumlah_Strip = rowSums(gabung("strip")),
                         Status = ifelse(cocok, "SESUAI", "PERIKSA"))

  if (any(!cocok)) stop("Total berbeda dari KULON pada ", sum(!cocok),
                         " peserta. Kelulusan tidak diterbitkan.")
  if (any(validasi$Jumlah_Strip > 0))
    message("Skor '-' dihitung nol dan ditandai: ", sum(validasi$Jumlah_Strip))
  nilai <- asal / 10
  lulus <- nilai >= batas_lulus
  keputusan <- ifelse(lulus, "Lulus", "Tidak lulus")
  mahasiswa <- data.frame(peserta, Nilai_Total = nilai, capaian, kontribusi,
                          Batas = batas_lulus, Status = keputusan)
  rincian <- do.call(rbind, lapply(seq_along(cpl), function(k) {
    data.frame(peserta[c("NIM","Nama","Kelas")], CPL = cpl[k],
               Jumlah_Soal = unname(jumlah_soal[k]),
               Skor_KULON = per_cpl[, k] / 100, Maksimum_KULON = jumlah_soal[[k]] / 10,
               Capaian_Persen = capaian[, k], Kontribusi_Poin = kontribusi[, k],
               Jumlah_Strip = rowSums(gabung("strip")[, kelompok[[k]], drop = FALSE]))
  }))
  rincian <- rincian[order(match(rincian$NIM, peserta$NIM), rincian$CPL), ]
  rownames(rincian) <- NULL
  rekap <- do.call(rbind, lapply(kelas, function(k) {
    ix <- peserta$Kelas == k
    data.frame(Kelas = k, Peserta = sum(ix), Lulus = sum(lulus[ix]),
               Tidak_Lulus = sum(!lulus[ix]), Rerata = mean(nilai[ix]),
               as.list(colMeans(capaian[ix, , drop = FALSE])))
  }))
  rincian$Bobot_Persen <- 100 * rincian$Jumlah_Soal / length(id_soal)
  benar <- do.call(cbind, lapply(kelompok, function(idx) {
    rowSums(unit[, idx, drop = FALSE] == 10L)
  }))
  rincian$Jumlah_Benar <- as.vector(t(benar))
  mahasiswa[paste0("Benar_", cpl)] <- as.data.frame(benar)
  mahasiswa[paste0("Bobot_", cpl)] <- as.list(unname(jumlah_soal))
  list(mahasiswa = mahasiswa, cpl = rincian, butir = data_long,
       sumber_kelas = vapply(data_clean, function(x) nrow(x$peserta), integer(1)),
       peta = mapping_cpl[c("ID_AIKEN", "CPL")],
       kelulusan = mahasiswa,
       validasi = validasi, rekap_kelas = rekap, batas_lulus = batas_lulus)
}
