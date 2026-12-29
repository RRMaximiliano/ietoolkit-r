# Internal helpers shared across commands.

#' Format numbers with a Stata display format
#'
#' Supports the `%w.df`, `%w.dfc`, `%w.de`, `%w.dg` and `%w.dgc` formats
#' that `iebaltab` and `ieddtab` accept. Missing values are replaced by
#' `missing` (for example Stata's extended missing codes such as `".n"`).
#' The result is trimmed, as the Stata commands trim displayed values.
#'
#' Fixed formats reproduce Stata's display exactly, including its rule for
#' numbers that do not fit: Stata first drops the thousands separators,
#' and if the number still needs more than `max(w, 8)` characters it is
#' shown in exponential notation with `min(d, max(w, 8) - 7)` decimals
#' (`max(w, 8) - 7` when `d` is zero).
#' The general format (`g`) is an approximation of Stata's.
#' @noRd
stata_format <- function(x, fmt = "%9.3f", missing = ".") {
  spec <- parse_stata_format(fmt)
  out <- character(length(x))
  miss <- is.na(x)
  missing <- rep_len(missing, length(x))
  out[miss] <- missing[miss]
  v <- x[!miss]
  if (length(v)) {
    big <- if (spec$comma) "," else ""
    if (spec$type == "f") {
      s <- vapply(v, stata_f, character(1), w = spec$w, d = spec$d, comma = spec$comma)
    } else if (spec$type == "e") {
      s <- vapply(v, stata_e, character(1), w = spec$w, d = spec$d)
    } else {
      s <- stata_g(v, spec$w, spec$d, big)
    }
    out[!miss] <- trimws(s)
  }
  out
}

#' One number in Stata's fixed format
#' @noRd
stata_f <- function(z, w, d, comma) {
  W <- max(w, 8L)
  z <- snap_tie(z, d)
  if (comma) {
    s <- formatC(z, format = "f", digits = d, big.mark = ",")
    if (nchar(s) <= W) return(s)
  }
  intlen <- nchar(formatC(trunc(abs(z)), format = "f", digits = 0)) + (z < 0)
  need <- intlen + if (d > 0) 1L + d else 0L
  if (need <= W) return(formatC(z, format = "f", digits = d))
  formatC(z, format = "e", digits = if (d == 0L) W - 7L else min(d, W - 7L))
}

#' Resolve rounding ties that floating-point noise would decide
#'
#' A statistic whose exact value is a rounding tie at `d` decimals (for
#' example a difference in means of data recorded to one decimal) comes out
#' a few units in the last binary place above or below the tie, and which
#' side depends on the platform's floating-point arithmetic. Values within
#' that noise of a tie are rounded away from zero, as Stata displays them,
#' so tables are the same on every platform.
#' @noRd
snap_tie <- function(z, d) {
  if (!is.finite(z)) return(z)
  y <- abs(z) * 10^d
  if (y > 2^50) return(z)
  lo <- floor(y)
  if (abs(y - lo - 0.5) <= 64 * .Machine$double.eps * max(1, y)) {
    return(sign(z) * (lo + 1) / 10^d)
  }
  z
}

#' One number in Stata's exponential format
#'
#' Stata shows at most `max(w, 8) - 7` decimals (one fewer when the exponent
#' has three digits), whatever `d` asks for.
#' @noRd
stata_e <- function(z, w, d) {
  W <- max(w, 8L)
  dec <- min(d, W - 7L)
  s <- formatC(z, format = "e", digits = max(dec, 0L))
  if (abs(z) >= 1e100 || (abs(z) > 0 && abs(z) < 1e-99)) {
    s <- formatC(z, format = "e", digits = max(min(d, W - 8L), 0L))
  }
  s
}

#' Approximate Stata's general (%g) format
#' @noRd
stata_g <- function(v, w, d, big = "") {
  vapply(v, function(z) {
    if (z == 0) return("0")
    digits <- if (is.na(d) || d == 0) min(w - 1L, 9L) else d
    s <- formatC(z, format = "g", digits = digits, big.mark = big)
    s <- sub("^(-?)0[.]", "\\1.", s)
    s
  }, character(1))
}

#' Parse a Stata display format such as "%9.3f" or "%12.2fc"
#' @noRd
parse_stata_format <- function(fmt) {
  m <- regmatches(fmt, regexec("^%-?(0?[0-9]+)\\.([0-9]+)(f|e|g)(c?)$", fmt))[[1]]
  if (length(m) == 0L) {
    stop("The format '", fmt, "' is not allowed. Only the Stata formats f, fc, ",
         "g, gc and e are allowed, for example \"%9.3f\".", call. = FALSE)
  }
  list(w = as.integer(m[2]), d = as.integer(m[3]), type = m[4],
       comma = m[5] == "c")
}

#' Display a number the way a Stata local macro stores it
#'
#' Integers are written without decimals; other values use up to 17
#' significant digits as Stata's `%18.0g`-style macro expansion does.
#' @noRd
stata_num <- function(x, missing = ".") {
  missing <- rep_len(missing, length(x))
  out <- ifelse(is.na(x), missing, "")
  ok <- !is.na(x)
  out[ok] <- ifelse(x[ok] == round(x[ok]),
                    formatC(x[ok], format = "d", big.mark = ""),
                    format(signif(x[ok], 15), scientific = FALSE, trim = TRUE))
  out
}

#' Variable label of a data column (haven/labelled compatible)
#' @noRd
var_label <- function(x) {
  lab <- attr(x, "label", exact = TRUE)
  if (is.null(lab) || length(lab) == 0L) return("")
  trimws(as.character(lab[[1]]))
}

#' Value labels of a data column as a named vector code -> label
#'
#' Reads haven-style `labels` attributes (named numeric vector where the
#' names are labels) and factor levels. Returns `NULL` when unlabelled.
#' @noRd
value_labels <- function(x) {
  if (is.factor(x)) {
    lv <- levels(x)
    return(stats::setNames(lv, seq_along(lv)))
  }
  labs <- attr(x, "labels", exact = TRUE)
  if (is.null(labs) || length(labs) == 0L) return(NULL)
  stats::setNames(names(labs), as.character(unname(labs)))
}

#' Convert a grouping column to integer codes, as Stata's -encode- does
#' @noRd
group_codes <- function(x) {
  if (is.factor(x)) {
    return(list(codes = as.integer(x), labels = value_labels(x)))
  }
  if (is.character(x)) {
    x[x == ""] <- NA
    lv <- sort(unique(x[!is.na(x)]), method = "radix")
    return(list(codes = match(x, lv),
                labels = stats::setNames(lv, seq_along(lv))))
  }
  if (is.logical(x)) x <- as.integer(x)
  list(codes = as.numeric(x), labels = value_labels(x))
}

#' Check that a data frame has the named columns
#' @noRd
check_vars <- function(data, vars, arg = "variables") {
  miss <- setdiff(vars, names(data))
  if (length(miss)) {
    stop("Variable(s) not found in data for ", arg, ": ",
         paste(miss, collapse = ", "), ".", call. = FALSE)
  }
  invisible(TRUE)
}

#' Resolve a weight specification
#'
#' `weights` may be a column name or a numeric vector.
#' @noRd
resolve_weights <- function(data, weights) {
  if (is.null(weights)) return(NULL)
  if (is.character(weights) && length(weights) == 1L) {
    check_vars(data, weights, "weights")
    return(as.numeric(data[[weights]]))
  }
  if (length(weights) != nrow(data)) {
    stop("`weights` must be a column name or a vector with one value per row.",
         call. = FALSE)
  }
  as.numeric(weights)
}

#' Parse an "item label @ item label" string or named vector into a named
#' character vector item -> label
#' @noRd
parse_label_spec <- function(spec) {
  if (is.null(spec)) return(NULL)
  if (!is.null(names(spec)) && all(nzchar(names(spec)))) {
    return(stats::setNames(as.character(spec), names(spec)))
  }
  if (length(spec) != 1L) {
    stop("Labels must be a named vector or a single string in the format ",
         "\"item1 label1 @ item2 label2\".", call. = FALSE)
  }
  parts <- trimws(strsplit(spec, "@", fixed = TRUE)[[1]])
  parts <- parts[nzchar(parts)]
  items <- sub("^(\\S+).*$", "\\1", parts)
  labels <- trimws(sub("^\\S+", "", parts))
  stats::setNames(labels, items)
}

#' Fail if a file exists and `replace` is FALSE
#' @noRd
check_replace <- function(path, replace) {
  if (file.exists(path) && !isTRUE(replace)) {
    stop("File '", path, "' already exists. Use `replace = TRUE` to overwrite it.",
         call. = FALSE)
  }
  invisible(TRUE)
}

#' Add a default extension or check that the extension is allowed
#' @noRd
check_extension <- function(path, allowed, default, option) {
  ext <- tools::file_ext(path)
  if (ext == "") return(paste0(path, default))
  if (!paste0(".", tolower(ext)) %in% allowed) {
    stop("The file extension [.", ext, "] used in `", option,
         "` is not within the allowed format(s): [",
         paste(allowed, collapse = " "), "].", call. = FALSE)
  }
  path
}

#' Escape LaTeX special characters the way iebaltab does
#' @noRd
tex_escape <- function(x) {
  x <- gsub("%", "\\%", x, fixed = TRUE)
  x <- gsub("_", "\\_", x, fixed = TRUE)
  x <- gsub("&", "\\&", x, fixed = TRUE)
  x <- gsub("$", "\\$", x, fixed = TRUE)
  x
}

#' Write a character matrix as a fully quoted CSV, as Stata's
#' `export delimited, novarnames quote` does
#' @noRd
write_quoted_csv <- function(tab, path) {
  esc <- function(s) paste0("\"", gsub("\"", "\"\"", s, fixed = TRUE), "\"")
  lines <- apply(tab, 1L, function(r) {
    r[is.na(r)] <- ""
    paste(esc(r), collapse = ",")
  })
  writeLines(lines, path, useBytes = TRUE)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' Subset rows of a data frame keeping column attributes (labels)
#'
#' Base R drops attributes such as `label` and `labels` when a numeric
#' column is subset. This keeps them, so variable and value labels survive
#' sample restrictions.
#' @noRd
subset_rows <- function(data, keep) {
  out <- data[keep, , drop = FALSE]
  for (v in names(data)) {
    a <- attributes(data[[v]])
    a <- a[setdiff(names(a), c("names", "dim", "dimnames", "class", "levels"))]
    for (nm in names(a)) attr(out[[v]], nm) <- a[[nm]]
  }
  out
}
