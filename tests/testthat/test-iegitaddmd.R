# Each case mirrors one call in inst/validation/do/iegitaddmd.do on the same
# fixture tree. The folder tree after the call (with file sizes) must equal
# Stata's, the files reported as created (or, in a dry run, as would be
# created) and the skipped folders must be the same, and the default
# placeholder file must equal Stata's byte for byte. Stata lists folders in
# file-system order, so the reported files are compared as sets.

igmd_write <- function(path, text) {
  con <- file(path, open = "wb")
  writeBin(charToRaw(paste0(text, "\n")), con)
  close(con)
}

# The fixture of iegitaddmd.do (ig_fixture)
igmd_fixture <- function(root) {
  for (d in c(".git", "code", "data/raw", "data/clean", "docs", "hidden", "output/tables",
              "output/figures", "skipme/empty")) {
    dir.create(file.path(root, d), recursive = TRUE)
  }
  igmd_write(file.path(root, ".git", "HEAD"), "ref: refs/heads/main")
  igmd_write(file.path(root, "data", "clean", "data.csv"), "id,value")
  igmd_write(file.path(root, "docs", "README.md"), "# Existing documentation")
  igmd_write(file.path(root, "hidden", ".gitkeep"), "")
  root
}

# The clone of iegitaddmd.do (ig_clone)
igmd_clone <- function(root) {
  for (d in c(".git", "code", "data/clean")) dir.create(file.path(root, d), recursive = TRUE)
  igmd_write(file.path(root, ".git", "HEAD"), "ref: refs/heads/main")
  igmd_write(file.path(root, "code", "main.do"), "* main")
  igmd_write(file.path(root, "data", "clean", "data.csv"), "id,value")
  root
}

igmd_tree <- function(root) {
  f <- list.files(root, recursive = TRUE, all.files = TRUE, include.dirs = TRUE)
  p <- file.path(root, f)
  out <- ifelse(dir.exists(p), paste0(f, "/"), paste0(f, "\t", file.size(p)))
  sort(out, method = "radix")
}

igmd_stata_tree <- function(case) {
  sort(readLines(stata_ref(paste0("iegitaddmd_tree_", case, ".txt"))), method = "radix")
}

# Reported events as "type path", path relative to the root
igmd_events <- function(lines, root) {
  type <- ifelse(startsWith(lines, "File ["), "created",
                 ifelse(startsWith(lines, "DRY RUN!"), "dryrun",
                        ifelse(startsWith(lines, "SKIPPED:"), "skipped", NA)))
  path <- sub("^[^[]*\\[([^]]*)\\].*$", "\\1", lines)
  # Windows paths may use either separator
  path <- sub(gsub("\\", "/", root, fixed = TRUE), "<root>",
              gsub("\\", "/", path, fixed = TRUE), fixed = TRUE)
  sort(paste(type, path)[!is.na(type)], method = "radix")
}

igmd_stata_events <- function(case) {
  igmd_events(readLines(stata_ref(paste0("iegitaddmd_log_", case, ".txt"))), "<root>")
}

igmd_run <- function(...) {
  msgs <- character()
  res <- withCallingHandlers(iegitaddmd(...), message = function(m) {
    msgs <<- c(msgs, sub("\n$", "", conditionMessage(m)))
    invokeRestart("muffleMessage")
  })
  list(files = res, messages = msgs)
}

igmd_custom <- function() {
  f <- file.path(withr_tempdir(), "placeholder.txt")
  igmd_write(f, "This folder is intentionally empty.")
  f
}

cases <- list(
  default = list(automatic = TRUE),
  customfile = list(customfile = "CUSTOM", automatic = TRUE),
  skipfolders = list(skipfolders = "skipme", automatic = TRUE),
  all_skip = list(all = TRUE, skip = TRUE, automatic = TRUE),
  all_replace = list(all = TRUE, replace = TRUE, automatic = TRUE),
  dryrun = list(automatic = TRUE, dryrun = TRUE)
)

for (case in names(cases)) {
  test_that(paste("iegitaddmd matches Stata:", case), {
    root <- igmd_fixture(file.path(withr_tempdir(), "proj"))
    args <- cases[[case]]
    if (identical(args$customfile, "CUSTOM")) args$customfile <- igmd_custom()
    out <- do.call(igmd_run, c(list(folder = root), args))
    expect_identical(igmd_tree(root), igmd_stata_tree(case))
    ev <- igmd_events(out$messages, root)
    expect_identical(ev, igmd_stata_events(case))
    reported <- sort(sub("^(created|dryrun) ", "", ev[!startsWith(ev, "skipped")]))
    sl <- function(x) gsub("\\", "/", x, fixed = TRUE)
    expect_identical(sort(sub(sl(root), "<root>", sl(out$files), fixed = TRUE)), reported)
  })
}

for (case in c("compare", "compare_custom")) {
  test_that(paste("iegitaddmd matches Stata:", case), {
    td <- withr_tempdir()
    original <- igmd_fixture(file.path(td, "original", "proj"))
    clone <- igmd_clone(file.path(td, "clone", "proj"))
    args <- list(folder = clone, comparefolder = original, automatic = TRUE)
    if (case == "compare_custom") args$customfile <- igmd_custom()
    out <- do.call(igmd_run, args)
    expect_identical(igmd_tree(clone), igmd_stata_tree(case))
    expect_identical(igmd_events(out$messages, clone), igmd_stata_events(case))
  })
}

test_that("the default placeholder file equals Stata's byte for byte", {
  root <- igmd_fixture(file.path(withr_tempdir(), "proj"))
  suppressMessages(iegitaddmd(root, automatic = TRUE))
  ref <- stata_ref("iegitaddmd_README.md")
  for (f in c("code", "data/raw", "output/tables", "output/figures", "skipme/empty")) {
    p <- file.path(root, f, "README.md")
    expect_identical(readBin(p, "raw", file.size(p)), readBin(ref, "raw", file.size(ref)),
                     info = f)
  }
})

test_that("a custom placeholder file is copied unchanged", {
  root <- igmd_fixture(file.path(withr_tempdir(), "proj"))
  custom <- igmd_custom()
  files <- suppressMessages(iegitaddmd(root, customfile = custom, automatic = TRUE))
  expect_length(files, 5L)
  for (f in files) expect_identical(readLines(f), readLines(custom))
})

test_that("calls that fail in Stata fail in R", {
  td <- withr_tempdir()
  root <- igmd_fixture(file.path(td, "errors", "proj"))
  dir.create(file.path(td, "errors", "other", "data"), recursive = TRUE)
  other <- igmd_fixture(file.path(td, "other", "proj"))
  calls <- list(
    no_folder     = list(folder = file.path(td, "nosuch"), msg = "does not exist"),
    short_folder  = list(folder = "/tmp", msg = "does not exist"),
    no_compare    = list(comparefolder = file.path(td, "nosuch"), msg = "`comparefolder`"),
    compare_name  = list(comparefolder = file.path(td, "errors", "other", "data"),
                         msg = "is not identical to the last folder"),
    no_customfile = list(customfile = file.path(td, "nosuch.md"), msg = "was not found"),
    skip_replace  = list(all = TRUE, skip = TRUE, replace = TRUE, msg = "may not be used at the same time"),
    compare_all   = list(comparefolder = other, all = TRUE, msg = "may not be used when"),
    skip_slash    = list(skipfolders = "data/raw", msg = "slashes"),
    skip_wildcard = list(skipfolders = "da*", msg = "Wild cards"),
    all_exists    = list(all = TRUE, msg = "already exists")
  )
  rc <- utils::read.csv(stata_ref("iegitaddmd_errors.csv"), stringsAsFactors = FALSE)
  expect_setequal(rc$case, names(calls))
  for (case in names(calls)) {
    args <- calls[[case]]
    msg <- args$msg
    args$msg <- NULL
    if (is.null(args$folder)) args$folder <- root
    args$automatic <- TRUE
    expect_true(rc$rc[rc$case == case] != 0, info = case)
    expect_error(suppressMessages(do.call(iegitaddmd, args)), msg, fixed = TRUE, info = case)
  }
})

test_that("confirmation is asked for each file and never blocks", {
  root <- igmd_fixture(file.path(withr_tempdir(), "proj"))
  before <- igmd_tree(root)
  # Nobody to ask: stop before anything is created
  expect_error(iegitaddmd(root, prompt = FALSE), "non-interactive")
  expect_identical(igmd_tree(root), before)
  # A dry run lists the files without asking
  files <- suppressMessages(iegitaddmd(root, dryrun = TRUE, prompt = FALSE))
  expect_length(files, 5L)
  expect_identical(igmd_tree(root), before)
  # Answers: N creates nothing, invalid answers are asked again, y creates
  asked <- 0L
  no <- function(q) { asked <<- asked + 1L; "N" }
  out <- igmd_run(root, prompt = no)
  expect_identical(sum(out$messages == "No file or folder created."), 5L)
  expect_identical(asked, 5L)
  expect_identical(igmd_tree(root), before)
  answers <- c("maybe", "y", rep("Y", 4))
  yes <- function(q) { a <- answers[1]; answers <<- answers[-1]; a }
  files <- suppressMessages(iegitaddmd(root, prompt = yes))
  expect_length(files, 5L)
  expect_identical(igmd_tree(root), igmd_stata_tree("default"))
  # BREAK stops with an error
  root2 <- igmd_fixture(file.path(withr_tempdir(), "proj"))
  expect_error(suppressMessages(iegitaddmd(root2, prompt = function(q) "BREAK")),
               "stopped by the user")
})

test_that("iegitaddmd works on a folder structure created by iefolder", {
  proj <- file.path(withr_tempdir(), "project")
  dir.create(proj)
  suppressMessages(iefolder("new project", projectfolder = proj))
  suppressMessages(iefolder("new round Baseline", projectfolder = proj))
  files <- suppressMessages(iegitaddmd(file.path(proj, "DataWork"), automatic = TRUE))
  dirs <- list.dirs(proj)
  empty <- dirs[vapply(dirs, function(d) length(list.files(d, all.files = TRUE, no.. = TRUE)) == 1L &&
                         file.exists(file.path(d, "README.md")), TRUE)]
  sl <- function(x) gsub("\\", "/", x, fixed = TRUE)
  expect_setequal(sl(dirname(files)), sl(empty))
  expect_gt(length(files), 15L)
})
