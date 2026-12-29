# Each step mirrors one call in inst/validation/do/iefolder.do. With
# language = "stata", the folder tree after every step must equal the tree
# Stata created, and every do-file must equal Stata's byte for byte after
# two kinds of lines are normalised: "Last date modified: <date>" (the date
# of the run) and 'global projectfolder "<path>"' (the scratch folder the
# command ran in).

ief_steps <- list(
  project = list("new project"),
  round = list("new round Baseline"),
  round_abb = list("new round Endline", abbreviation = "EL"),
  unitofobs = list("new unitofobs household", abbreviation = "HH"),
  unitofobs_noabb = list("new unitofobs village"),
  subfolder = list("new subfolder followup"),
  round_subfolder = list("new round studentFU", subfolder = "followup",
                         abbreviation = "sFU")
)

ief_read <- function(path) rawToChar(readBin(path, "raw", file.size(path)))

ief_norm <- function(x) {
  x <- gsub("(?m)(Last date modified: )[^\n]*$", "\\1<date>", x, perl = TRUE)
  gsub("(?m)^(\\s*global projectfolder \")[^\"\n]+(\")$", "\\1<projectfolder>\\2", x,
       perl = TRUE)
}

ief_tree <- function(root) {
  f <- list.files(root, recursive = TRUE, all.files = TRUE, include.dirs = TRUE)
  sort(ifelse(dir.exists(file.path(root, f)), paste0(f, "/"), f), method = "radix")
}

ief_stata_tree <- function(step) {
  sort(readLines(stata_ref(paste0("iefolder_tree_", step, ".txt"))), method = "radix")
}

ief_build <- function(proj, steps = names(ief_steps), language = "stata") {
  for (s in steps) {
    suppressMessages(do.call(iefolder, c(ief_steps[[s]],
                                         list(projectfolder = proj, language = language))))
  }
}

ief_newproj <- function() {
  proj <- file.path(withr_tempdir(), "project")
  dir.create(proj)
  proj
}

test_that("iefolder matches Stata after every step (tree and project master)", {
  proj <- ief_newproj()
  for (s in names(ief_steps)) {
    suppressMessages(do.call(iefolder, c(ief_steps[[s]],
                                         list(projectfolder = proj, language = "stata"))))
    expect_identical(ief_tree(proj), ief_stata_tree(s), info = s)
    r_master <- ief_read(file.path(proj, "DataWork", "Project_MasterDofile.do"))
    s_master <- ief_read(stata_ref(file.path("iefolder_files", paste0("master_", s, ".do"))))
    expect_identical(ief_norm(r_master), ief_norm(s_master), info = s)
  }
})

test_that("every do-file written by iefolder matches Stata", {
  proj <- ief_newproj()
  ief_build(proj)
  tree <- ief_tree(proj)
  expect_identical(tree, ief_stata_tree("final"))
  dofiles <- tree[endsWith(tree, ".do")]
  expect_length(dofiles, 17L)
  for (f in dofiles) {
    ref <- stata_ref(file.path("iefolder_files", basename(f)))
    expect_identical(ief_norm(ief_read(file.path(proj, f))), ief_norm(ief_read(ref)),
                     info = f)
  }
})

test_that("only the date and project folder lines are normalised", {
  proj <- ief_newproj()
  ief_build(proj, "project")
  r_lines <- strsplit(ief_read(file.path(proj, "DataWork", "Project_MasterDofile.do")),
                      "\n", fixed = TRUE)[[1]]
  s_lines <- strsplit(ief_read(stata_ref("iefolder_files/master_project.do")),
                      "\n", fixed = TRUE)[[1]]
  expect_length(r_lines, length(s_lines))
  differ <- r_lines != s_lines
  expect_true(all(grepl("Last date modified|global projectfolder", r_lines[differ])))
  sl <- function(x) gsub("\\", "/", x, fixed = TRUE)
  expect_true(any(grepl(paste0("global projectfolder \"", sl(proj), "\""), sl(r_lines), fixed = TRUE)))
})

test_that("calls that fail in Stata fail in R and change nothing", {
  td <- withr_tempdir()
  proj <- file.path(td, "project")
  dir.create(proj)
  ief_build(proj)
  dir.create(file.path(td, "nomaster", "DataWork", "EncryptedData"), recursive = TRUE)
  before_tree <- ief_tree(proj)
  master <- file.path(proj, "DataWork", "Project_MasterDofile.do")
  before_master <- ief_read(master)

  calls <- list(
    project_exists  = list("new project", msg = "already exists"),
    no_parent       = list("new project", projectfolder = file.path(td, "nosuch"),
                           msg = "does not exist"),
    round_exists    = list("new round Baseline", msg = "already exists"),
    abb_used        = list("new round Midline", abbreviation = "EL", msg = "EL has already been used"),
    name_used_unit  = list("new round household", msg = "household has already been used"),
    name_used_abb   = list("new subfolder HH", msg = "HH has already been used"),
    no_subfolder    = list("new round Midline", subfolder = "nosuch", msg = "subfolder nosuch has not been created"),
    bad_subcommand  = list("create round Midline", msg = "valid subcommand"),
    bad_itemtype    = list("new survey Midline", msg = "valid item type"),
    project_name    = list("new project Midline", msg = "may not specify a name"),
    no_name         = list("new round", msg = "must specify a name"),
    abb_subfolder   = list("new subfolder midsub", abbreviation = "ms", msg = "abbreviation"),
    two_words       = list("new round Mid line", msg = "too many words"),
    invalid_name    = list("new round 2ndround", msg = "Invalid item name"),
    short_name      = list("new round A", msg = "Invalid item name"),
    invalid_abb     = list("new round Midline", abbreviation = "2M", msg = "abbreviation"),
    subfolder_unit  = list("new unitofobs school", subfolder = "followup", msg = "can only be used together"),
    subfolder_space = list("new round Midline", subfolder = "a b", msg = "too many words"),
    no_master       = list("new round Midline", projectfolder = file.path(td, "nomaster"),
                           msg = "was not found")
  )
  rc <- utils::read.csv(stata_ref("iefolder_errors.csv"), stringsAsFactors = FALSE)
  expect_setequal(rc$case, names(calls))
  for (case in names(calls)) {
    args <- calls[[case]]
    msg <- args$msg
    args$msg <- NULL
    if (is.null(args$projectfolder)) args$projectfolder <- proj
    args$language <- "stata"
    expect_true(rc$rc[rc$case == case] != 0, info = case)
    expect_error(do.call(iefolder, args), msg, fixed = TRUE, info = case)
  }
  expect_identical(ief_tree(proj), before_tree)
  expect_identical(ief_tree(proj), ief_stata_tree("after_errors"))
  expect_identical(ief_read(master), before_master)
})

test_that("language is detected from the existing project master", {
  proj <- ief_newproj()
  suppressMessages(iefolder("new", "project", projectfolder = proj, language = "stata"))
  suppressMessages(iefolder("new", "round", "Baseline", projectfolder = proj))
  expect_true(file.exists(file.path(proj, "DataWork", "Baseline", "Baseline_MasterDofile.do")))
  expect_false(file.exists(file.path(proj, "DataWork", "Baseline", "Baseline_main.R")))
  expect_error(suppressMessages(iefolder("new round Endline", projectfolder = proj,
                                         language = "r")),
               "created with language = \"stata\"", fixed = TRUE)
})

test_that("lines edited by hand are kept when items are added", {
  proj <- ief_newproj()
  ief_build(proj, c("project", "round"))
  master <- file.path(proj, "DataWork", "Project_MasterDofile.do")
  x <- readLines(master)
  i <- grep("global dataWorkFolder", x, fixed = TRUE)
  custom <- c("   global myfolder \"$dataWorkFolder/$user/`x'\"", "\tdisplay \"tab line\"  ")
  x <- append(x, custom, after = i)
  writeLines(x, master)
  suppressMessages(iefolder("new round Endline", projectfolder = proj, language = "stata"))
  y <- readLines(master)
  expect_true(all(custom %in% y))
  expect_identical(sum(y == custom[1]), 1L)
})

test_that("language = 'r' builds the same folders with R scripts", {
  proj_s <- ief_newproj()
  proj_r <- ief_newproj()
  ief_build(proj_s)
  ief_build(proj_r, language = "r")
  to_r <- function(x) {
    x <- sub("Project_MasterDofile\\.do$", "main.R", x)
    x <- sub("global_setup\\.do$", "global_setup.R", x)
    sub("_MasterDofile\\.do$", "_main.R", x)
  }
  expect_identical(ief_tree(proj_r), sort(to_r(ief_tree(proj_s)), method = "radix"))

  scripts <- list.files(proj_r, pattern = "\\.R$", recursive = TRUE, full.names = TRUE)
  expect_length(scripts, 17L)
  for (f in scripts) expect_silent(parse(f))

  # The R master keeps the same section markers and name lines as Stata's
  r_lines <- readLines(file.path(proj_r, "DataWork", "main.R"))
  s_lines <- readLines(file.path(proj_s, "DataWork", "Project_MasterDofile.do"))
  marks <- function(x, sep) chartr(sep, "|", x[startsWith(x, paste0(sep, "iefolder")) |
                                                 grepl(paste0("^\\", sep, "(round|untObs|subFld)"), x)])
  expect_identical(marks(r_lines, "#"), marks(s_lines, "*"))
})

test_that("the R scripts run and point to the folders that were created", {
  proj <- ief_newproj()
  ief_build(proj, language = "r")
  env <- new.env()
  scripts <- list.files(proj, pattern = "main\\.R$", recursive = TRUE, full.names = TRUE)
  for (f in scripts) {
    x <- readLines(f)
    x <- sub("packages <- c(\"ietoolkit\")", "packages <- character()", x, fixed = TRUE)
    x <- sub("<- FALSE", "<- TRUE", x, fixed = TRUE)
    x <- sub("if (FALSE)", "if (TRUE)", x, fixed = TRUE)
    x <- gsub("source(", "sys.source(envir = environment(), file = ", x, fixed = TRUE)
    writeLines(x, f)
  }
  sys.source(file.path(proj, "DataWork", "main.R"), envir = env)
  paths <- unlist(mget(ls(env), env))
  paths <- paths[vapply(paths, function(p) is.character(p) && grepl("DataWork", p), TRUE)]
  # Project globals, three rounds with their sub-folders, two units, one subfolder
  expect_gt(length(paths), 60L)
  expect_true(all(dir.exists(paths)))
  expect_identical(unname(env$sFU), file.path(proj, "DataWork", "followup", "studentFU"))
})

test_that("iefolder accepts separate arguments and checks the project folder", {
  proj <- ief_newproj()
  out <- suppressMessages(iefolder("new", "project", projectfolder = proj))
  expect_true(file.exists(file.path(proj, "DataWork", "main.R")))
  expect_true(file.path(proj, "DataWork") %in% out$folders)
  expect_message(iefolder("new", "round", "Baseline", projectfolder = proj, abbreviation = "BL"),
                 "Command ran successfully")
  expect_true(file.exists(file.path(proj, "DataWork", "Baseline", "Dofiles", "BL_cleaning_main.R")))
  expect_error(iefolder("new", "project"), "`projectfolder` is required")
  expect_error(iefolder("new", "round", "Endline", projectfolder = proj, language = "python"),
               "should be one of")
})
