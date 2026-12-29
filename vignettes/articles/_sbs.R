# Helpers for the side-by-side Stata/R articles. Sourced by each article.
# Stata outputs are the reference files in inst/validation/stata, produced by
# the do-files in inst/validation/do; R outputs are computed when the site
# is built, so every page re-checks the port against Stata.

library(ietoolkit)

ref_file <- function(file) {
  p <- system.file("validation", "stata", file, package = "ietoolkit")
  if (!nzchar(p)) p <- file.path("..", "..", "inst", "validation", "stata", file)
  p
}

html_escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x
}

# A character matrix (as exported by iebaltab or ieddtab) as an HTML table
table_html <- function(m, header_rows = 3L) {
  m[is.na(m)] <- ""
  rows <- vapply(seq_len(nrow(m)), function(i) {
    tag <- if (i <= header_rows) "th" else "td"
    cells <- html_escape(m[i, ])
    # A note row has text only in its first cell: let it span the table
    if (i > header_rows && all(m[i, -1L] == "") && nchar(m[i, 1L]) > 60) {
      return(paste0("<tr class='note'><td colspan='", ncol(m), "'>", cells[1], "</td></tr>"))
    }
    paste0("<tr>", paste0("<", tag, ">", cells, "</", tag, ">", collapse = ""), "</tr>")
  }, character(1))
  paste0("<div class='table-wrap'><table class='ie-table'>", paste(rows, collapse = ""),
         "</table></div>")
}

# Preformatted text output
pre_html <- function(x) paste0("<pre class='ie-out'>", html_escape(paste(x, collapse = "\n")), "</pre>")

# Code block with a language label
code_html <- function(code, lang) {
  paste0("<pre class='ie-code ", lang, "'><code>", html_escape(paste(code, collapse = "\n")),
         "</code></pre>")
}

# Two columns: Stata on the left, R on the right. Returns an HTML string;
# pass it (and any check_html() strings) to emit() to print it.
sbs <- function(stata_code, r_code, stata_out = NULL, r_out = NULL) {
  col <- function(title, cls, code, lang, out) {
    paste0("<div class='sbs-col ", cls, "'><div class='sbs-title'>", title, "</div>",
           code_html(code, lang), if (!is.null(out)) out else "", "</div>")
  }
  paste0("<div class='sbs'>",
         col("Stata", "stata", stata_code, "stata", stata_out),
         col("R", "r", r_code, "r", r_out),
         "</div>")
}

# A verification line: green when R reproduces Stata. Returns an HTML string.
check_html <- function(ok, detail) {
  cls <- if (isTRUE(ok)) "ok" else "fail"
  mark <- if (isTRUE(ok)) "&#10004; Same result as Stata" else "&#10008; Differs from Stata"
  paste0("<div class='ie-check ", cls, "'><strong>", mark,
         "</strong> &mdash; ", detail, "</div>")
}

# Print HTML strings as a raw HTML block (safe for code with blank lines)
emit <- function(...) {
  knitr::asis_output(paste0("\n```{=html}\n", paste0(..., collapse = ""), "\n```\n"))
}

# An image file as an <img> tag embedded in the page (base64)
img_html <- function(path, alt = "") {
  ext <- tolower(tools::file_ext(path))
  mime <- if (ext == "svg") "image/svg+xml" else paste0("image/", ext)
  b64 <- base64enc_file(path)
  paste0("<img alt='", html_escape(alt), "' src='data:", mime, ";base64,", b64, "'/>")
}

base64enc_file <- function(path) {
  # Base R base64 encoder, so the site needs no extra packages
  bytes <- readBin(path, "raw", file.info(path)$size)
  chars <- c(LETTERS, letters, 0:9, "+", "/")
  n <- length(bytes)
  pad <- (3 - n %% 3) %% 3
  bytes <- c(bytes, as.raw(rep(0, pad)))
  m <- matrix(as.integer(bytes), nrow = 3)
  v <- m[1, ] * 65536 + m[2, ] * 256 + m[3, ]
  idx <- rbind(v %/% 262144, (v %/% 4096) %% 64, (v %/% 64) %% 64, v %% 64) + 1
  out <- chars[idx]
  if (pad) out[(length(out) - pad + 1):length(out)] <- "="
  paste(out, collapse = "")
}

# Compare an R result matrix (values + missing codes) with a Stata matrix
compare_matrix <- function(vals, codes, file, tol = 1e-8) {
  x <- utils::read.csv(ref_file(file), colClasses = "character", check.names = FALSE)
  rn <- x$row
  x$row <- NULL
  sc <- as.matrix(x)
  sv <- suppressWarnings(matrix(as.numeric(sc), nrow = nrow(sc)))
  sc[!is.na(sv)] <- ""
  same_shape <- identical(dim(vals), dim(sv)) && identical(colnames(vals), names(x))
  if (!same_shape) return(list(ok = FALSE, n = 0L, maxdiff = NA_real_))
  d <- abs(unname(vals) - sv) / pmax(1, abs(sv))
  codes_ok <- identical(unname(codes), unname(sc))
  md <- if (all(is.na(d))) 0 else max(d, na.rm = TRUE)
  list(ok = codes_ok && md < tol, n = sum(!is.na(sv)) + sum(sc != ""), maxdiff = md)
}

read_csv_matrix <- function(path) {
  x <- utils::read.csv(path, header = FALSE, colClasses = "character",
                       na.strings = character(0), check.names = FALSE)
  m <- as.matrix(x)
  dimnames(m) <- NULL
  m
}

fmt_diff <- function(x) formatC(x, format = "e", digits = 1)
