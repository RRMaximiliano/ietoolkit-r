#' Save data after checking the ID variables, with an optional metadata report
#'
#' `iesave()` is the R port of the Stata command `iesave`. Before saving
#' `data`, it checks that the ID variable(s) in `idvars` uniquely and fully
#' identify the rows: an ID variable may not have missing values, and no two
#' rows may share the same combination of ID values. If the check fails,
#' nothing is saved. Optionally, it writes a report with metadata on the data
#' set and on every variable, in markdown or CSV format, in the same layout as
#' the Stata command. The report is meant to be tracked in Git: when the data
#' change, the report changes.
#'
#' @section File formats:
#' The format is chosen from the extension of `file`: `.dta` (written with
#' [haven::write_dta()], which requires the haven package), `.rds`
#' ([saveRDS()]) or `.csv` ([utils::write.csv()], without row names and with
#' missing values as empty cells). As in Stata, a file name without an
#' extension gets `.dta`. For `.dta` files, `version` is required and is
#' translated to a `.dta` version as Stata does: 12, 13 and 14 are used as
#' they are; any other allowed Stata version uses the highest of these that
#' is not larger (for example 13.1 saves in version 13 and 15 or later in
#' version 14). Variables with value labels in a `labels` attribute are
#' saved as Stata value labels, named after the variable.
#'
#' Stata stores the metadata in characteristics of the saved data
#' (`char _dta[iesave_*]`) and adds the note `ID = idvars`. For `.rds`
#' files, `iesave()` stores the same metadata in the attribute `"iesave"` of
#' the saved data frame. Characteristics and notes cannot be written with
#' haven, so `.dta` files saved by R do not contain them, and `.csv` files
#' cannot hold metadata. Stata's `compress` has no counterpart: the data are
#' saved with the storage types they have in R.
#'
#' @section The report:
#' The report has a header with the number of observations and variables,
#' the ID variable(s), the `.dta` version, a data signature, the user who
#' saved the data and when, followed by one table per variable type:
#' string, continuous, date or date-time, and categorical (numeric variables
#' with value labels, and factors). The statistics are computed as in
#' Stata: percentiles follow `summarize, detail`, numbers are formatted with
#' Stata's `%9.4g` display format, and dates with `%td` and `%tc`.
#'
#' The column "Type" holds the Stata storage type the variable would have
#' after Stata's `compress`: `byte`, `int` or `long` for integer values in
#' the ranges of those types, `double` for other numbers, and `str#` (or
#' `strL`) for character variables. R has no single-precision type, so
#' `float` never appears. The following fields cannot be identical to the
#' Stata report:
#' * The first line names the R function instead of the Stata command.
#' * "Data signature": Stata's `datasignature` uses an unpublished
#'   checksum. `iesave()` reports `N:k:md5`, where `md5` is the MD5 hash of
#'   the variable names and values in their current order. Like Stata's
#'   signature, it changes when any value, name or the sort order changes.
#' * "Last saved by" (with `userinfo = TRUE`) and "Last saved at" describe
#'   the user and the time of saving.
#' * "Value label": R has no names for sets of value labels, so the
#'   variable name is used, which is also the name haven gives the value
#'   label when it writes a `.dta` file.
#' * "Number of unlabeled levels": Stata 7.5 reports 1 whenever at least one
#'   level is unlabelled (it counts the words of a quoted string). R reports
#'   the number of unlabelled levels.
#' * "Top count": when several levels have the same count, Stata orders
#'   them arbitrarily (its `gsort` is not stable). R orders them by value.
#'
#' @param data A data frame.
#' @param file Path of the file to save, ending in `.dta`, `.rds` or `.csv`.
#' @param idvars Character vector with the name(s) of the ID variable(s).
#' @param version The Stata version whose `.dta` format is used. Required
#'   for `.dta` files and ignored for other formats. Allowed values are the
#'   Stata versions in `ietoolkit()$stata_target_versions`, such as `"13.1"`
#'   or `15`. A number such as `16` cannot be told apart from `16.0`, so it is
#'   read as `"16.0"`; the string `"16"` is not allowed, as in Stata.
#' @param replace Overwrite `file` if it exists. Unless `report_path` is
#'   used, this also applies to the report.
#' @param userinfo Include the user name and computer name in the metadata.
#'   By default they are withheld for privacy.
#' @param report Write a report with metadata. It is written next to `file`,
#'   with the same name and the extension `.md` (or `.csv` with
#'   `csv = TRUE`). Using any of `report_path`, `report_replace`, `csv` or
#'   `noalpha` also writes the report, as in Stata.
#' @param report_path Path of the report, ending in `.md` or `.csv`, the
#'   equivalent of `report(path())`. The format follows the extension and
#'   `csv` is then ignored.
#' @param report_replace Overwrite the report if it exists, the equivalent
#'   of `report(replace)`.
#' @param csv Write the report in CSV format instead of markdown.
#' @param noalpha List the variables in the report in the order of the data
#'   instead of alphabetically.
#'
#' @return Invisibly, a list with the elements Stata returns in `r()`:
#'   `idvars`, `username`, `computerid`, `versions`, `datasig`, `N` and
#'   `numvars`, plus `file`, `dtaversion` (`NA` unless a `.dta` file was
#'   written), `report_file` and `report` (the lines of the report, or
#'   `NULL`), and the names of the string, date, categorical and continuous
#'   variables in `iesave_str`, `iesave_date`, `iesave_cat` and
#'   `iesave_cont` (Stata 7.5 returns these four empty).
#' @export
#' @examples
#' f <- file.path(tempdir(), "sample.rds")
#' res <- iesave(ie_sample, f, idvars = "hhid", replace = TRUE, report = TRUE)
#' cat(readLines(res$report_file, n = 20), sep = "\n")
#'
#' # A duplicated ID is an error and nothing is saved
#' d <- ie_sample
#' d$hhid[2] <- 1
#' try(iesave(d, f, idvars = "hhid", replace = TRUE))
#'
#' if (requireNamespace("haven", quietly = TRUE)) {
#'   iesave(ie_sample, file.path(tempdir(), "sample.dta"), idvars = "hhid",
#'          version = 13.1, replace = TRUE)
#' }
iesave <- function(data, file, idvars, version = NULL, replace = FALSE,
                   userinfo = FALSE, report = FALSE, report_path = NULL,
                   report_replace = FALSE, csv = FALSE, noalpha = FALSE) {
  stopifnot(is.data.frame(data))
  data <- as.data.frame(data)
  if (missing(idvars) || length(idvars) == 0L) {
    ietk_error("The argument `idvars` is required.", rc = 198)
  }
  if (anyDuplicated(names(data))) {
    ietk_error("The data have duplicated variable names.", rc = 198)
  }
  miss_vars <- setdiff(idvars, names(data))
  if (length(miss_vars)) {
    ietk_error("Variable(s) not found in data for idvars: ",
               paste(miss_vars, collapse = ", "), ".", rc = 111)
  }

  # ---- save file path -------------------------------------------------------
  if (missing(file) || !is.character(file) || length(file) != 1L) {
    ietk_error("`file` must be a single file path.", rc = 198)
  }
  file_raw <- file
  file <- gsub("\\", "/", file, fixed = TRUE)
  ext <- tolower(tools::file_ext(file))
  if (ext == "") {
    file <- paste0(file, ".dta")
    ext <- "dta"
  } else if (!ext %in% c("dta", "rds", "csv")) {
    ietk_error("The data file used in [", file_raw, "] may only use the file ",
               "extensions [.dta], [.rds] or [.csv]. The file extension [.",
               tools::file_ext(file), "] is not allowed.", rc = 198)
  }

  # ---- version and .dta version -------------------------------------------
  dtaversion <- NA_integer_
  if (ext == "dta" && is.null(version)) {
    ietk_error("The argument `version` is required when saving a .dta file.", rc = 198)
  }
  if (!is.null(version)) {
    v <- iesave_version_string(version)
    if (!v %in% ietk_stata_target_versions) {
      ietk_error("In `version = ", version, "`, only the following values are ",
                 "allowed [", paste(ietk_stata_target_versions, collapse = " "), "].",
                 rc = 198)
    }
    vn <- as.numeric(v)
    dta_ok <- as.numeric(ietk_dta_target_versions)
    dtaversion <- as.integer(max(dta_ok[dta_ok <= vn]))
    if (ext == "dta" && !v %in% ietk_dta_target_versions) {
      message("`version = ", v, "` was specified but version ", dtaversion,
              " will be used as not all Stata versions have a corresponding .dta ",
              "version and .dta version ", dtaversion, " is the highest version ",
              "that can be read in Stata ", v, ".")
    }
    if (ext != "dta") dtaversion <- NA_integer_
  }
  if (ext == "dta" && !requireNamespace("haven", quietly = TRUE)) {
    ietk_error("Saving a .dta file requires the package haven. Install it with ",
               "install.packages(\"haven\") or save as .rds or .csv.", rc = 198)
  }

  if (!dir.exists(dirname(file))) {
    ietk_error("The data file path used in [", file_raw, "] does not exist.", rc = 601)
  }
  if (file.exists(file) && !isTRUE(replace)) {
    ietk_error("The data file [", file_raw, "] already exists. Use `replace = TRUE` ",
               "if you want to overwrite the data.", rc = 602)
  }

  # ---- report options -----------------------------------------------------
  use_report <- isTRUE(report) || !is.null(report_path) || isTRUE(report_replace) ||
    isTRUE(csv) || isTRUE(noalpha)
  r_path <- NULL
  if (use_report) {
    if (is.null(report_path)) {
      r_ext <- if (isTRUE(csv)) "csv" else "md"
      r_path <- paste0(sub("\\.[^./]*$", "", file), ".", r_ext)
      r_replace <- if (isTRUE(report_replace)) TRUE else isTRUE(replace)
    } else {
      if (isTRUE(csv)) {
        message("The argument `csv` is ignored when `report_path` is used.")
      }
      r_path <- gsub("\\", "/", report_path, fixed = TRUE)
      r_ext <- tolower(tools::file_ext(r_path))
      if (!r_ext %in% c("csv", "md")) {
        ietk_error("The report file in [report_path = \"", report_path, "\"] must ",
                   "include one of the file extensions .csv or .md.", rc = 601)
      }
      if (!dir.exists(dirname(r_path))) {
        ietk_error("The folder in [report_path = \"", report_path, "\"] does not exist.",
                   rc = 601)
      }
      r_replace <- isTRUE(report_replace)
    }
    if (normalizePath(r_path, mustWork = FALSE) == normalizePath(file, mustWork = FALSE)) {
      ietk_error("The report file [", r_path, "] would overwrite the data file. ",
                 "Use `report_path` to save the report elsewhere.", rc = 198)
    }
    if (file.exists(r_path) && !r_replace) {
      ietk_error("The report file [", r_path, "] already exists, use `replace = TRUE` ",
                 "(or `report_replace = TRUE` if `report_path` was used) if you want ",
                 "to overwrite this file.", rc = 601)
    }
  }

  # ---- ID variables ---------------------------------------------------------
  iesave_check_ids(data, idvars)

  # ---- metadata -------------------------------------------------------------
  if (isTRUE(userinfo)) {
    info <- Sys.info()
    user <- unname(info[["user"]])
    computer <- unname(info[["nodename"]])
    reportuser <- paste0(user, " - ", computer)
  } else {
    see <- "see option userinfo in command iesave."
    user <- paste("Username withheld,", see)
    computer <- paste("Computer ID withheld,", see)
    reportuser <- paste("User info withheld,", see)
  }
  timesave <- iesave_timestamp()
  datasig <- iesave_datasignature(data)
  N <- nrow(data)
  numvars <- ncol(data)
  versions <- paste0("R.version:", getRversion(), " ietoolkit:", ietk_r_version())

  types <- iesave_var_types(data)

  # ---- report -----------------------------------------------------------------
  lines <- NULL
  if (use_report) {
    lines <- iesave_report_lines(
      data, types, r_ext = r_ext, idvars = idvars, N = N, numvars = numvars,
      dtaversion = if (is.na(dtaversion)) paste0("none (saved as .", ext, ")") else dtaversion,
      datasig = datasig, user = reportuser, time = timesave, alpha = !isTRUE(noalpha))
    con <- file(r_path, open = "wb")
    writeLines(enc2utf8(lines), con, sep = "\n", useBytes = TRUE)
    close(con)
    message("Meta data saved to ", r_path)
  }

  # ---- save data ----------------------------------------------------------------
  meta <- list(idvars = paste(idvars, collapse = " "), N = as.character(N),
               numvars = as.character(numvars), username = user,
               computerid = computer, timesave = timesave, version = versions,
               datasignature = datasig,
               success = "iesave (https://dimewiki.worldbank.org/iesave) ran successfully")
  if (ext == "rds") {
    out <- data
    attr(out, "iesave") <- meta
    saveRDS(out, file)
    message("Data saved in .rds format at ", file)
  } else if (ext == "csv") {
    utils::write.csv(data, file, row.names = FALSE, na = "")
    message("Data saved in .csv format at ", file)
  } else {
    haven::write_dta(iesave_haven_labels(data), file, version = dtaversion)
    message("Data saved in .dta version ", dtaversion, " at ", file)
  }

  invisible(list(
    idvars = paste(idvars, collapse = " "), username = user, computerid = computer,
    versions = versions, datasig = datasig, N = as.character(N),
    numvars = as.character(numvars),
    iesave_str = types$name[types$kind == "str"],
    iesave_date = types$name[types$kind == "date"],
    iesave_cat = types$name[types$kind == "cat"],
    iesave_cont = types$name[types$kind == "cont"],
    file = file, dtaversion = dtaversion, report_file = r_path, report = lines
  ))
}

# ---- helpers -------------------------------------------------------------------

#' The version argument as the string Stata would see
#'
#' A number cannot keep a trailing ".0", so 16 is read as "16.0" when "16"
#' is not an allowed version but "16.0" is.
#' @noRd
iesave_version_string <- function(version) {
  if (length(version) != 1L || is.na(version)) {
    ietk_error("`version` must be a single Stata version such as \"13.1\" or 15.",
               rc = 198)
  }
  if (is.character(version)) return(trimws(version))
  v <- format(version, digits = 15)
  if (!v %in% ietk_stata_target_versions && version == round(version)) {
    v <- paste0(v, ".0")
  }
  v
}

#' Check that the ID variables are fully and uniquely identifying
#' @noRd
iesave_check_ids <- function(data, idvars) {
  ids <- data[idvars]
  is_miss <- function(x) if (is.character(x)) is.na(x) | x == "" else is.na(x)
  msgs <- character(0)
  any_miss <- FALSE
  for (v in idvars) {
    m <- is_miss(ids[[v]])
    if (any(m)) {
      any_miss <- TRUE
      msgs <- c(msgs, paste0(
        "The ID variable(s) ", v, " have missing values in ", sum(m),
        " observation(s). The ID variable(s) need to be fully identifying, meaning ",
        "that missing values (NA) or the empty string are not allowed. Rows: ",
        iesave_rows_txt(which(m)), "."))
    }
  }
  key <- lapply(ids, function(x) if (is.factor(x)) as.character(x) else as.vector(x))
  key <- as.data.frame(key, stringsAsFactors = FALSE)
  dup <- duplicated(key) | duplicated(key, fromLast = TRUE)
  if (any(dup)) {
    dd <- key[dup, , drop = FALSE]
    dd <- dd[do.call(order, unname(as.list(dd))), , drop = FALSE]
    shown <- utils::head(dd, 20L)
    txt <- paste(utils::capture.output(print(shown, row.names = FALSE)), collapse = "\n")
    if (nrow(dd) > 20L) txt <- paste0(txt, "\n(", nrow(dd) - 20L, " more rows not shown)")
    msgs <- c(msgs, paste0(
      "To be uniquely identifying, the ID variable(s) should not have any duplicates. ",
      "The ID variable(s) ", paste(idvars, collapse = " "), " has duplicate ",
      "observations in the following values:\n", txt))
  }
  if (length(msgs)) {
    what <- if (any_miss) "should never be missing" else
      "do not uniquely identify the observations"
    ietk_error(paste(msgs, collapse = "\n"), "\nThe variable(s) ",
               paste(idvars, collapse = " "), " ", what, ".", rc = 459)
  }
  invisible(TRUE)
}

iesave_rows_txt <- function(rows) {
  if (length(rows) > 20L) {
    paste0(paste(rows[1:20], collapse = ", "), ", ... (", length(rows) - 20L, " more)")
  } else {
    paste(rows, collapse = ", ")
  }
}

#' Time stamp in the format of Stata's c(current_time) c(current_date)
#' @noRd
iesave_timestamp <- function(time = Sys.time()) {
  lt <- as.POSIXlt(time)
  paste0(format(lt, "%H:%M:%S"), " ", lt$mday, " ", month.abb[lt$mon + 1L], " ",
         lt$year + 1900L)
}

#' An R analogue of Stata's datasignature: N:k:md5 of names and values
#' @noRd
iesave_datasignature <- function(data) {
  tf <- tempfile()
  on.exit(unlink(tf))
  con <- file(tf, open = "wb")
  for (v in names(data)) {
    x <- data[[v]]
    if (is.factor(x)) x <- as.integer(x)
    if (inherits(x, "Date") || inherits(x, "POSIXt")) x <- as.numeric(x)
    s <- if (is.numeric(x) || is.logical(x)) {
      ifelse(is.na(x), ".", sprintf("%.17g", as.numeric(x)))
    } else {
      ifelse(is.na(x), "", as.character(x))
    }
    writeLines(enc2utf8(c(v, s)), con, useBytes = TRUE)
  }
  close(con)
  paste0(nrow(data), ":", ncol(data), ":", unname(tools::md5sum(tf)))
}

#' Classify each variable as Stata's iesave does
#'
#' str: character; date: Date, POSIXct or a numeric variable with a Stata
#' %td/%tc format; cat: factor or numeric with value labels; cont: other
#' numeric or logical variables.
#' @noRd
iesave_var_types <- function(data) {
  kind <- vapply(data, function(x) {
    if (is.character(x)) return("str")
    if (inherits(x, "Date") || inherits(x, "POSIXct")) return("date")
    fs <- attr(x, "format.stata", exact = TRUE)
    if (is.numeric(x) && !is.null(fs) && grepl("^%-?t", fs)) return("date")
    if (is.factor(x)) return("cat")
    if (is.numeric(x) || is.logical(x)) {
      if (!is.null(value_labels(x))) return("cat")
      return("cont")
    }
    "other"
  }, character(1))
  if (any(kind == "other")) {
    bad <- names(data)[kind == "other"]
    ietk_error("The variable(s) ", paste(bad, collapse = ", "), " have a type that ",
               "cannot be saved in a Stata data set (", paste(unique(vapply(
                 data[bad], function(x) class(x)[1], character(1))), collapse = ", "),
               ").", rc = 198)
  }
  data.frame(name = names(data), kind = unname(kind), stringsAsFactors = FALSE)
}

#' The Stata storage type a variable gets after Stata's compress
#' @noRd
iesave_stata_type <- function(x) {
  if (is.character(x)) {
    len <- nchar(enc2utf8(x[!is.na(x)]), type = "bytes")
    w <- max(c(1L, len))
    return(if (w > 2045L) "strL" else paste0("str", w))
  }
  if (is.factor(x)) x <- as.integer(x)
  if (inherits(x, "POSIXct")) return("double")
  v <- as.numeric(x)
  v <- v[!is.na(v)]
  if (!length(v)) return("byte")
  if (all(v == round(v))) {
    if (all(v >= -127 & v <= 100)) return("byte")
    if (all(v >= -32767 & v <= 32740)) return("int")
    if (all(v >= -2147483647 & v <= 2147483620)) return("long")
  }
  "double"
}

#' Stata's %9.4g display format, exactly
#'
#' Validated against Stata 19.5 on 40,000 values from 1e-10 to 1e12. Numbers
#' between 1e-5 and 1e7 use fixed notation with four significant digits
#' (all integer digits are kept, at most seven decimals), others use
#' exponential notation with three. Halves are rounded away from zero.
#' Rounding up to a new power of ten with no decimals left switches to
#' exponential notation with two significant digits, as Stata does.
#' The result is right-justified in nine characters.
#' @noRd
stata_fmt_9_4g <- function(x) {
  s <- vapply(x, function(z) {
    if (is.na(z)) return(".")
    if (z == 0) return("0")
    a <- abs(z)
    sg <- if (z < 0) "-" else ""
    e <- as.integer(sub("^.*e", "", sprintf("%.40e", a)))
    if (e >= -5L && e <= 6L) {
      d <- min(7L, max(0L, 3L - e))
      s <- stata_round_fixed(a, d)
      if (d == 0L && nchar(s) > e + 1L) return(paste0(sg, stata_round_exp(a, 1L)))
      if (d > 0L) s <- sub("\\.?0+$", "", s)
      s <- sub("^0\\.", ".", s)
      if (s == "0") return("0")
      return(paste0(sg, s))
    }
    paste0(sg, stata_round_exp(a, 2L))
  }, character(1), USE.NAMES = FALSE)
  formatC(s, width = 9L)
}

# Fixed notation with d decimals; exact binary value, ties away from zero
stata_round_fixed <- function(a, d) {
  full <- sprintf("%.*f", d + 60L, a)
  if (grepl("^50*$", substring(full, nchar(full) - 59L))) a <- a * (1 + 1e-13)
  sprintf("%.*f", d, a)
}

# Exponential notation with d decimals in the mantissa; ties away from zero
stata_round_exp <- function(a, d) {
  mant <- sub("e.*$", "", sprintf("%.*e", d + 60L, a))
  if (grepl("^50*$", substring(mant, nchar(mant) - 59L))) a <- a * (1 + 1e-13)
  sprintf("%.*e", d, a)
}

#' Stata's %td and %tc display formats (values are floored, as in Stata)
#' @noRd
stata_fmt_date <- function(v, fmt) {
  mon <- c("jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct",
           "nov", "dec")
  if (fmt == "%tc") {
    out <- vapply(v, function(z) {
      if (is.na(z)) return(".")
      lt <- as.POSIXlt(floor(z / 1000) - 315619200, origin = "1970-01-01", tz = "UTC")
      sprintf("%02d%s%04d %02d:%02d:%02d", lt$mday, mon[lt$mon + 1L], lt$year + 1900L,
              lt$hour, lt$min, as.integer(floor(lt$sec)))
    }, character(1), USE.NAMES = FALSE)
    return(formatC(out, width = 18L))
  }
  out <- vapply(v, function(z) {
    if (is.na(z)) return(".")
    lt <- as.POSIXlt(as.Date(floor(z) - 3653, origin = "1970-01-01"))
    sprintf("%02d%s%04d", lt$mday, mon[lt$mon + 1L], lt$year + 1900L)
  }, character(1), USE.NAMES = FALSE)
  formatC(out, width = 9L)
}

#' A date variable as Stata numbers (days or milliseconds since 1960) and
#' its Stata display format
#' @noRd
iesave_stata_date <- function(x) {
  if (inherits(x, "Date")) return(list(v = as.numeric(x) + 3653, fmt = "%td"))
  if (inherits(x, "POSIXct")) {
    return(list(v = (as.numeric(x) + 315619200) * 1000, fmt = "%tc"))
  }
  fs <- attr(x, "format.stata", exact = TRUE)
  list(v = as.numeric(x), fmt = fs)
}

#' Percentiles as Stata's summarize, detail computes them
#' @noRd
stata_pctile <- function(x, p) {
  x <- sort(x)
  n <- length(x)
  vapply(p, function(q) {
    P <- n * q / 100
    if (abs(P - round(P)) < 1e-9 && round(P) >= 1 && round(P) < n) {
      (x[round(P)] + x[round(P) + 1]) / 2
    } else {
      x[min(n, max(1, ceiling(P)))]
    }
  }, numeric(1))
}

#' Build the report lines
#' @noRd
iesave_report_lines <- function(data, types, r_ext, idvars, N, numvars, dtaversion,
                                datasig, user, time, alpha) {
  md <- r_ext == "md"
  item <- if (md) "- " else ""
  bf <- if (md) "**" else ""
  sep <- if (md) " " else ","
  hl <- function(label, value) paste0(item, bf, label, bf, sep, value)

  lines <- c(
    paste0("This report was created by the R function iesave() in the ietoolkit R ",
           "package (version ", ietk_r_version(), "), a port of the Stata command ",
           "iesave (ietoolkit version 7.5). Read more about this command and the ",
           "purpose of this report on https://dimewiki.worldbank.org/iesave"),
    "",
    hl("Number of observations:", N),
    hl("Number of variables:", numvars),
    hl("ID variable(s):", paste(idvars, collapse = " ")),
    hl(".dta version used:", dtaversion),
    hl("Data signature:", datasig),
    hl("Last saved by:", user),
    hl("Last saved at:", time),
    ""
  )

  vars_of <- function(kind) {
    v <- types$name[types$kind == kind]
    if (alpha) sort(v, method = "radix") else v
  }
  # A table row: fields joined, then Stata's trim(itrim()) of the line
  row <- function(fields) {
    line <- if (md) paste0("| ", paste(fields, collapse = " | "), " |") else
      paste(fields, collapse = ",")
    trimws(gsub(" {2,}", " ", line))
  }
  section <- function(title, header, rows) {
    out <- if (md) c(paste0("## ", title), "") else title
    if (md) {
      out <- c(out, paste0("| ", paste(header, collapse = " | "), " |"),
               paste0("|", strrep("---|", length(header))))
    } else {
      out <- c(out, paste(header, collapse = ","))
    }
    c(out, rows, "")
  }
  qlab <- function(x) paste0("\"", var_label(x), "\"")
  nonmiss <- function(x) {
    if (is.character(x)) x[!is.na(x) & x != ""] else x[!is.na(x)]
  }

  # String variables
  v <- vars_of("str")
  if (length(v)) {
    rows <- vapply(v, function(nm) {
      x <- data[[nm]]
      ok <- nonmiss(x)
      row(c(nm, qlab(x), iesave_stata_type(x), length(ok), length(unique(ok))))
    }, character(1))
    lines <- c(lines, section("Variable type: String",
                              c("Name", "Label", "Type", "Complete obs", "Number of levels"),
                              rows))
  }

  # Continuous variables
  v <- vars_of("cont")
  if (length(v)) {
    rows <- vapply(v, function(nm) {
      x <- data[[nm]]
      ok <- as.numeric(nonmiss(x))
      n <- length(ok)
      st <- if (n) {
        c(mean(ok), if (n > 1) stats::sd(ok) else NA, min(ok),
          stata_pctile(ok, c(25, 50, 75)), max(ok))
      } else rep(NA_real_, 7)
      row(c(nm, qlab(x), iesave_stata_type(x), n, stata_fmt_9_4g(st)))
    }, character(1))
    lines <- c(lines, section("Variable type: Continuous",
                              c("Name", "Label", "Type", "Complete obs", "Mean", "Std Dev",
                                "p0", "p25", "p50", "p75", "p100"), rows))
  }

  # Date variables
  v <- vars_of("date")
  if (length(v)) {
    rows <- vapply(v, function(nm) {
      x <- data[[nm]]
      sd_ <- iesave_stata_date(x)
      ok <- sd_$v[!is.na(sd_$v)]
      n <- length(ok)
      fmt <- sd_$fmt
      disp <- function(z) {
        if (fmt %in% c("%td", "%tc")) stata_fmt_date(z, fmt) else stata_fmt_9_4g(z)
      }
      if (n) {
        mid <- c(mean(ok), min(ok), stata_pctile(ok, 50), max(ok))
        sdv <- if (n > 1) stats::sd(ok) else NA
      } else {
        mid <- rep(NA_real_, 4)
        sdv <- NA
      }
      d <- disp(mid)
      row(c(nm, qlab(x), fmt, n, length(unique(ok)), d[1], stata_fmt_9_4g(sdv),
            d[2], d[3], d[4]))
    }, character(1))
    lines <- c(lines, section("Variable type: Date or date-time",
                              c("Name", "Label", "Format", "Complete obs", "Unique values",
                                "Mean", "Std Dev", "Min", "Median", "Max"), rows))
  }

  # Categorical variables
  v <- vars_of("cat")
  if (length(v)) {
    rows <- vapply(v, function(nm) {
      x <- data[[nm]]
      labs <- value_labels(x)
      codes <- if (is.factor(x)) as.integer(x) else as.numeric(x)
      ok <- codes[!is.na(codes)]
      lev <- sort(unique(ok))
      lab_codes <- suppressWarnings(as.numeric(names(labs)))
      n_unlab <- sum(!lev %in% lab_codes)
      cnt <- vapply(lev, function(l) sum(ok == l), numeric(1))
      o <- order(-cnt, lev)
      top <- utils::head(o, 5L)
      lab_of <- function(l) {
        i <- match(l, lab_codes)
        if (is.na(i)) "" else unname(labs[i])
      }
      topcount <- paste(vapply(top, function(i) paste0(lab_of(lev[i]), ":", cnt[i]),
                               character(1)), collapse = " ")
      row(c(nm, qlab(x), nm, length(ok), length(lev), n_unlab, trimws(topcount)))
    }, character(1))
    lines <- c(lines, section("Variable type: Categorical",
                              c("Name", "Label", "Value label", "Complete obs",
                                "Number of levels", "Number of unlabeled levels",
                                "Top count"), rows))
  }
  unname(lines)
}

#' Turn `labels` attributes into haven value labels before writing a .dta file
#' @noRd
iesave_haven_labels <- function(data) {
  for (v in names(data)) {
    x <- data[[v]]
    labs <- attr(x, "labels", exact = TRUE)
    if (!is.null(labs) && !inherits(x, "haven_labelled") && is.numeric(x)) {
      lab <- attr(x, "label", exact = TRUE)
      if (is.integer(x) && all(labs == round(labs))) {
        labs2 <- stats::setNames(as.integer(labs), names(labs))
      } else {
        x <- as.double(x)
        labs2 <- stats::setNames(as.double(labs), names(labs))
      }
      data[[v]] <- haven::labelled(as.vector(x), labels = labs2, label = lab)
    }
  }
  data
}

#' Normalise the fields of an iesave report that cannot match across Stata
#' and R
#'
#' Used by the validation tests and the website article to compare a report
#' written by `iesave()` with the one Stata writes. It replaces the first
#' line (it names the program), the data signature and the time and user of
#' saving with placeholders. In the categorical table it replaces the name of
#' the value label, reduces the number of unlabelled levels to 0 or 1 (Stata
#' 7.5 reports 1 for any positive number), and sorts levels with the same
#' count by label in "Top count" (Stata orders ties arbitrarily); if the
#' five levels shown end in a tie that continues beyond them, the labels of
#' that tie are masked, as which of them Stata shows is arbitrary.
#' @noRd
iesave_normalize_report <- function(lines) {
  md <- any(startsWith(lines, "- **"))
  lines[1] <- "<first line names the program>"
  for (f in c("Data signature:", "Last saved by:", "Last saved at:")) {
    key <- if (md) paste0("- **", f, "**") else f
    i <- startsWith(lines, key)
    lines[i] <- paste0(key, " <", f, " differs by design>")
  }
  split_row <- function(l) {
    if (md) strsplit(sub(" \\|$", "", sub("^\\| ", "", l)), " | ", fixed = TRUE)[[1]]
    else scan(text = l, what = "", sep = ",", quote = "\"", quiet = TRUE,
              strip.white = TRUE)
  }
  start <- grep("Variable type: Categorical", lines, fixed = TRUE)
  if (length(start)) {
    i <- start + if (md) 4L else 2L
    while (i <= length(lines) && nzchar(lines[i])) {
      f <- split_row(lines[i])
      f[3] <- "<value label name>"
      f[6] <- as.character(min(as.integer(f[6]), 1L))
      ent <- regmatches(f[7], gregexpr("(.*?):(\\d+)(?= |$)", f[7], perl = TRUE))[[1]]
      ent <- trimws(ent)
      lab <- sub(":\\d+$", "", ent)
      cnt <- as.integer(sub("^.*:", "", ent))
      if (length(ent) == 5L && as.integer(f[5]) > 5L) lab[cnt == min(cnt)] <- "*"
      o <- order(-cnt, lab)
      f[7] <- paste(paste0(lab[o], ":", cnt[o]), collapse = " ")
      lines[i] <- paste(f, collapse = " | ")
      i <- i + 1L
    }
  }
  lines
}
