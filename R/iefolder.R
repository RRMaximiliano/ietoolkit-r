#' Set up DIME's standard project folders and master scripts
#'
#' `iefolder()` is the R port of the Stata command `iefolder`. It creates the
#' `DataWork` folder of a project with DIME's standard folder structure and
#' the master scripts that define a path to every main folder, and it adds
#' folders for data collection rounds, units of observation and subfolders
#' to an existing `DataWork` folder. When an item is added, the project
#' master script is edited in place: the lines written by `iefolder` mark
#' where new content goes, and all other lines, including manual edits, are
#' kept as they are.
#'
#' @section Item types:
#' * `"project"` creates `DataWork`, `DataWork/MasterData`,
#'   `DataWork/EncryptedData`, the project master script and the
#'   `global_setup` script for constants.
#' * `"round"` creates the round folder (`DataSets`, `Dofiles`, `Output`,
#'   `Documentation`, `Questionnaire` and their subfolders), the encrypted
#'   round folder in `EncryptedData`, a round master script and one master
#'   script per task (import, cleaning, construct, analysis). The project
#'   master script gets the paths to the round folders and a block that runs
#'   the round master script.
#' * `"unitofobs"` creates a folder for a unit of observation in
#'   `MasterData` and in `EncryptedData`.
#' * `"subfolder"` creates a folder in `DataWork` (and in `EncryptedData`)
#'   in which rounds can be organised with the `subfolder` argument.
#'
#' Names of rounds, units of observation and subfolders, and their
#' abbreviations, must be unique across all item types. They may contain
#' only letters, numbers and underscores, must start with a letter and must
#' have at least two characters.
#'
#' @section Language:
#' With `language = "stata"` the function writes the same folders and the
#' same do-files as the Stata command, byte for byte except for the date in
#' the "Last date modified" lines and the project folder path, which depend
#' on when and where the command runs. The package validation compares this
#' output with Stata's. With `language = "r"` (the default) the folder
#' structure is the same, and the do-files are replaced by R scripts with
#' the same sections and comments: `DataWork/main.R` (project master),
#' `DataWork/global_setup.R`, `<round>_main.R` in each round folder and
#' `<abbreviation>_<task>_main.R` for each task. Folder paths are R
#' variables instead of Stata globals, for example
#' `Baseline_dt <- file.path(Baseline, "DataSets")`.
#'
#' R is the default because users of an R package will usually want R
#' scripts; the Stata mode exists for teams that work in Stata and to
#' validate the port. When an item is added to an existing project and
#' `language` is not given, the language is taken from the project master
#' script that exists in `DataWork` (`main.R` or `Project_MasterDofile.do`).
#'
#' @param subcommand The subcommand. Only `"new"` exists. A complete Stata
#'   command line such as `"new round Baseline"` is also accepted, in which
#'   case `itemtype` and `itemname` are left out.
#' @param itemtype One of `"project"`, `"round"`, `"unitofobs"` or
#'   `"subfolder"`.
#' @param itemname Name of the round, unit of observation or subfolder. Not
#'   used with `"project"`.
#' @param projectfolder The folder in which `DataWork` is created (new
#'   projects) or already exists (all other item types).
#' @param abbreviation Optional abbreviation used in the folder paths of a
#'   round or a unit of observation instead of `itemname`, for example `"BL"`
#'   for `Baseline` gives `BL_dt` instead of `Baseline_dt`.
#' @param subfolder Name of a subfolder created earlier with
#'   `itemtype = "subfolder"`, in which a new round is created. Only used
#'   with rounds.
#' @param language `"r"` writes R scripts, `"stata"` writes the do-files of
#'   the Stata command. See the section Language.
#'
#' @return Invisibly, a list with the folders created (`folders`) and the
#'   files written or updated (`files`), as full paths.
#' @export
#' @examples
#' project <- file.path(tempdir(), "ProjectABC")
#' dir.create(project)
#' iefolder("new", "project", projectfolder = project)
#' iefolder("new", "round", "Baseline", projectfolder = project,
#'          abbreviation = "BL")
#' iefolder("new", "unitofobs", "household", projectfolder = project)
#' list.files(file.path(project, "DataWork"), recursive = TRUE)
#'
#' # The same structure with the do-files of the Stata command
#' project2 <- file.path(tempdir(), "ProjectDEF")
#' dir.create(project2)
#' iefolder("new project", projectfolder = project2, language = "stata")
#' iefolder("new round Baseline", projectfolder = project2)
#' unlink(c(project, project2), recursive = TRUE)
iefolder <- function(subcommand, itemtype = NULL, itemname = NULL, projectfolder,
                     abbreviation = NULL, subfolder = NULL,
                     language = c("r", "stata")) {

  if (missing(projectfolder) || is.null(projectfolder) || !nzchar(projectfolder)) {
    stop("The argument `projectfolder` is required.", call. = FALSE)
  }
  projectfolder <- as.character(projectfolder)
  lang_given <- !missing(language)

  # ---- parse input (Stata: gettoken on the command line) --------------------
  tokens <- strsplit(trimws(paste(c(subcommand, itemtype, itemname), collapse = " ")),
                     "[[:space:]]+")[[1]]
  tok <- function(i) if (length(tokens) >= i) tokens[i] else ""
  sub_cmd <- tok(1)
  type <- tok(2)
  name <- tok(3)
  rest <- if (length(tokens) > 3) paste(tokens[-(1:3)], collapse = " ") else ""
  abb <- trimws(if (is.null(abbreviation)) "" else as.character(abbreviation))
  subfld <- if (is.null(subfolder)) "" else as.character(subfolder)

  # ---- test input -----------------------------------------------------------
  if (sub_cmd != "new") {
    stop("You have not used a valid subcommand. You entered \"", sub_cmd,
         "\". The only subcommand is \"new\".", call. = FALSE)
  }
  if (!type %in% c("project", "round", "unitofobs", "subfolder")) {
    stop("You have not used a valid item type. You entered \"", type,
         "\". Use \"project\", \"round\", \"unitofobs\" or \"subfolder\".", call. = FALSE)
  } else if (type == "project" && nzchar(name)) {
    stop("You may not specify a name [", name, "] when creating a new project.",
         call. = FALSE)
  } else if (type != "project" && !nzchar(name)) {
    stop("You must specify a name of the ", type, ".", call. = FALSE)
  } else if (nzchar(abb) && !type %in% c("round", "unitofobs")) {
    stop("You may not use the argument `abbreviation` together with item type ",
         type, ".", call. = FALSE)
  }
  if (nzchar(rest) || grepl(" ", trimws(name), fixed = TRUE)) {
    stop("You have specified too many words in [", trimws(paste(sub_cmd, type, name, rest)),
         "] or used a space in the item name. Spaces are not allowed in the item ",
         "name. Use under_scores or camelCase.", call. = FALSE)
  }
  valid <- "^[a-zA-Z][a-zA-Z0-9_]*[a-zA-Z0-9_]$"
  if (type != "project" && !grepl(valid, name)) {
    stop("Invalid item name. The item name [", name, "] can only include letters, ",
         "numbers, or underscores, and the first character must be a letter.",
         call. = FALSE)
  }
  if (nzchar(abb) && !grepl(valid, abb)) {
    stop("Invalid name in the argument `abbreviation`. The name [", abb, "] can only ",
         "include letters, numbers, or underscores, and the first character must ",
         "be a letter.", call. = FALSE)
  }
  if (nzchar(subfld) && type != "round") {
    stop("The argument `subfolder` can only be used together with item type ",
         "\"round\" as only \"round\" folders can be organized in subfolders.",
         call. = FALSE)
  }
  if (nzchar(subfld) && grepl(" ", trimws(subfld), fixed = TRUE)) {
    stop("You have specified too many words in `subfolder` [", subfld, "]. Spaces ",
         "are not allowed, use under_scores or camelCase instead.", call. = FALSE)
  }

  # ---- language ---------------------------------------------------------------
  datawork <- file.path(projectfolder, "DataWork")
  if (!lang_given && type != "project") {
    has_r <- file.exists(file.path(datawork, ief_langs$r$master))
    has_s <- file.exists(file.path(datawork, ief_langs$stata$master))
    language <- if (has_s && !has_r) "stata" else "r"
  } else {
    language <- match.arg(language)
  }

  ctx <- ief_context(projectfolder, language)
  if (!nzchar(abb)) abb <- name

  if (type == "project") {
    ief_new_project(ctx)
    message("Command ran successfully, a new DataWork folder was created at:\n",
            "  1) [", ctx$datawork, "]")
  } else if (type == "round") {
    ief_new_item(ctx, "round", name, abb, subfld)
    rnd <- ief_path(ctx$datawork, subfld, name)
    message("Command ran successfully, for the round [", name, "] the following ",
            "folders and master ", ctx$L$what, " were created:\n",
            "  1) [", rnd, "]\n",
            "  2) [", ief_path(ctx$encrypt, if (nzchar(subfld)) paste0("Subfolder ", subfld, " Encrypted") else "",
                               paste0("Round ", name, " Encrypted")), "]\n",
            "  3) [", file.path(rnd, ctx$L$round_master(name)), "]")
  } else if (type == "unitofobs") {
    ief_new_item(ctx, "untObs", name, abb, "")
    message("Command ran successfully, for the unit of observation [", name,
            "] the following folders were created:\n",
            "  1) [", file.path(ctx$datawork, "MasterData", name), "]\n",
            "  2) [", file.path(ctx$encrypt, paste0("Master ", name, " Encrypted")), "]")
  } else {
    ief_new_item(ctx, "subFld", name, abb, "")
    message("Command ran successfully, for the subfolder [", name,
            "] the following folders were created:\n",
            "  1) [", file.path(ctx$datawork, name), "]\n",
            "  2) [", file.path(ctx$encrypt, paste0("Subfolder ", name, " Encrypted")), "]")
  }
  invisible(list(folders = ctx$created$folders, files = ctx$created$files))
}

# ---- language settings --------------------------------------------------------

ief_langs <- list(
  stata = list(
    sep = "*", master = "Project_MasterDofile.do", setup = "global_setup.do",
    round_master = function(name) paste0(name, "_MasterDofile.do"),
    task_master = function(rnd, task) paste0(rnd, "_", task, "_MasterDofile.do"),
    what = "do-file"
  ),
  r = list(
    sep = "#", master = "main.R", setup = "global_setup.R",
    round_master = function(name) paste0(name, "_main.R"),
    task_master = function(rnd, task) paste0(rnd, "_", task, "_main.R"),
    what = "script"
  )
)

ief_context <- function(projectfolder, language) {
  ctx <- new.env(parent = emptyenv())
  ctx$lang <- language
  ctx$L <- ief_langs[[language]]
  ctx$sep <- ctx$L$sep
  ctx$projectfolder <- projectfolder
  ctx$datawork <- file.path(projectfolder, "DataWork")
  ctx$encrypt <- file.path(ctx$datawork, "EncryptedData")
  ctx$mastdata <- file.path(ctx$datawork, "MasterData")
  ctx$date <- ief_date()
  ctx$created <- new.env(parent = emptyenv())
  ctx$created$folders <- character()
  ctx$created$files <- character()
  ctx
}

# Stata's c(current_date), e.g. "28 Dec 2026", in English whatever the locale
ief_date <- function(d = Sys.Date()) {
  sprintf("%2d %s %s", as.integer(format(d, "%d")),
          month.abb[as.integer(format(d, "%m"))], format(d, "%Y"))
}

# ---- text writer emulating Stata's file write -----------------------------------
# put() takes strings (written as is) and numbers (Stata's _col(#): pad with
# spaces up to column #, nothing if the line is already longer).

ief_writer <- function() {
  w <- new.env(parent = emptyenv())
  w$parts <- character()
  w$col <- 0L
  w$put <- function(...) {
    for (x in list(...)) {
      if (is.numeric(x)) {
        pad <- as.integer(x) - 1L - w$col
        if (pad > 0L) {
          w$parts[length(w$parts) + 1L] <- strrep(" ", pad)
          w$col <- w$col + pad
        }
      } else {
        x <- paste0(x, collapse = "")
        w$parts[length(w$parts) + 1L] <- x
        nl <- regexpr("\n[^\n]*$", x)
        w$col <- if (nl > 0L) nchar(x) - nl else w$col + nchar(x)
      }
    }
    invisible(w)
  }
  w$text <- function() paste0(w$parts, collapse = "")
  w
}

ief_write_file <- function(ctx, path, text) {
  con <- file(path, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(enc2utf8(text)), con)
  ctx$created$files <- c(ctx$created$files, path)
  invisible(path)
}

# file.path() that drops empty components
ief_path <- function(...) {
  parts <- c(...)
  do.call(file.path, as.list(parts[nzchar(parts)]))
}

# Stata's mkdir: the parent must exist and the folder must not
ief_mkdir <- function(ctx, path) {
  if (dir.exists(path)) {
    stop("The folder \"", path, "\" already exists.", call. = FALSE)
  }
  if (!dir.create(path, showWarnings = FALSE)) {
    stop("Could not create the folder \"", path, "\".", call. = FALSE)
  }
  ctx$created$folders <- c(ctx$created$folders, path)
  invisible(path)
}

# Stata: checkFolderExists
ief_check_folder <- function(folder, type) {
  exists <- dir.exists(folder)
  if (!exists && type == "parent") {
    stop("A new folder cannot be created in \"", folder, "\" as that folder does ",
         "not exist. iefolder will not work properly if the names of the folders ",
         "it depends on are changed.", call. = FALSE)
  }
  if (exists && type == "new") {
    stop("The new folder cannot be created since the folder \"", folder,
         "\" already exists. You may not use a name twice for the same type of ",
         "folder.", call. = FALSE)
  }
  invisible(TRUE)
}

# ---- shared building blocks -----------------------------------------------------

# Stata: writeDivisor
ief_divisor <- function(ctx, w, part_num, part_name, section = "", item = "", item_abb = "") {
  s <- ctx$sep
  d <- paste0(s, "iefolder", s, part_num, s, part_name, s, section, s, item, s, item_abb, s)
  if (nchar(d) < 80) d <- paste0(d, strrep(s, 80 - nchar(d)))
  w$put("\n", d, "\n", s, "iefolder will not work properly if the line above is edited",
        "\n", "\n")
}

# Stata: writeNameLine. type "new" writes the three empty name lines.
ief_name_line <- function(ctx, w, type, name = "", line = "") {
  s <- ctx$sep
  if (type == "new") {
    w$put("", "\n")
    for (t in c("round", "untObs", "subFld")) ief_name_line(ctx, w, t)
    return(invisible())
  }
  line <- sub(paste0("[", s, "]+$"), "", line)
  if (!nzchar(name)) line <- paste0(s, type) else line <- paste0(line, s, name)
  if (nchar(line) < 80) line <- paste0(line, strrep(s, 80 - nchar(line)))
  w$put(line, "\n")
  if (type == "subFld" && !nzchar(name)) {
    w$put(s, "iefolder will not work properly if the lines above are edited", "\n")
  }
}

# Stata: writeGlobal (a path to a folder in the master script)
ief_global <- function(ctx, w, folder, parent, global, subfolder = "") {
  if (ctx$lang == "stata") {
    w$put(4, paste0("global ", global), 34, "\"", "$", parent, "/", subfolder, folder, "\" ", "\n")
  } else {
    parts <- c(strsplit(subfolder, "/", fixed = TRUE)[[1]], folder)
    parts <- parts[nzchar(parts)]
    w$put(4, global, 34, "<- file.path(", parent, ", ",
          paste0("\"", parts, "\"", collapse = ", "), ")", "\n")
  }
}

# Split a line the way Stata's tokenize with parse("*") does: on spaces,
# with each separator character as its own token and quoted strings kept
# together.
ief_tokens <- function(line, sep) {
  ch <- strsplit(line, "", fixed = TRUE)[[1]]
  toks <- character()
  cur <- character()
  flush <- function() {
    if (length(cur)) toks <<- c(toks, paste0(cur, collapse = ""))
    cur <<- character()
  }
  i <- 1L
  n <- length(ch)
  while (i <= n) {
    c1 <- ch[i]
    if (c1 %in% c(" ", "\t")) {
      flush()
    } else if (c1 == sep) {
      flush()
      toks <- c(toks, sep)
    } else if (c1 == "\"" && !length(cur)) {
      j <- i + 1L
      while (j <= n && ch[j] != "\"") j <- j + 1L
      toks <- c(toks, paste0(ch[seq_len(j - i - 1L) + i], collapse = ""))
      i <- j
    } else {
      cur <- c(cur, c1)
    }
    i <- i + 1L
  }
  flush()
  toks
}

# Stata: parseReadLine
ief_parse_line <- function(line, sep) {
  t <- ief_tokens(line, sep)
  tk <- function(i) if (length(t) >= i) t[i] else ""
  if (tk(1) == sep && tk(2) %in% c("round", "untObs", "subFld")) {
    return(list(ief = TRUE, name_line = TRUE, type = tk(2), part = "", section = ""))
  }
  if (paste0(tk(1), tk(2)) != paste0(sep, "iefolder")) {
    return(list(ief = FALSE, name_line = FALSE, type = "", part = "", section = ""))
  }
  part <- tk(6)
  section <- if (startsWith(part, "End_")) "" else tk(8)
  list(ief = TRUE, name_line = FALSE, type = "", part = part, section = section)
}

# Stata: testNameAvailible. With `subfolder`, checks that the subfolder name
# is listed instead.
ief_test_name <- function(line, sep, name, abb, subfolder = "") {
  if (name == abb) abb <- ""
  t <- ief_tokens(line, sep)
  tk <- function(i) if (length(t) >= i) t[i] else ""
  tests <- c(name, if (nzchar(abb)) abb)
  found <- FALSE
  i <- 1L
  item <- tk(1)
  while (nzchar(item)) {
    if (item %in% tests) {
      if (!nzchar(subfolder)) {
        stop("The name ", item, " has already been used as a folder name or ",
             "abbreviation. No new folders are created and the master scripts ",
             "have not been changed.", call. = FALSE)
      }
      found <- TRUE
    }
    i <- i + 1L
    item <- if (item == sep && tk(i) == sep) "" else tk(i)
  }
  if (nzchar(subfolder) && !found) {
    stop("The subfolder ", name, " has not been created by iefolder. Please only ",
         "create subfolders with iefolder, and do not change the names once they ",
         "are created. No new folders are created and the master scripts have not ",
         "been changed.", call. = FALSE)
  }
  invisible(TRUE)
}

# ---- new project ----------------------------------------------------------------

ief_new_project <- function(ctx) {
  ief_check_folder(ctx$projectfolder, "parent")
  ief_check_folder(ctx$datawork, "new")
  ief_mkdir(ctx, ctx$datawork)

  w <- ief_writer()
  tpl <- ief_templates[[ctx$lang]]
  tpl$p0(ctx, w, "project")
  tpl$p1(ctx, w)
  tpl$p2(ctx, w)
  tpl$p3(ctx, w, "project")

  s <- ief_writer()
  tpl$setup(ctx, s)
  ief_write_file(ctx, file.path(ctx$datawork, ctx$L$setup), s$text())
  ief_write_file(ctx, file.path(ctx$datawork, ctx$L$master), w$text())
}

# ---- new round, unit of observation or subfolder ----------------------------------

ief_new_item <- function(ctx, type, name, abb, subfolder) {
  dw <- ctx$datawork
  enc <- ctx$encrypt
  chk <- function(main, main_name, enc_name) {
    ief_check_folder(main, "parent")
    ief_check_folder(file.path(main, main_name), "new")
    ief_check_folder(enc, "parent")
    ief_check_folder(file.path(enc, enc_name), "new")
  }
  if (type == "round")  chk(dw, name, paste0("Round ", name, " Encrypted"))
  if (type == "untObs") chk(ctx$mastdata, name, paste0("Master ", name, " Encrypted"))
  if (type == "subFld") chk(dw, name, paste0("Subfolder ", name, " Encrypted"))

  master <- file.path(dw, ctx$L$master)
  if (!file.exists(master)) {
    other <- setdiff(names(ief_langs), ctx$lang)
    hint <- if (file.exists(file.path(dw, ief_langs[[other]]$master))) {
      paste0(" The project was created with language = \"", other, "\".")
    } else ""
    stop("The project master file \"", master, "\" was not found. Items can only ",
         "be added to a DataWork folder created by iefolder.", hint, call. = FALSE)
  }
  lines <- readLines(master, warn = FALSE)

  sep <- ctx$sep
  tpl <- ief_templates[[ctx$lang]]
  w <- ief_writer()
  actions <- list()
  inserted <- FALSE

  for (line in lines) {
    p <- ief_parse_line(line, sep)
    if (!p$ief) {
      w$put(line, "\n")
    } else if (p$name_line) {
      ief_test_name(line, sep, name, abb)
      if (p$type == type) {
        entry <- if (name == abb) name else paste0(name, sep, abb)
        ief_name_line(ctx, w, type, entry, line)
      } else {
        w$put(line, "\n")
      }
      if (p$type == "subFld" && nzchar(subfolder)) {
        ief_test_name(line, sep, subfolder, subfolder, subfolder)
      }
    } else if (type == "round") {
      if (p$section == "endRounds") {
        ief_divisor(ctx, w, 1, "RoundGlobals", "rounds", name, abb)
        tpl$round_globals(ctx, w, name, abb, subfolder)
        actions[[length(actions) + 1L]] <- function() ief_create_round(ctx, name, abb, subfolder)
        w$put("", "\n", line, "\n")
        inserted <- TRUE
      } else if (p$part == "End_RunDofiles") {
        ief_divisor(ctx, w, 3, "RunDofiles", name, abb)
        tpl$round_run(ctx, w, name, abb)
        w$put("", "\n", line, "\n")
      } else {
        w$put(line, "\n")
      }
    } else if (p$section == "encrypted" && type == "untObs") {
      tpl$unit_globals(ctx, w, name, abb)
      actions[[length(actions) + 1L]] <- function() {
        u <- file.path(ctx$mastdata, name)
        ief_mkdir(ctx, u)
        ief_mkdir(ctx, file.path(u, "DataSet"))
        ief_mkdir(ctx, file.path(u, "Dofiles"))
        e <- file.path(ctx$encrypt, paste0("Master ", name, " Encrypted"))
        ief_mkdir(ctx, e)
        for (f in c("DataSet", "Sampling", "Treatment Assignment")) ief_mkdir(ctx, file.path(e, f))
      }
      w$put(line, "\n")
      inserted <- TRUE
    } else if (p$section == "master" && type == "subFld") {
      tpl$subfolder_globals(ctx, w, name, abb)
      actions[[length(actions) + 1L]] <- function() {
        ief_mkdir(ctx, file.path(ctx$datawork, name))
        ief_mkdir(ctx, file.path(ctx$encrypt, paste0("Subfolder ", name, " Encrypted")))
      }
      w$put(line, "\n")
      inserted <- TRUE
    } else {
      w$put(line, "\n")
    }
  }

  if (!inserted) {
    warning("No section for the new item was found in \"", master, "\". The ",
            "lines that iefolder uses to find its sections may have been edited.",
            call. = FALSE)
  }
  for (a in actions) a()
  ief_write_file(ctx, master, w$text())
}

# Stata: newRndFolderAndGlobals (folders) and createRoundMasterDofile
ief_create_round <- function(ctx, name, rnd, subfolder) {
  tpl <- ief_templates[[ctx$lang]]
  rdir <- ief_path(ctx$datawork, subfolder, name)
  ief_mkdir(ctx, rdir)
  ief_mkdir(ctx, file.path(rdir, "Documentation"))
  ief_mkdir(ctx, file.path(rdir, "Questionnaire"))

  enc <- ief_path(ctx$encrypt, if (nzchar(subfolder)) paste0("Subfolder ", subfolder, " Encrypted") else "",
                  paste0("Round ", name, " Encrypted"))
  dirs <- c(enc,
            file.path(enc, c("Raw Identified Data", "Dofiles Import", "High Frequency Checks")),
            file.path(rdir, "DataSets"),
            file.path(rdir, "DataSets", c("Deidentified", "Intermediate", "Final")),
            file.path(rdir, "Dofiles"),
            file.path(rdir, "Dofiles", c("Cleaning", "Construct", "Analysis")),
            file.path(rdir, "Output"),
            file.path(rdir, "Output", c("Raw", "Final")),
            file.path(rdir, "Questionnaire", c("Questionnaire Develop", "Questionnaire Final",
                                               "PreloadData", "Questionnaire Documentation")))
  for (d in dirs) ief_mkdir(ctx, d)

  w <- ief_writer()
  tpl$round_master(ctx, w, name, rnd, subfolder)
  ief_write_file(ctx, file.path(rdir, ctx$L$round_master(name)), w$text())

  for (task in c("import", "cleaning", "construct", "analysis")) {
    tw <- ief_writer()
    tpl$task_master(ctx, tw, name, rnd, task)
    dest <- if (task == "import") file.path(enc, "Dofiles Import") else file.path(rdir, "Dofiles")
    ief_write_file(ctx, file.path(dest, ctx$L$task_master(rnd, task)), tw$text())
  }
}

ief_task_suffix <- c(import = "_doImp", cleaning = "_doCln", construct = "_doCon",
                     analysis = "_doAnl")

# ---- Stata templates (transcribed from iefolder.ado, ietoolkit 7.5) -----------------

ief_stata <- local({
  N <- "\n"
  B <- paste0("* ", strrep("*", 68), " *")
  B53 <- paste0("* ", strrep("*", 53), " *")
  IDS <- "list_ID_var_here         "

  p0 <- function(ctx, w, item_type) {
    w$put(4, B, N, 4, B, N,
          4, "*", 75, "*", N,
          4, "*", 20, paste0("your_", item_type, "_name"), 75, "*", N,
          4, "*", 20, "MASTER DO_FILE", 75, "*", N,
          4, "*", 75, "*", N,
          4, B, N, 4, B, N,
          N, 8, "/*", N)
    if (item_type == "project") {
      w$put(8, "** PURPOSE:", 25, "Write intro to project here", N,
            N,
            8, "** OUTLINE:", 25, "PART 0: Standardize settings and install packages", N,
            25, "PART 1: Set globals for dynamic file paths", N,
            25, "PART 2: Set globals for constants and varlist", N,
            32, "used across the project. Install all user-contributed", N,
            32, "commands needed.", N,
            25, "PART 3: Call the task-specific master do-files ", N,
            32, "that call all dofiles needed for that ", N,
            32, "task. Do not include Part 0-2 in a task-", N,
            32, "specific master do-file", N,
            N, N)
    } else {
      w$put(8, "** PURPOSE:", 25, "Write intro to survey round here", N,
            N,
            8, "** OUTLINE:", 25, "PART 0: Standardize settings and install packages", N,
            25, "PART 1: Prepare folder path globals", N,
            25, "PART 2: Run the master dofiles for each high-level task", N, N)
    }
    w$put(8, "** IDS VAR:", 25, IDS, "//Uniquely identifies households (update for your project)", N,
          N,
          8, "** NOTES:", N,
          N,
          8, "** WRITTEN BY:", 25, "names_of_contributors", N,
          N,
          8, paste0("** Last date modified: ", ctx$date), N,
          8, "*/", N)
    ief_divisor(ctx, w, 0, "StandardSettings")
    w$put(4, B, N,
          4, "*", N,
          4, "*", 12, "PART 0:  INSTALL PACKAGES AND STANDARDIZE SETTINGS", N,
          4, "*", N,
          4, "*", 16, "- Install packages needed to run all dofiles called", N,
          4, "*", 17, "by this master dofile.", N,
          4, "*", 16, "- Use ieboilstart to harmonize settings across users", N,
          4, "*", N,
          4, B, N)
    ief_divisor(ctx, w, 0, "End_StandardSettings")
    w$put(4, "*Install all packages that this project requires:", N,
          4, "*(Note that this never updates outdated versions of already installed commands, to update commands use adoupdate)", N,
          4, "local user_commands ietoolkit iefieldkit", 40, "//Fill this list will all user-written commands this project requires", N,
          4, "foreach command of local user_commands {", N,
          8, "cap which `command'", N,
          8, "if _rc == 111 {", N,
          12, "ssc install `command'", N,
          8, "}", N,
          4, "}", N,
          N,
          4, "*Standardize settings accross users", N,
          4, "ieboilstart, version(12.1)", 40, "//Set the version number to the oldest version used by anyone in the project team", N,
          4, "`r(version)'", 40, "//This line is needed to actually set the version from the command above", N)
  }

  p1 <- function(ctx, w, rnd_name = "", rnd = "") {
    ief_divisor(ctx, w, 1, "FolderGlobals")
    w$put(4, B, N,
          4, "*", N,
          4, "*", 12, "PART 1:  PREPARING FOLDER PATH GLOBALS", N,
          4, "*", N,
          4, "*", 16, "- Set the global box to point to the project folder", N,
          4, "*", 17, "on each collaborator's computer.", N,
          4, "*", 16, "- Set other locals that point to other folders of interest.", N,
          4, "*", N,
          4, B, N)
    w$put(N,
          4, "* Users", N,
          4, "* -----------", N,
          N,
          4, "*User Number:", N,
          4, "* You", 30, "1", 35, "// Replace \"You\" with your name", N,
          4, "* Next User", 30, "2", 35, "// Assign a user number to each additional collaborator of this code", N,
          N,
          4, "*Set this value to the user currently using this file", N,
          4, "global user  1", N,
          N,
          4, "* Root folder globals", N,
          4, "* ---------------------", N,
          N,
          4, "if $user == 1 {", N,
          8, paste0("global projectfolder \"", ctx$projectfolder, "\""), N,
          4, "}", N,
          N,
          4, "if $user == 2 {", N,
          8, "global projectfolder \"\"  // Enter the file path to the project folder for the next user here", N,
          4, "}", N, N,
          "* These lines are used to test that the name is not already used (do not edit manually)")
    if (!nzchar(rnd_name)) ief_name_line(ctx, w, "new")
    w$put(N, N,
          4, "* Project folder globals", N,
          4, "* ---------------------", N, N,
          4, "global dataWorkFolder ", 34, "\"", "$", "projectfolder/DataWork\"", N)
    if (!nzchar(rnd_name)) ief_divisor(ctx, w, 1, "FolderGlobals", "subfolder")
    ief_divisor(ctx, w, 1, "FolderGlobals", "master")
    ief_global(ctx, w, "MasterData", "dataWorkFolder", "mastData")
    if (!nzchar(rnd_name)) ief_mkdir(ctx, ctx$mastdata)
    ief_divisor(ctx, w, 1, "FolderGlobals", "encrypted")
    ief_global(ctx, w, "EncryptedData", "dataWorkFolder", "encryptFolder")
    if (!nzchar(rnd_name)) {
      ief_mkdir(ctx, ctx$encrypt)
      ief_divisor(ctx, w, 1, "FolderGlobals", "endRounds")
      ief_divisor(ctx, w, 1, "End_FolderGlobals")
    } else {
      ief_divisor(ctx, w, 1, "FolderGlobals", rnd_name)
    }
  }

  p2 <- function(ctx, w) {
    ief_divisor(ctx, w, 2, "StandardGlobals")
    w$put(4, "* Set all non-folder path globals that are constant accross", N,
          4, "* the project. Examples are conversion rates used in unit", N,
          4, "* standardization, different sets of control variables,", N,
          4, "* adofile paths etc.", N, N,
          4, "do \"", "$", "dataWorkFolder/global_setup.do\" ", N, N)
    ief_divisor(ctx, w, 2, "End_StandardGlobals")
  }

  p3 <- function(ctx, w, item_type, rnd_name = "", rnd = "") {
    ief_divisor(ctx, w, 3, "RunDofiles")
    w$put(4, B, N,
          4, "*", N,
          4, "*", 12, "PART 3: - RUN DOFILES CALLED BY THIS MASTER DOFILE", N,
          4, "*", N)
    if (item_type == "project") {
      w$put(4, "*", 16, "- When survey rounds are added, this section will", N,
            4, "*", 17, "link to the master dofile for that round.", N,
            4, "*", 16, "- The default is that these dofiles are set to not", N,
            4, "*", 17, "run. It is rare that all round-specfic master dofiles", N,
            4, "*", 17, "are called at the same time; the round specific master", N,
            4, "*", 17, "dofiles are almost always called individually. The", N,
            4, "*", 17, "exception is when reviewing or replicating a full project.", N)
    } else {
      w$put(4, "*", 16, "- A task master dofile has been created for each high-", N,
            4, "*", 17, "level task (cleaning, construct, analysis). By ", N,
            4, "*", 17, "running all of them all data work associated with the ", N,
            4, "*", 17, paste0(rnd_name, " should be replicated, including output of "), N,
            4, "*", 17, "tables, graphs, etc.", N,
            4, "*", 16, "- Feel free to add to this list if you have other high-", N,
            4, "*", 17, "level tasks relevant to your project.", N)
    }
    w$put(4, "*", N, 4, B, N)
    if (item_type == "round") {
      w$put(N,
            4, "**Set the locals corresponding to the tasks you want", N,
            4, "* run to 1. To not run a task, set the local to 0.", N,
            4, "local importDo", 25, "0", N,
            4, "local cleaningDo", 25, "0", N,
            4, "local constructDo", 25, "0", N,
            4, "local analysisDo", 25, "0", N)
      for (task in c("import", "cleaning", "construct", "analysis")) {
        fldr <- if (task == "import") paste0(rnd, "_doImp") else paste0(rnd, "_do")
        w$put(N,
              4, paste0("if (`", task, "Do' == 1) { // Change the local above to run or not to run this file"), N,
              8, paste0("do \"$", fldr, "/", rnd, "_", task, "_MasterDofile.do\" "), N,
              4, "}", N)
      }
    }
    ief_divisor(ctx, w, 3, "End_RunDofiles")
  }

  round_master <- function(ctx, w, name, rnd, subfolder) {
    sub <- if (nzchar(subfolder)) paste0(subfolder, "/") else ""
    sub_enc <- if (nzchar(subfolder)) paste0("Subfolder ", subfolder, " Encrypted/") else ""
    p0(ctx, w, "round")
    p1(ctx, w, name, rnd)
    g <- function(folder, parent, global, s = "") ief_global(ctx, w, folder, parent, global, s)
    w$put(N, 4, "*Encrypted round sub-folder globals", N)
    g(name, "dataWorkFolder", rnd, sub)
    w$put(N, 4, "*Encrypted round sub-folder globals", N)
    g(paste0("Round ", name, " Encrypted"), "encryptFolder", paste0(rnd, "_encrypt"), sub_enc)
    g("Raw Identified Data", paste0(rnd, "_encrypt"), paste0(rnd, "_dtRaw"))
    g("Dofiles Import", paste0(rnd, "_encrypt"), paste0(rnd, "_doImp"))
    g("High Frequency Checks", paste0(rnd, "_encrypt"), paste0(rnd, "_HFC"))
    w$put(N, 4, "*DataSets sub-folder globals", N)
    g("DataSets", rnd, paste0(rnd, "_dt"))
    g("Deidentified", paste0(rnd, "_dt"), paste0(rnd, "_dtDeID"))
    g("Intermediate", paste0(rnd, "_dt"), paste0(rnd, "_dtInt"))
    g("Final", paste0(rnd, "_dt"), paste0(rnd, "_dtFin"))
    w$put(N, 4, "*Dofile sub-folder globals", N)
    g("Dofiles", rnd, paste0(rnd, "_do"))
    g("Cleaning", paste0(rnd, "_do"), paste0(rnd, "_doCln"))
    g("Construct", paste0(rnd, "_do"), paste0(rnd, "_doCon"))
    g("Analysis", paste0(rnd, "_do"), paste0(rnd, "_doAnl"))
    w$put(N, 4, "*Output sub-folder globals", N)
    g("Output", rnd, paste0(rnd, "_out"))
    g("Raw", paste0(rnd, "_out"), paste0(rnd, "_outRaw"))
    g("Final", paste0(rnd, "_out"), paste0(rnd, "_outFin"))
    w$put(N, 4, "*Questionnaire sub-folder globals", N)
    g("PreloadData", paste0(rnd, "_quest"), paste0(rnd, "_prld"))
    g("Questionnaire Documentation", paste0(rnd, "_quest"), paste0(rnd, "_doc"))
    ief_divisor(ctx, w, 1, "End_FolderGlobals")
    p2(ctx, w)
    p3(ctx, w, "round", name, rnd)
  }

  task_master <- function(ctx, w, name, rnd, task) {
    caps <- toupper(paste(name, task))
    suffix <- ief_task_suffix[[task]]
    w$put(4, B, N, 4, B, N,
          4, "*", 75, "*", N,
          4, "*", 20, paste0(caps, " MASTER DO_FILE"), 75, "*", N,
          4, "*", 20, "This master dofile calls all dofiles related", 75, "*", N,
          4, "*", 20, paste0("to ", task, " in the ", name, " round."), 75, "*", N,
          4, "*", 75, "*", N,
          4, B, N, 4, B, N,
          N,
          4, "** IDS VAR:", 25, IDS, "// Uniquely identifies households (update for your project)", N,
          4, "** NOTES:", N,
          4, "** WRITTEN BY:", 25, "names_of_contributors", N,
          4, paste0("** Last date modified: ", ctx$date), N, N,
          N,
          4, B53, N,
          4, "*", 60, "*", N)
    for (k in 1:3) {
      w$put(4, B53, N,
            4, "*", N,
            4, "*", 8, paste0(task, " dofile ", k), N,
            4, "*", N,
            4, "*", 8, "The purpose of this dofiles is:", N,
            4, "*", 10, "(The ideas below are examples on what to include here)", N,
            4, "*", 11, "- what additional data sets does this file require", N,
            4, "*", 11, "- what variables are created", N,
            4, "*", 11, "- what corrections are made", N,
            4, "*", N,
            4, B53, N,
            N,
            8, paste0("*do \"$", rnd, suffix, "/dofile", k,
                      ".do\" //Give your dofile a more informative name, this is just a placeholder name"),
            N, N)
    }
    w$put(4, paste0("* ", strrep("*", 36)), N,
          4, "*", 8, "Keep adding sections for all additional dofiles needed", N)
  }

  round_globals <- function(ctx, w, name, rnd, subfolder) {
    sub <- if (nzchar(subfolder)) paste0(subfolder, "/") else ""
    sub_enc <- if (nzchar(subfolder)) paste0("Subfolder ", subfolder, " Encrypted/") else ""
    w$put(4, paste0("*", name, " folder globals"), N)
    ief_global(ctx, w, name, "dataWorkFolder", rnd, sub)
    ief_global(ctx, w, paste0("Round ", name, " Encrypted"), "encryptFolder", paste0(rnd, "_encrypt"), sub_enc)
    ief_global(ctx, w, "DataSets", rnd, paste0(rnd, "_dt"))
    ief_global(ctx, w, "Dofiles", rnd, paste0(rnd, "_do"))
    ief_global(ctx, w, "Output", rnd, paste0(rnd, "_out"))
  }

  round_run <- function(ctx, w, name, rnd) {
    w$put(4, paste0("if (0) { //Change the 0 to 1 to run the ", name, " master dofile"), N,
          8, paste0("do \"$", rnd, "/", name, "_MasterDofile.do\" "), N,
          4, "}", N)
  }

  unit_globals <- function(ctx, w, name, abb) {
    w$put(4, paste0("*", name, " folder globals"), N)
    ief_global(ctx, w, name, "mastData", abb)
    ief_global(ctx, w, paste0("Master ", name, " Encrypted"), "encryptFolder", paste0(abb, "_encrypt"))
    w$put(4, N)
  }

  subfolder_globals <- function(ctx, w, name, abb) {
    w$put(4, paste0("*", name, " sub-folder globals"), N)
    ief_global(ctx, w, name, "dataWorkFolder", abb)
    ief_global(ctx, w, paste0("Subfolder ", name, " Encrypted"), "encryptFolder", paste0(abb, "_encrypt"))
    w$put(4, N)
  }

  setup <- function(ctx, w) {
    w$put(4, B, N,
          4, "*", N,
          4, "*", 12, "SET UP STANDARDIZATION GLOBALS AND OTHER CONSTANTS", N,
          4, "*", N,
          4, "*", 16, "- Set globals used all across the project", N,
          4, "*", 16, "- It is bad practice to define these at multiple locations", N,
          4, "*", N,
          4, B, N)
    w$put(N,
          4, B, N,
          4, "* Set all conversion rates used in unit standardization ", N,
          4, B, N,
          N,
          4, "**Define all your conversion rates here instead of typing them each ", N,
          4, "* time you are converting amounts, for example - in unit standardization. ", N,
          4, "* We have already listed common conversion rates below, but you", N,
          4, "* might have to add rates specific to your project, or change the target ", N,
          4, "* unit if you are standardizing to other units than meters, hectares,", N,
          4, "* and kilograms.", N,
          N,
          4, "*Standardizing length to meters", N,
          8, "global foot", 24, "= 0.3048", N,
          8, "global mile", 24, "= 1609.34", N,
          8, "global km", 24, "= 1000", N,
          8, "global yard", 24, "= 0.9144", N,
          8, "global inch", 24, "= 0.0254", N,
          N,
          4, "*Standardizing area to hectares", N,
          8, "global sqfoot", 24, "= (1 / 107639)", N,
          8, "global sqmile", 24, "= (1 / 258.999)", N,
          8, "global sqmtr", 24, "= (1 / 10000)", N,
          8, "global sqkmtr", 24, "= (1 / 100)", N,
          8, "global acre", 24, "= 0.404686", N,
          N,
          4, "*Standardizing weight to kilorgrams", N,
          8, "global pound", 24, "= 0.453592", N,
          8, "global gram", 24, "= 0.001", N,
          8, "global impTon", 24, "= 1016.05", N,
          8, "global usTon", 24, "= 907.1874996", N,
          8, "global mtrTon", 24, "= 1000", N,
          N,
          4, B, N,
          4, "* Set global lists of variables", N,
          4, B, N,
          N,
          4, "**This is a good location to create lists of variables to be used at ", N,
          4, "* multiple locations across the project. Examples of such lists might ", N,
          4, "* be different list of controls to be used across multiple regressions. ", N,
          4, "* By defining these lists here, you can easliy make updates and have ", N,
          4, "* those updates being applied to all regressions without a large risk ", N,
          4, "* of copy and paste errors.", N,
          N,
          8, "*Control Variables", N,
          8, "*Example: global household_controls", 50, "income female_headed", N,
          8, "*Example: global country_controls", 50, "GDP inflation unemployment", N,
          N,
          4, B, N,
          4, "* Set custom adofile path", N,
          4, B, N,
          N,
          4, "**It is possible to control exactly which version of each command that ", N,
          4, "* is used in the project. This prevents that different versions of ", N,
          4, "* installed commands leads to different results.", N, N,
          4, "/*", N,
          8, "global ado", 24, "\"$dataWorkFolder/your_ado_folder\"", N,
          12, "adopath ++", 24, "\"$ado\" ", N,
          12, "adopath ++", 24, "\"$ado/m\" ", N,
          12, "adopath ++", 24, "\"$ado/b\" ", N,
          4, "*/", N,
          N,
          4, B, N,
          4, "* Anything else", N,
          4, B, N,
          N,
          4, "**Everything that is constant may be included here. One example of", N,
          4, "* something not constant that should be included here is exchange", N,
          4, "* rates. It is best practice to have one global with the exchange rate", N,
          4, "* here, and reference this each time a currency conversion is done. If ", N,
          4, "* the currency exchange rate needs to be updated, then it only has to", N,
          4, "* be done at one place for the whole project.", N)
  }

  list(p0 = p0, p1 = p1, p2 = p2, p3 = p3, round_master = round_master,
       task_master = task_master, round_globals = round_globals, round_run = round_run,
       unit_globals = unit_globals, subfolder_globals = subfolder_globals, setup = setup)
})

# ---- R templates (same sections and comments, R code) -----------------------------

ief_r <- local({
  N <- "\n"
  B <- paste0("# ", strrep("*", 68), " #")
  B53 <- paste0("# ", strrep("*", 53), " #")
  IDS <- "list_ID_var_here         "

  p0 <- function(ctx, w, item_type) {
    w$put(4, B, N, 4, B, N,
          4, "#", 75, "#", N,
          4, "#", 20, paste0("your_", item_type, "_name"), 75, "#", N,
          4, "#", 20, "MAIN R SCRIPT", 75, "#", N,
          4, "#", 75, "#", N,
          4, B, N, 4, B, N,
          N)
    if (item_type == "project") {
      w$put(8, "# PURPOSE:", 25, "Write intro to project here", N,
            8, "#", N,
            8, "# OUTLINE:", 25, "PART 0: Standardize settings and install packages", N,
            8, "#", 25, "PART 1: Set paths to the project folders", N,
            8, "#", 25, "PART 2: Set constants and variable lists", N,
            8, "#", 32, "used across the project.", N,
            8, "#", 25, "PART 3: Call the task-specific main scripts ", N,
            8, "#", 32, "that call all scripts needed for that ", N,
            8, "#", 32, "task. Do not include Part 0-2 in a task-", N,
            8, "#", 32, "specific main script", N,
            8, "#", N)
    } else {
      w$put(8, "# PURPOSE:", 25, "Write intro to survey round here", N,
            8, "#", N,
            8, "# OUTLINE:", 25, "PART 0: Standardize settings and install packages", N,
            8, "#", 25, "PART 1: Prepare folder paths", N,
            8, "#", 25, "PART 2: Run the main scripts for each high-level task", N,
            8, "#", N)
    }
    w$put(8, "# IDS VAR:", 25, IDS, "# Uniquely identifies households (update for your project)", N,
          8, "#", N,
          8, "# NOTES:", N,
          8, "#", N,
          8, "# WRITTEN BY:", 25, "names_of_contributors", N,
          8, "#", N,
          8, paste0("# Last date modified: ", ctx$date), N)
    ief_divisor(ctx, w, 0, "StandardSettings")
    w$put(4, B, N,
          4, "#", N,
          4, "#", 12, "PART 0:  INSTALL PACKAGES AND STANDARDIZE SETTINGS", N,
          4, "#", N,
          4, "#", 16, "- Install packages needed to run all scripts called", N,
          4, "#", 17, "by this main script.", N,
          4, "#", 16, "- Check that all users run a recent enough version of R", N,
          4, "#", N,
          4, B, N)
    ief_divisor(ctx, w, 0, "End_StandardSettings")
    w$put(4, "# Install all packages that this project requires:", N,
          4, "# (Note that this never updates outdated versions of already installed packages, to update packages use update.packages())", N,
          4, "packages <- c(\"ietoolkit\")", 40, "# Fill this list with all packages this project requires", N,
          4, "for (pkg in packages) {", N,
          8, "if (!requireNamespace(pkg, quietly = TRUE)) {", N,
          12, "install.packages(pkg)", N,
          8, "}", N,
          4, "}", N,
          N,
          4, "# Standardize settings across users", N,
          4, "stopifnot(getRversion() >= \"4.1.0\")", 40, "# Set this to the oldest R version used by anyone in the project team", N)
  }

  p1 <- function(ctx, w, rnd_name = "", rnd = "") {
    ief_divisor(ctx, w, 1, "FolderGlobals")
    w$put(4, B, N,
          4, "#", N,
          4, "#", 12, "PART 1:  PREPARING FOLDER PATHS", N,
          4, "#", N,
          4, "#", 16, "- Set the variable projectfolder to point to the project", N,
          4, "#", 17, "folder on each collaborator's computer.", N,
          4, "#", 16, "- Set other variables that point to other folders of interest.", N,
          4, "#", N,
          4, B, N)
    w$put(N,
          4, "# Users", N,
          4, "# -----------", N,
          N,
          4, "# User Number:", N,
          4, "# You", 30, "1", 35, "# Replace \"You\" with your name", N,
          4, "# Next User", 30, "2", 35, "# Assign a user number to each additional collaborator of this code", N,
          N,
          4, "# Set this value to the user currently using this file", N,
          4, "user <- 1", N,
          N,
          4, "# Root folder paths", N,
          4, "# ---------------------", N,
          N,
          4, "if (user == 1) {", N,
          8, paste0("projectfolder <- ", encodeString(ctx$projectfolder, quote = "\"")), N,
          4, "}", N,
          N,
          4, "if (user == 2) {", N,
          8, "projectfolder <- \"\"  # Enter the file path to the project folder for the next user here", N,
          4, "}", N, N,
          "# These lines are used to test that the name is not already used (do not edit manually)")
    if (!nzchar(rnd_name)) ief_name_line(ctx, w, "new")
    w$put(N, N,
          4, "# Project folder paths", N,
          4, "# ---------------------", N, N,
          4, "dataWorkFolder", 34, "<- file.path(projectfolder, \"DataWork\")", N)
    # Unlike the Stata master, MasterData and EncryptedData are defined
    # before the sections that use them
    ief_global(ctx, w, "MasterData", "dataWorkFolder", "mastData")
    ief_global(ctx, w, "EncryptedData", "dataWorkFolder", "encryptFolder")
    if (!nzchar(rnd_name)) {
      ief_mkdir(ctx, ctx$mastdata)
      ief_mkdir(ctx, ctx$encrypt)
      ief_divisor(ctx, w, 1, "FolderGlobals", "subfolder")
      ief_divisor(ctx, w, 1, "FolderGlobals", "master")
      ief_divisor(ctx, w, 1, "FolderGlobals", "encrypted")
      ief_divisor(ctx, w, 1, "FolderGlobals", "endRounds")
      ief_divisor(ctx, w, 1, "End_FolderGlobals")
    } else {
      ief_divisor(ctx, w, 1, "FolderGlobals", rnd_name)
    }
  }

  p2 <- function(ctx, w) {
    ief_divisor(ctx, w, 2, "StandardGlobals")
    w$put(4, "# Set all constants that are used across the project and", N,
          4, "# are not folder paths. Examples are conversion rates used", N,
          4, "# in unit standardization, different sets of control", N,
          4, "# variables, library paths etc.", N, N,
          4, "source(file.path(dataWorkFolder, \"global_setup.R\"))", N, N)
    ief_divisor(ctx, w, 2, "End_StandardGlobals")
  }

  p3 <- function(ctx, w, item_type, rnd_name = "", rnd = "") {
    ief_divisor(ctx, w, 3, "RunDofiles")
    w$put(4, B, N,
          4, "#", N,
          4, "#", 12, "PART 3: - RUN SCRIPTS CALLED BY THIS MAIN SCRIPT", N,
          4, "#", N)
    if (item_type == "project") {
      w$put(4, "#", 16, "- When survey rounds are added, this section will", N,
            4, "#", 17, "link to the main script for that round.", N,
            4, "#", 16, "- The default is that these scripts are set to not", N,
            4, "#", 17, "run. It is rare that all round-specific main scripts", N,
            4, "#", 17, "are called at the same time; the round-specific main", N,
            4, "#", 17, "scripts are almost always called individually. The", N,
            4, "#", 17, "exception is when reviewing or replicating a full project.", N)
    } else {
      w$put(4, "#", 16, "- A task main script has been created for each high-", N,
            4, "#", 17, "level task (cleaning, construct, analysis). By ", N,
            4, "#", 17, "running all of them all data work associated with the ", N,
            4, "#", 17, paste0(rnd_name, " should be replicated, including output of "), N,
            4, "#", 17, "tables, graphs, etc.", N,
            4, "#", 16, "- Feel free to add to this list if you have other high-", N,
            4, "#", 17, "level tasks relevant to your project.", N)
    }
    w$put(4, "#", N, 4, B, N)
    if (item_type == "round") {
      w$put(N,
            4, "# Set the variables corresponding to the tasks you want", N,
            4, "# to run to TRUE. To not run a task, set the variable to FALSE.", N,
            4, "run_import", 25, "<- FALSE", N,
            4, "run_cleaning", 25, "<- FALSE", N,
            4, "run_construct", 25, "<- FALSE", N,
            4, "run_analysis", 25, "<- FALSE", N)
      for (task in c("import", "cleaning", "construct", "analysis")) {
        fldr <- if (task == "import") paste0(rnd, "_doImp") else paste0(rnd, "_do")
        w$put(N,
              4, paste0("if (run_", task, ") { # Change the variable above to run or not to run this file"), N,
              8, paste0("source(file.path(", fldr, ", \"", rnd, "_", task, "_main.R\"))"), N,
              4, "}", N)
      }
    }
    ief_divisor(ctx, w, 3, "End_RunDofiles")
  }

  round_master <- function(ctx, w, name, rnd, subfolder) {
    sub <- if (nzchar(subfolder)) paste0(subfolder, "/") else ""
    sub_enc <- if (nzchar(subfolder)) paste0("Subfolder ", subfolder, " Encrypted/") else ""
    p0(ctx, w, "round")
    p1(ctx, w, name, rnd)
    g <- function(folder, parent, global, s = "") ief_global(ctx, w, folder, parent, global, s)
    w$put(N, 4, "# Round folder path", N)
    g(name, "dataWorkFolder", rnd, sub)
    w$put(N, 4, "# Encrypted round sub-folder paths", N)
    g(paste0("Round ", name, " Encrypted"), "encryptFolder", paste0(rnd, "_encrypt"), sub_enc)
    g("Raw Identified Data", paste0(rnd, "_encrypt"), paste0(rnd, "_dtRaw"))
    g("Dofiles Import", paste0(rnd, "_encrypt"), paste0(rnd, "_doImp"))
    g("High Frequency Checks", paste0(rnd, "_encrypt"), paste0(rnd, "_HFC"))
    w$put(N, 4, "# DataSets sub-folder paths", N)
    g("DataSets", rnd, paste0(rnd, "_dt"))
    g("Deidentified", paste0(rnd, "_dt"), paste0(rnd, "_dtDeID"))
    g("Intermediate", paste0(rnd, "_dt"), paste0(rnd, "_dtInt"))
    g("Final", paste0(rnd, "_dt"), paste0(rnd, "_dtFin"))
    w$put(N, 4, "# Script sub-folder paths", N)
    g("Dofiles", rnd, paste0(rnd, "_do"))
    g("Cleaning", paste0(rnd, "_do"), paste0(rnd, "_doCln"))
    g("Construct", paste0(rnd, "_do"), paste0(rnd, "_doCon"))
    g("Analysis", paste0(rnd, "_do"), paste0(rnd, "_doAnl"))
    w$put(N, 4, "# Output sub-folder paths", N)
    g("Output", rnd, paste0(rnd, "_out"))
    g("Raw", paste0(rnd, "_out"), paste0(rnd, "_outRaw"))
    g("Final", paste0(rnd, "_out"), paste0(rnd, "_outFin"))
    w$put(N, 4, "# Questionnaire sub-folder paths", N)
    g("Questionnaire", rnd, paste0(rnd, "_quest"))
    g("PreloadData", paste0(rnd, "_quest"), paste0(rnd, "_prld"))
    g("Questionnaire Documentation", paste0(rnd, "_quest"), paste0(rnd, "_doc"))
    ief_divisor(ctx, w, 1, "End_FolderGlobals")
    p2(ctx, w)
    p3(ctx, w, "round", name, rnd)
  }

  task_master <- function(ctx, w, name, rnd, task) {
    caps <- toupper(paste(name, task))
    suffix <- ief_task_suffix[[task]]
    w$put(4, B, N, 4, B, N,
          4, "#", 75, "#", N,
          4, "#", 20, paste0(caps, " MAIN R SCRIPT"), 75, "#", N,
          4, "#", 20, "This main script calls all scripts related", 75, "#", N,
          4, "#", 20, paste0("to ", task, " in the ", name, " round."), 75, "#", N,
          4, "#", 75, "#", N,
          4, B, N, 4, B, N,
          N,
          4, "# IDS VAR:", 25, IDS, "# Uniquely identifies households (update for your project)", N,
          4, "# NOTES:", N,
          4, "# WRITTEN BY:", 25, "names_of_contributors", N,
          4, paste0("# Last date modified: ", ctx$date), N, N,
          N,
          4, B53, N,
          4, "#", 60, "#", N)
    for (k in 1:3) {
      w$put(4, B53, N,
            4, "#", N,
            4, "#", 8, paste0(task, " script ", k), N,
            4, "#", N,
            4, "#", 8, "The purpose of this script is:", N,
            4, "#", 10, "(The ideas below are examples on what to include here)", N,
            4, "#", 11, "- what additional data sets does this file require", N,
            4, "#", 11, "- what variables are created", N,
            4, "#", 11, "- what corrections are made", N,
            4, "#", N,
            4, B53, N,
            N,
            8, paste0("# source(file.path(", rnd, suffix, ", \"script", k,
                      ".R\")) # Give your script a more informative name, this is just a placeholder name"),
            N, N)
    }
    w$put(4, paste0("# ", strrep("*", 36)), N,
          4, "#", 8, "Keep adding sections for all additional scripts needed", N)
  }

  round_globals <- function(ctx, w, name, rnd, subfolder) {
    sub <- if (nzchar(subfolder)) paste0(subfolder, "/") else ""
    sub_enc <- if (nzchar(subfolder)) paste0("Subfolder ", subfolder, " Encrypted/") else ""
    w$put(4, paste0("# ", name, " folder paths"), N)
    ief_global(ctx, w, name, "dataWorkFolder", rnd, sub)
    ief_global(ctx, w, paste0("Round ", name, " Encrypted"), "encryptFolder", paste0(rnd, "_encrypt"), sub_enc)
    ief_global(ctx, w, "DataSets", rnd, paste0(rnd, "_dt"))
    ief_global(ctx, w, "Dofiles", rnd, paste0(rnd, "_do"))
    ief_global(ctx, w, "Output", rnd, paste0(rnd, "_out"))
  }

  round_run <- function(ctx, w, name, rnd) {
    w$put(4, paste0("if (FALSE) { # Change FALSE to TRUE to run the ", name, " main script"), N,
          8, paste0("source(file.path(", rnd, ", \"", name, "_main.R\"))"), N,
          4, "}", N)
  }

  unit_globals <- function(ctx, w, name, abb) {
    w$put(4, paste0("# ", name, " folder paths"), N)
    ief_global(ctx, w, name, "mastData", abb)
    ief_global(ctx, w, paste0("Master ", name, " Encrypted"), "encryptFolder", paste0(abb, "_encrypt"))
    w$put(N)
  }

  subfolder_globals <- function(ctx, w, name, abb) {
    w$put(4, paste0("# ", name, " sub-folder paths"), N)
    ief_global(ctx, w, name, "dataWorkFolder", abb)
    ief_global(ctx, w, paste0("Subfolder ", name, " Encrypted"), "encryptFolder", paste0(abb, "_encrypt"))
    w$put(N)
  }

  setup <- function(ctx, w) {
    w$put(4, B, N,
          4, "#", N,
          4, "#", 12, "SET UP STANDARDIZATION CONSTANTS AND OTHER CONSTANTS", N,
          4, "#", N,
          4, "#", 16, "- Set constants used all across the project", N,
          4, "#", 16, "- It is bad practice to define these at multiple locations", N,
          4, "#", N,
          4, B, N)
    w$put(N,
          4, B, N,
          4, "# Set all conversion rates used in unit standardization", N,
          4, B, N,
          N,
          4, "# Define all your conversion rates here instead of typing them each", N,
          4, "# time you are converting amounts, for example in unit standardization.", N,
          4, "# We have already listed common conversion rates below, but you", N,
          4, "# might have to add rates specific to your project, or change the target", N,
          4, "# unit if you are standardizing to other units than meters, hectares,", N,
          4, "# and kilograms.", N,
          N,
          4, "# Standardizing length to meters", N,
          8, "foot", 24, "<- 0.3048", N,
          8, "mile", 24, "<- 1609.34", N,
          8, "km", 24, "<- 1000", N,
          8, "yard", 24, "<- 0.9144", N,
          8, "inch", 24, "<- 0.0254", N,
          N,
          4, "# Standardizing area to hectares", N,
          8, "sqfoot", 24, "<- (1 / 107639)", N,
          8, "sqmile", 24, "<- (1 / 258.999)", N,
          8, "sqmtr", 24, "<- (1 / 10000)", N,
          8, "sqkmtr", 24, "<- (1 / 100)", N,
          8, "acre", 24, "<- 0.404686", N,
          N,
          4, "# Standardizing weight to kilograms", N,
          8, "pound", 24, "<- 0.453592", N,
          8, "gram", 24, "<- 0.001", N,
          8, "impTon", 24, "<- 1016.05", N,
          8, "usTon", 24, "<- 907.1874996", N,
          8, "mtrTon", 24, "<- 1000", N,
          N,
          4, B, N,
          4, "# Set lists of variables", N,
          4, B, N,
          N,
          4, "# This is a good location to create lists of variables to be used at", N,
          4, "# multiple locations across the project. Examples of such lists might", N,
          4, "# be different lists of controls to be used across multiple regressions.", N,
          4, "# By defining these lists here, you can easily make updates and have", N,
          4, "# those updates applied to all regressions without a large risk", N,
          4, "# of copy and paste errors.", N,
          N,
          8, "# Control variables", N,
          8, "# Example: household_controls", 50, "<- c(\"income\", \"female_headed\")", N,
          8, "# Example: country_controls", 50, "<- c(\"GDP\", \"inflation\", \"unemployment\")", N,
          N,
          4, B, N,
          4, "# Set a project library path", N,
          4, B, N,
          N,
          4, "# It is possible to control exactly which version of each package", N,
          4, "# is used in the project, for example with a project library or the", N,
          4, "# renv package. This prevents different versions of installed", N,
          4, "# packages from leading to different results.", N, N,
          8, "# .libPaths(c(file.path(dataWorkFolder, \"your_library_folder\"), .libPaths()))", N,
          N,
          4, B, N,
          4, "# Anything else", N,
          4, B, N,
          N,
          4, "# Everything that is constant may be included here. One example of", N,
          4, "# something not constant that should be included here is exchange", N,
          4, "# rates. It is best practice to have one variable with the exchange rate", N,
          4, "# here, and reference this each time a currency conversion is done. If", N,
          4, "# the currency exchange rate needs to be updated, then it only has to", N,
          4, "# be done at one place for the whole project.", N)
  }

  list(p0 = p0, p1 = p1, p2 = p2, p3 = p3, round_master = round_master,
       task_master = task_master, round_globals = round_globals, round_run = round_run,
       unit_globals = unit_globals, subfolder_globals = subfolder_globals, setup = setup)
})

ief_templates <- list(stata = ief_stata, r = ief_r)
