#' Match base observations to target observations on one continuous variable
#'
#' `iematch()` is the R port of the Stata command `iematch`. Observations with
#' `grpdummy == 1` (base observations) are matched to the observations with
#' `grpdummy == 0` (target observations) that are nearest in `matchvar`. The
#' function returns `data` with the same new variables, holding the same
#' values, as the Stata command adds to the data in memory.
#'
#' @section Matching algorithm:
#' In a one-to-one match each unmatched observation prefers the nearest
#' unmatched observation of the other group. When two observations are
#' equally far below and above, the observation with the higher value in
#' `matchvar` is preferred. Pairs that prefer each other are matched, and the
#' step is repeated until every base observation is matched or excluded by
#' `maxdiff`. A many-to-one match (`m1 = TRUE`) matches every base
#' observation to its preferred target observation in a single step. With
#' `maxmatch`, the many-to-one match proceeds in rounds as the one-to-one
#' match does, and a target observation leaves the pool once `maxmatch` base
#' observations are matched to it. The implementation follows the Stata code
#' step by step, including its sort orders and its treatment of missing
#' values, so that the matches are the same as Stata's.
#'
#' @section Ties and randomness:
#' Stata breaks ties in `matchvar` with a uniform random variable drawn
#' after `set seed`. Without `seedok`, both commands stop when two base
#' observations or two target observations share a value of `matchvar`.
#' Ties between one base and one target observation are allowed; they cannot
#' change the result, and the R results then equal Stata's. With
#' `seedok = TRUE` and duplicated values, R breaks the ties with
#' [stats::runif()], so the match is reproducible in R after [set.seed()],
#' but it is not the same draw as Stata's (Stata draws from its KISS32
#' generator under version 12 after an unstable sort), and tied observations
#' may be matched to different partners than in Stata. The matched values,
#' differences and counts per value of `matchvar` are the same.
#'
#' @section Storage type:
#' Stata stores the working and output variables in the default storage type
#' (`set type`). `type = "double"` reproduces Stata under `set type double`.
#' `type = "float"` reproduces Stata's factory setting, `set type float`: the
#' values compared and the differences in `_matchDiff` are then rounded to
#' single precision, as Stata rounds them, and can select different matches
#' when two candidates are almost equally far away.
#'
#' @section Stata quirks kept in the port:
#' The default `_ID` variable is the row number within the sample defined by
#' `subset` and is not added to the data. In a many-to-one match without
#' `maxmatch`, `_matchDiff` of a matched target observation is its distance
#' to its own nearest base observation, and matched base observations also
#' receive the `_matchCount` of their group. With `maxmatch` and no base
#' observations, every target observation is coded as matched. Stata's
#' one-to-one and `maxmatch` loops can run forever when rounding (under
#' `type = "float"`) makes two observations prefer each other's neighbours in
#' a cycle; R stops with an error in that situation instead.
#'
#' @param data A data frame.
#' @param grpdummy Name of the group dummy: 1 for base observations, 0 for
#'   target observations, `NA` for observations excluded from the match.
#' @param matchvar Name of the numeric variable to match on.
#' @param idvar Name of a variable that uniquely and fully identifies the
#'   observations in the sample. If `NULL`, the row number within the sample
#'   is used, as Stata's generated `_ID` variable.
#' @param m1 Allow many-to-one matches.
#' @param maxdiff Maximum difference in `matchvar` allowed in a match. A
#'   positive number.
#' @param maxmatch Maximum number of base observations matched to each
#'   target observation. A positive integer; requires `m1 = TRUE`.
#' @param seedok Allow duplicated values of `matchvar` within the base or
#'   the target observations (see the section on ties).
#' @param matchidname,matchdiffname,matchresultname,matchcountname Names of
#'   the new variables. Defaults `_matchID`, `_matchDiff`, `_matchResult` and
#'   `_matchCount`; `matchcountname` requires `m1 = TRUE`.
#' @param replace Replace existing variables with the names of the new
#'   variables.
#' @param subset Optional logical expression evaluated in `data`, the
#'   equivalent of Stata's `if`.
#' @param type Storage type of the computed values, `"double"` (default) or
#'   `"float"` (see the section on storage type).
#'
#' @return `data` with the new variables added at the end (existing
#'   variables of the same names are replaced when `replace = TRUE`):
#'   \describe{
#'     \item{`_matchResult`}{1 matched, 0 target observation not matched,
#'       and `NA` otherwise. As in Stata, each `NA` carries the reason as a
#'       tagged missing value in the format of the haven package:
#'       `.d` no match within `maxdiff`, `.t` no more eligible target
#'       observations, `.i` excluded by `subset`, `.g` missing `grpdummy`,
#'       `.m` missing `matchvar`. Read the codes with `haven::na_tag()` or
#'       from the `result_codes` element described below. The variable has
#'       Stata's variable label and value labels as `label` and `labels`
#'       attributes.}
#'     \item{`_matchID`}{The ID of the target observation of the pair or
#'       group, of the same type as `idvar`.}
#'     \item{`_matchDiff`}{The difference in `matchvar` within the pair, or
#'       between a base observation and its target in a many-to-one match.}
#'     \item{`_matchCount`}{Only with `m1 = TRUE`: the number of base
#'       observations in the group.}
#'   }
#'   The Stata command returns no `r()` results. The R function attaches the
#'   attribute `"iematch"`, a list with `result_codes` (the result of each
#'   row as Stata writes it: `"1"`, `"0"`, `".d"`, `".t"`, `".i"`, `".g"`,
#'   `".m"`), `table` (the result table Stata prints: number of base, target
#'   and, if any, missing-group observations per result), `excluded` (the
#'   notes on excluded observations) and `names` (the names of the new
#'   variables). The table and notes are also shown as messages.
#' @export
#' @examples
#' d <- ie_sample
#' d$score <- d$consumption / 1000 + d$educ_years / 100 + d$hh_size / 7
#'
#' # One-to-one match of Treatment A to Control households
#' m <- iematch(d, grpdummy = "tmt", matchvar = "score", idvar = "hhid",
#'              subset = treatment != 2)
#' head(m[m$treatment == 1, c("hhid", "score", "_matchResult", "_matchID",
#'                             "_matchDiff")])
#' attr(m, "iematch")$table
#'
#' # Many-to-one match, at most two base observations per target
#' m1 <- iematch(d, grpdummy = "tmt", matchvar = "score", idvar = "hhid",
#'               m1 = TRUE, maxmatch = 2, maxdiff = 0.05)
#' table(attr(m1, "iematch")$result_codes, m1$tmt)
iematch <- function(data, grpdummy, matchvar, idvar = NULL, m1 = FALSE,
                    maxdiff = NULL, maxmatch = NULL, seedok = FALSE,
                    matchidname = NULL, matchdiffname = NULL,
                    matchresultname = NULL, matchcountname = NULL,
                    replace = FALSE, subset = NULL, type = c("double", "float")) {

  stopifnot(is.data.frame(data))
  data <- as.data.frame(data)
  type <- match.arg(type)
  st <- if (type == "float") iematch_float else identity
  N <- nrow(data)

  # ---- syntax checks (Stata: syntax) ----------------------------------------
  if (missing(grpdummy) || is.null(grpdummy)) {
    stop("The argument `grpdummy` is required.", call. = FALSE)
  }
  if (missing(matchvar) || is.null(matchvar)) {
    stop("The argument `matchvar` is required.", call. = FALSE)
  }
  for (a in c("grpdummy", "matchvar", "idvar", "matchidname", "matchdiffname",
              "matchresultname", "matchcountname")) {
    v <- get(a)
    if (!is.null(v) && !(is.character(v) && length(v) == 1L && !is.na(v))) {
      stop("`", a, "` must be a single string.", call. = FALSE)
    }
  }
  check_vars(data, grpdummy, "grpdummy")
  check_vars(data, matchvar, "matchvar")
  if (!is.null(idvar)) check_vars(data, idvar, "idvar")
  if (!is.null(maxdiff)) {
    if (!is.numeric(maxdiff) || length(maxdiff) != 1L || is.na(maxdiff) ||
        maxdiff <= 0) {
      stop("`maxdiff` must be a single number greater than 0.", call. = FALSE)
    }
  }
  if (!is.null(maxmatch)) {
    if (!is.numeric(maxmatch) || length(maxmatch) != 1L || is.na(maxmatch) ||
        maxmatch <= 0 || maxmatch != round(maxmatch)) {
      stop("`maxmatch` must be a single integer greater than 0.", call. = FALSE)
    }
  }
  m1 <- isTRUE(m1)
  replace <- isTRUE(replace)

  # ---- sample (Stata: marksample touse; keep if `touse') --------------------
  sub <- eval(substitute(subset), data, parent.frame())
  excluded <- character(0)
  if (is.null(sub)) {
    touse <- rep(TRUE, N)
  } else {
    if (!is.logical(sub) || length(sub) != N) {
      stop("`subset` must evaluate to a logical vector with one value per row.",
           call. = FALSE)
    }
    touse <- !is.na(sub) & sub
    if (sum(!touse) > 0) {
      excluded <- c(excluded, paste0(sum(!touse), " observation(s) were excluded ",
                                     "in `subset`: (", deparse1(substitute(subset)), ")."))
    }
  }
  rows <- which(touse)

  # ---- ID variable ----------------------------------------------------------
  if (is.null(idvar)) {
    if ("_ID" %in% names(data) && !replace) {
      stop("A variable with name _ID is already defined. Either drop this ",
           "variable manually, use `replace = TRUE` or specify a variable in ",
           "`idvar` that fully and uniquely identifies the data set.", call. = FALSE)
    }
    id_all <- rep(NA_real_, N)
    id_all[rows] <- seq_along(rows)
    id_name <- "_ID"
  } else {
    id_all <- data[[idvar]]
    if (is.factor(id_all)) id_all <- as.character(id_all)
    if (is.logical(id_all)) id_all <- as.integer(id_all)
    if (!is.numeric(id_all) && !is.character(id_all)) {
      stop("`idvar` must be a numeric or character variable.", call. = FALSE)
    }
    id_name <- idvar
  }
  id_s <- id_all[rows]
  id_miss <- if (is.character(id_s)) is.na(id_s) | id_s == "" else is.na(id_s)
  if (any(id_miss) || anyDuplicated(id_s)) {
    stop("Variable ", id_name, " specified in `idvar` does not fully and ",
         "uniquely identify the observations in the data set. ", id_name,
         " either has duplicates or missing values which is not allowed. Make ",
         id_name, " uniquely and fully identifying or exclude the observations ",
         "using `subset`.", call. = FALSE)
  }

  # ---- names of the output variables ----------------------------------------
  user_names <- c(idvar, matchidname, matchdiffname, matchresultname, matchcountname)
  dups <- unique(user_names[duplicated(user_names)])
  if (length(dups)) {
    stop("The variable name(s) [", paste(dups, collapse = " "), "] was used ",
         "twice or more in the arguments that name the output variables. Make ",
         "sure that no name is used more than once.", call. = FALSE)
  }
  res_name <- iematch_check_name("_matchResult", "matchresultname", matchresultname,
                                 data, replace)
  id_out <- iematch_check_name("_matchID", "matchidname", matchidname, data, replace)
  diff_name <- iematch_check_name("_matchDiff", "matchdiffname", matchdiffname,
                                  data, replace)
  count_name <- NULL
  if (m1) {
    count_name <- iematch_check_name("_matchCount", "matchcountname", matchcountname,
                                     data, replace)
  }
  if (!is.null(matchcountname) && !m1) {
    stop("`matchcountname` may only be used together with `m1 = TRUE`.",
         call. = FALSE)
  }
  out_names <- c(res_name, id_out, diff_name, count_name)
  if (anyDuplicated(out_names)) {
    stop("The variable ", out_names[duplicated(out_names)][1], " would be ",
         "created twice. Use different names for the output variables.",
         call. = FALSE)
  }
  inputs <- c(grpdummy, matchvar, idvar)
  clash <- intersect(out_names, inputs)
  if (length(clash)) {
    stop("The output variable name(s) [", paste(clash, collapse = " "), "] may ",
         "not be the same as `grpdummy`, `matchvar` or `idvar`.", call. = FALSE)
  }

  # ---- group dummy ----------------------------------------------------------
  grp_all <- data[[grpdummy]]
  if (is.logical(grp_all)) grp_all <- as.integer(grp_all)
  dummy_msg <- paste0("The variable in grpdummy (", grpdummy, ") is not a dummy ",
                      "variable. The variable is only allowed to have the values ",
                      "1, 0 or missing. Observations with missing values in ",
                      "grpdummy are ignored by this command.")
  if (!is.numeric(grp_all)) stop(dummy_msg, call. = FALSE)
  gs <- grp_all[rows]
  if (any(!is.na(gs) & !gs %in% c(0, 1))) stop(dummy_msg, call. = FALSE)
  n_miss_g <- sum(is.na(gs))
  if (n_miss_g > 0) {
    excluded <- c(excluded, paste0(n_miss_g, " observation(s) were excluded due to ",
                                   "missing value in grpdummy (", grpdummy, ")."))
  }
  rows <- rows[!is.na(gs)]

  # ---- match variable -------------------------------------------------------
  x_all <- data[[matchvar]]
  if (is.logical(x_all)) x_all <- as.integer(x_all)
  if (!is.numeric(x_all) || is.factor(x_all)) {
    stop("The variable to match on specified in matchvar (", matchvar, ") is not ",
         "a numeric variable.", call. = FALSE)
  }
  x_all <- as.numeric(x_all)
  n_miss_x <- sum(is.na(x_all[rows]))
  if (n_miss_x > 0) {
    excluded <- c(excluded, paste0(n_miss_x, " observation(s) were excluded due to ",
                                   "missing value in matchvar (", matchvar, ")."))
  }
  rows <- rows[!is.na(x_all[rows])]
  x <- x_all[rows]
  g <- as.numeric(grp_all[rows])
  n <- length(rows)

  if (!isTRUE(seedok) && anyDuplicated(data.frame(x, g))) {
    stop("There are base observations or target observations with duplicate ",
         "values in matchvar (", matchvar, "). To guarantee a replicable match ",
         "you must set a seed. To suppress this error after you have set the ",
         "seed with set.seed(), or if a replicable match is not important to ",
         "you, use `seedok = TRUE`.", call. = FALSE)
  }
  if (!m1 && sum(g == 0) < sum(g == 1)) {
    stop("There are more base observations than target observations. This is ",
         "not allowed in a one-to-one match. See `m1` for an alternative ",
         "matching where it is allowed to have more base observations than ",
         "target observations.", call. = FALSE)
  }
  if (!m1 && !is.null(maxmatch)) {
    stop("`maxmatch` can only be used when `m1 = TRUE`, as restricting to a ",
         "maximum number of matches is only applicable in a many-to-one match.",
         call. = FALSE)
  }

  # ---- matching -------------------------------------------------------------
  # Stata breaks ties in matchvar (and, under float storage, ties in the
  # rounded descending sort key) with a uniform draw. Draw only when such
  # ties exist, so the random-number stream is untouched otherwise.
  invsort <- st(-x)
  rand <- numeric(n)
  if (anyDuplicated(x) || anyDuplicated(invsort)) rand <- st(stats::runif(n))
  res <- iematch_engine(x, g, rand, st, m1, maxdiff, maxmatch)

  # ---- assemble output (Stata: merge back on the original sort order) ------
  codes <- rep(NA_character_, N)
  codes[rows] <- res$code
  codes[is.na(x_all)] <- ".m"
  codes[is.na(grp_all)] <- ".g"
  codes[!touse] <- ".i"

  idv <- as.vector(id_all)[rows]
  match_id <- idv[rep(NA_integer_, N)]
  match_id[rows] <- idv[res$match_idx]

  match_diff <- rep(NA_real_, N)
  match_diff[rows] <- res$diff

  result <- iematch_result_values(codes)
  attr(result, "label") <- "Matched obs = 1, not mathched = 0, all other different missing values"
  attr(result, "labels") <- stats::setNames(
    c(0, 1, iematch_tagged_na(c("i", "g", "m", "d", "t"))),
    c("Not Matched", "Matched", "Obs excluded due to if/in",
      paste("Missing value in", grpdummy), paste("Missing value in", matchvar),
      "No match within maxdiff", "No more eligible target obs"))
  attr(match_id, "label") <- if (m1) {
    "The ID of the target var in each matched group"
  } else {
    "The ID of the target var in each matched pair"
  }
  attr(match_diff, "label") <- if (m1) {
    "The difference in matchvar() between base obs and the target obs it matched with"
  } else {
    "The difference in matchvar() between base and target obs in each pair"
  }

  for (nm in out_names) data[[nm]] <- NULL
  data[[res_name]] <- result
  data[[id_out]] <- match_id
  data[[diff_name]] <- match_diff
  if (m1) {
    match_count <- rep(NA_real_, N)
    match_count[rows] <- res$count
    attr(match_count, "label") <- "The number of base obs this target obs matched with"
    data[[count_name]] <- match_count
  }

  tab <- iematch_table(codes, grp_all)
  if (length(excluded)) {
    message("Observations are excluded from the matching for the following reasons:\n",
            paste(excluded, collapse = "\n"))
  }
  message(paste(c("Output of matching result:",
                  utils::capture.output(print(tab))), collapse = "\n"))

  attr(data, "iematch") <- list(result_codes = codes, table = tab,
                                excluded = excluded,
                                names = c(result = res_name, id = id_out,
                                          diff = diff_name, count = count_name))
  data
}

#' Check the name of one output variable (Stata: iematchMatchVarCheck)
#' @noRd
iematch_check_name <- function(default, option, user, data, replace) {
  # Stata's list of default names omits _matchID and includes the unused
  # _noMatchReason; the first three of the others are forbidden.
  dflt <- c("_noMatchReason", "_matchDiff", "_matchResult", "_matchCount")
  oth <- setdiff(dflt, default)[1:3]
  if (!is.null(user) && user %in% c(oth, "_ID")) {
    stop("The new name specified in `", option, "` (", user, ") is not allowed ",
         "to be _ID, ", oth[1], ", ", oth[2], ", or ", oth[3], ".", call. = FALSE)
  }
  name <- if (is.null(user)) default else user
  if (name %in% names(data) && !replace) {
    what <- if (is.null(user)) {
      paste("A variable with name", name)
    } else {
      paste0("The variable name specified in `", option, "` (", user, ")")
    }
    stop(what, " is already defined in the data set. Either drop this variable, ",
         "use `replace = TRUE` or specify another variable name using `",
         option, "`.", call. = FALSE)
  }
  if (!iematch_valid_name(name)) {
    stop("The variable name specified in `", option, "` (", name, ") is not a ",
         "valid Stata variable name.", call. = FALSE)
  }
  name
}

#' Is a string a valid new Stata variable name?
#' @noRd
iematch_valid_name <- function(x) {
  reserved <- c("_all", "_b", "byte", "_coef", "_cons", "double", "float", "if",
                "in", "int", "long", "_n", "_N", "_pi", "_pred", "_rc", "_skip",
                "str#", "strL", "using", "with")
  grepl("^[A-Za-z_][A-Za-z0-9_]{0,31}$", x) && !x %in% reserved &&
    !grepl("^str[0-9]+$", x)
}

#' Round to single precision, as Stata stores a float
#' @noRd
iematch_float <- function(x) {
  ok <- is.finite(x)
  if (any(ok)) {
    x[ok] <- readBin(writeBin(x[ok], raw(), size = 4L), "double", size = 4L,
                     n = sum(ok))
  }
  x
}

#' The matching algorithm of iematch on the observations in the sample
#'
#' `x` is the match variable, `g` the group dummy, `rand` the tie-breaking
#' draw and `st` the storage rounding (identity for double). Observations are
#' referred to by their position; `pref` holds the position of the preferred
#' observation. Missing values of Stata's working variables are `Inf` in
#' `pref_diff` and `NA` in `pref`, so comparisons follow Stata's rule that
#' missing is larger than any number.
#' @noRd
iematch_engine <- function(x, g, rand, st, m1, maxdiff, maxmatch) {
  n <- length(x)
  matched <- rep(FALSE, n)
  pref <- rep(NA_integer_, n)
  pref_diff <- rep(Inf, n)
  code <- rep(NA_character_, n)
  count <- rep(NA_real_, n)
  invsort <- st(-x)
  invrand <- -rand
  base <- g == 1
  target <- g == 0

  # Stata: updatePrefDiffPreffID. Returns the row order Stata leaves the data
  # in (sort matched invsort invrand), used for the mutual-preference check.
  update_pref <- function() {
    u <- which(!matched)
    asc <- u[order(x[u], rand[u])]
    desc <- u[order(invsort[u], invrand[u])]
    nearest <- function(ord) {
      pos <- seq_along(ord)
      gg <- g[ord]
      last1 <- cummax(ifelse(gg == 1, pos, 0L))
      last0 <- cummax(ifelse(gg == 0, pos, 0L))
      other <- ifelse(gg == 1, last0, last1)
      idx <- rep(NA_integer_, length(ord))
      idx[other > 0] <- ord[other[other > 0]]
      val <- st(x[idx])
      d <- st(abs(x[ord] - val))
      d[is.na(d)] <- Inf
      list(idx = idx, diff = d)
    }
    up <- nearest(asc)
    do <- nearest(desc)
    diffup <- idup <- rep(NA, n)
    diffup[asc] <- up$diff
    idup[asc] <- up$idx
    diffdo <- iddo <- rep(NA, n)
    diffdo[desc] <- do$diff
    iddo[desc] <- do$idx
    use_do <- diffdo[u] <= diffup[u]
    pref[u] <<- ifelse(use_do, iddo[u], idup[u])
    pref_diff[u] <<- ifelse(use_do, diffdo[u], diffup[u])
    m <- which(matched)
    c(desc, m[order(invsort[m], invrand[m])])
  }

  apply_maxdiff <- function(set_matched = TRUE) {
    if (is.null(maxdiff)) return(invisible())
    over <- pref_diff > maxdiff
    if (set_matched) matched[over & base] <<- TRUE
    code[over & base] <<- ".d"
    pref[over] <<- NA_integer_
  }

  # Stata: replace matched = 1 if [cond] & matched == 0 & prefID == idvar[_n-1]
  # & prefID[_n-1] == idvar, then the same with _n+1, in the current row order.
  mutual <- function(ord, cond) {
    k <- length(ord)
    if (k < 2L) return(invisible())
    p <- pref[ord]
    prev <- c(NA, ord[-k])
    nxt <- c(ord[-1L], NA)
    p_prev <- c(NA, p[-k])
    p_next <- c(p[-1L], NA)
    hit1 <- cond[ord] & !matched[ord] & !is.na(p) & !is.na(prev) & p == prev &
      !is.na(p_prev) & p_prev == ord
    matched[ord[hit1]] <<- TRUE
    hit2 <- cond[ord] & !matched[ord] & !is.na(p) & !is.na(nxt) & p == nxt &
      !is.na(p_next) & p_next == ord
    matched[ord[hit2]] <<- TRUE
  }

  no_progress <- function() {
    stop("The matching does not converge: in one round no observation was ",
         "matched or excluded. Stata's iematch loops forever on these data. ",
         "This happens when rounding makes observations prefer each other's ",
         "neighbours in a cycle; use type = \"double\" or a match variable ",
         "without near ties.", call. = FALSE)
  }

  if (!m1) {
    # ---- one-to-one ----
    while (sum(base & !matched) > 0) {
      before <- matched
      ord <- update_pref()
      apply_maxdiff()
      mutual(ord, rep(TRUE, n))
      if (identical(before, matched)) no_progress()
    }
  } else if (is.null(maxmatch)) {
    # ---- many-to-one without a maximum ----
    update_pref()
    apply_maxdiff(set_matched = FALSE)
    pref[target] <- which(target)
    has <- !is.na(pref)
    tab <- tabulate(pref[has], nbins = n)
    count[has] <- tab[pref[has]] - 1
    pref[!is.na(count) & count == 0] <- NA_integer_
    matched <- is.na(count) | count != 0
    count[!is.na(count) & count == 0] <- NA_real_
  } else {
    # ---- many-to-one with a maximum ----
    mmpref <- rep(NA_integer_, n)
    left <- sum(base & !matched)
    while (left > 0) {
      before <- matched
      ord <- update_pref()
      apply_maxdiff()
      mutual(ord, base)
      sel <- base & matched
      mmpref[sel] <- pref[sel]
      mmpref[target] <- which(target)
      # bys maxmatchprefid: replace matchcount = _N - 1 if result != .d
      key <- ifelse(is.na(mmpref), 0L, mmpref)
      size <- tabulate(key + 1L, nbins = n + 1L)
      upd <- is.na(code) | code != ".d"
      count[upd] <- size[key[upd] + 1L] - 1
      full <- target & !is.na(count) & count == maxmatch & upd
      matched[full] <- TRUE
      left <- sum(base & !matched)
      if (sum(target & !matched) == 0) {
        left <- -1
        code[base & !matched] <- ".t"
      } else if (left > 0 && identical(before, matched)) {
        no_progress()
      }
    }
    notd <- is.na(code) | code != ".d"
    matched[target & (is.na(count) | count >= 1) & notd] <- TRUE
    pref_diff[target] <- Inf
    count <- ifelse(matched & notd, count, NA_real_)
  }
  if (!m1) count <- rep(NA_real_, n)

  # ---- output variables ----
  diff <- rep(NA_real_, n)
  diff[matched] <- pref_diff[matched]
  diff[is.infinite(diff)] <- NA_real_
  match_idx <- rep(NA_integer_, n)
  match_idx[matched & target] <- which(matched & target)
  match_idx[matched & base] <- pref[matched & base]
  isd <- !is.na(code) & code == ".d"
  diff[isd] <- NA_real_
  code[matched & !isd] <- "1"
  code[!matched & target] <- "0"
  list(code = code, match_idx = match_idx, diff = diff, count = count)
}

#' A tagged missing value, as haven::tagged_na() creates it
#' @noRd
iematch_tagged_na <- function(tag) {
  vapply(tag, function(t) {
    b <- writeBin(NA_real_, raw(), endian = "little")
    b[5L] <- charToRaw(t)
    readBin(b, "double", endian = "little")
  }, numeric(1), USE.NAMES = FALSE)
}

#' The tag of a tagged missing value, as haven::na_tag() reads it
#' @noRd
iematch_na_tag <- function(x) {
  vapply(x, function(v) {
    if (!is.na(v)) return(NA_character_)
    b <- writeBin(v, raw(), endian = "little")[5L]
    if (b == as.raw(0)) NA_character_ else rawToChar(b)
  }, character(1), USE.NAMES = FALSE)
}

#' Numeric values of _matchResult from the Stata result codes
#' @noRd
iematch_result_values <- function(codes) {
  out <- rep(NA_real_, length(codes))
  out[codes %in% "1"] <- 1
  out[codes %in% "0"] <- 0
  for (t in c("d", "t", "i", "g", "m")) {
    hit <- codes %in% paste0(".", t)
    if (any(hit)) out[hit] <- iematch_tagged_na(t)
  }
  out
}

#' The result table that Stata prints after matching
#' @noRd
iematch_table <- function(codes, grp) {
  order <- c("1", "0", ".d", ".t", ".i", ".g", ".m")
  text <- c("1" = "Matched", "0" = "Not matched", ".d" = "No match within maxdiff()",
            ".t" = "No more target obs", ".i" = "Excluded using if/in",
            ".g" = "Missing grpdummy()", ".m" = "Missing matchvar()")
  used <- order[order %in% codes]
  miss <- is.na(grp)
  cols <- list(`1 (base)` = !miss & grp == 1, `0 (target)` = !miss & grp == 0)
  if (any(miss)) cols$missing <- miss
  tab <- vapply(cols, function(cl) vapply(used, function(r) sum(codes == r & cl),
                                          numeric(1)), numeric(length(used)))
  tab <- matrix(tab, nrow = length(used), dimnames = list(used, names(cols)))
  tab <- rbind(tab, `N per group` = vapply(cols, sum, numeric(1)))
  rownames(tab) <- c(paste(used, text[used]), "N per group")
  tab
}
