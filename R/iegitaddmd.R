#' Create placeholder files so that Git tracks empty folders
#'
#' `iegitaddmd()` is the R port of the Stata command `iegitaddmd`. Git does
#' not track empty folders, or folders that only contain ignored files, so a
#' folder structure created with [iefolder()] is not shared through GitHub
#' until each folder has content. `iegitaddmd()` creates a placeholder file
#' (by default a `README.md` that explains its purpose) in every empty
#' subfolder of `folder`. The default file has exactly the content of the
#' file written by the Stata command.
#'
#' With `comparefolder`, the function instead compares `folder` (for example
#' a new clone of a repository) with another copy of the same folder tree
#' (for example the old project folder in a synced drive). For every folder
#' that exists in `comparefolder` but not in `folder`, the folder is created
#' in `folder` with a placeholder file in each of its leaf folders.
#'
#' @section Confirmation:
#' Like the Stata command, `iegitaddmd()` asks for confirmation before it
#' creates each file unless `automatic = TRUE`. The answer is `Y` (create),
#' `N` (do not create) or `BREAK` (stop with an error). In a non-interactive
#' session there is nobody to answer, so the function stops before creating
#' anything unless `automatic = TRUE` or `dryrun = TRUE`; it never waits for
#' input. A dry run without `automatic` lists the files without asking.
#'
#' @param folder Full path of the folder (usually a clone of a Git
#'   repository) in which placeholder files are created. Paths of 10
#'   characters or less are refused, as in Stata, to protect against
#'   creating files all over a drive.
#' @param comparefolder Full path of a folder tree to compare with `folder`.
#'   The last folder name of `folder` and `comparefolder` must be the same.
#' @param customfile Path of a file to use as placeholder instead of the
#'   default `README.md`. The copies keep the file name of `customfile`.
#' @param all Create the placeholder file in `folder` and in every subfolder,
#'   empty or not.
#' @param skip With `all = TRUE`, do nothing in folders that already have a
#'   file with the name of the placeholder file.
#' @param replace With `all = TRUE`, overwrite files that have the name of the
#'   placeholder file.
#' @param skipfolders Names (not paths) of folders that are skipped together
#'   with all their subfolders. `.git` is always skipped. Not used with
#'   `comparefolder`, as in Stata.
#' @param automatic Create the files without asking for confirmation.
#' @param dryrun List the files that would be created without creating them.
#' @param prompt How to ask for confirmation when `automatic = FALSE`: `TRUE`
#'   asks in the console with [readline()], `FALSE` means that nobody can be
#'   asked (see the section Confirmation), and a function receives the
#'   question as a string and returns the answer.
#'
#' @return Invisibly, the full paths of the placeholder files created, or
#'   that would have been created with `dryrun = TRUE`. Each file is also
#'   reported with a message.
#' @export
#' @examples
#' repo <- file.path(tempdir(), "my_repository")
#' dir.create(file.path(repo, "data", "raw"), recursive = TRUE)
#' dir.create(file.path(repo, "output"))
#' iegitaddmd(repo, dryrun = TRUE)
#' iegitaddmd(repo, automatic = TRUE)
#' list.files(repo, recursive = TRUE)
#' unlink(repo, recursive = TRUE)
iegitaddmd <- function(folder, comparefolder = NULL, customfile = NULL, all = FALSE,
                       skip = FALSE, replace = FALSE, skipfolders = NULL,
                       automatic = FALSE, dryrun = FALSE, prompt = interactive()) {

  bad_path <- function(arg, path) {
    stop("The folder used in `", arg, "` [", path, "] does not exist or you have not ",
         "entered the full path. For example, full paths on most Windows computers ",
         "start with C:/ and on most Mac computers with /Users/. Specify the whole ",
         "file path to the repository folder, not just C:/ or /Users/, as that would ",
         "create the placeholder file in every empty folder on your computer.",
         call. = FALSE)
  }
  std <- function(p) gsub("\\", "/", p, fixed = TRUE)
  last_folder <- function(p) sub("^.*/", "", p)

  # ---- folder -----------------------------------------------------------------
  if (missing(folder) || length(folder) != 1L || is.na(folder)) {
    stop("The argument `folder` is required.", call. = FALSE)
  }
  folder <- as.character(folder)
  if (!dir.exists(folder) || nchar(folder) <= 10) bad_path("folder", folder)
  folder_std <- std(folder)

  # ---- comparefolder --------------------------------------------------------------
  compare <- !is.null(comparefolder) && nzchar(comparefolder)
  if (compare) {
    comparefolder <- as.character(comparefolder)
    if (!dir.exists(comparefolder) || nchar(comparefolder) <= 10) {
      bad_path("comparefolder", comparefolder)
    }
    this_last <- last_folder(folder_std)
    comp_last <- last_folder(std(comparefolder))
    if (comp_last != this_last) {
      stop("The last folder [", this_last, "] in `folder` [", folder, "] is not ",
           "identical to the last folder [", comp_last, "] in `comparefolder` [",
           comparefolder, "]. This is an indication that the two folder trees to be ",
           "compared are not two versions of the same folder tree.", call. = FALSE)
    }
  }

  # ---- customfile --------------------------------------------------------------------
  custom <- !is.null(customfile) && nzchar(customfile)
  if (custom) {
    customfile <- as.character(customfile)
    if (!file.exists(customfile) || dir.exists(customfile)) {
      stop("File \"", customfile, "\" was not found. Remember that you must enter the ",
           "full path. For example, on most Windows computers it starts with C:/ and ",
           "on most Mac computers with /Users/.", call. = FALSE)
    }
    customfile <- std(customfile)
    newfile <- last_folder(customfile)
  } else {
    customfile <- ""
    newfile <- "README.md"
  }

  # ---- skip, replace, skipfolders --------------------------------------------------
  if (isTRUE(skip) && isTRUE(replace)) {
    stop("The arguments `skip` and `replace` may not be used at the same time.",
         call. = FALSE)
  }
  if (compare && (isTRUE(all) || isTRUE(skip) || isTRUE(replace))) {
    stop("The arguments `all`, `skip` and `replace` may not be used when ",
         "`comparefolder` is used.", call. = FALSE)
  }
  skipfolders <- as.character(skipfolders)
  if (any(grepl("[/\\\\]", skipfolders))) {
    stop("`skipfolders` [", paste(skipfolders, collapse = " "), "] may not include ",
         "forward or backward slashes, i.e., it may not include paths. Only folder ",
         "names are accepted.", call. = FALSE)
  }
  if (any(grepl("[*?]", skipfolders))) {
    stop("Wild cards like * and ? are not supported in `skipfolders` [",
         paste(skipfolders, collapse = " "), "]. While they are valid characters in ",
         "folder names on Linux and Mac systems, they are not allowed on Windows and ",
         "are therefore not accepted in folder names in this command.", call. = FALSE)
  }
  skipfolders <- c(skipfolders, ".git")

  # ---- confirmation -------------------------------------------------------------------
  automatic <- isTRUE(automatic)
  dryrun <- isTRUE(dryrun)
  ask <- if (is.function(prompt)) {
    prompt
  } else if (isTRUE(prompt)) {
    function(question) readline(paste0(question, " "))
  } else {
    NULL
  }
  if (!automatic && is.null(ask) && !dryrun) {
    stop("iegitaddmd() asks for confirmation before it creates each file, and ",
         "nobody can be asked in a non-interactive session. Use `automatic = TRUE` ",
         "to create the files without confirmation (check the list first with ",
         "`dryrun = TRUE`).", call. = FALSE)
  }

  st <- new.env(parent = emptyenv())
  st$files <- character()
  opts <- list(newfile = newfile, customfile = customfile, all = isTRUE(all),
               skip = isTRUE(skip), replace = isTRUE(replace),
               skipfolders = skipfolders, automatic = automatic, dryrun = dryrun,
               ask = ask)

  if (!compare) {
    igmd_walk(folder_std, folder, opts, st)
  } else {
    igmd_compare(folder_std, folder, comparefolder, opts, st)
  }
  invisible(st$files)
}

# Entries of a folder: files, folders and other entries, hidden ones included
igmd_list <- function(path) {
  e <- list.files(path, all.files = TRUE, no.. = TRUE)
  e <- sort(e, method = "radix")
  list(all = e, dirs = e[dir.exists(file.path(path, e))])
}

# Stata: iegitaddmd without comparefolder() (called recursively)
igmd_walk <- function(folder_std, folder, opts, st) {
  l <- igmd_list(folder_std)
  for (d in l$dirs) {
    if (d %in% opts$skipfolders) {
      message("SKIPPED: Folder [", folder, "/", d, "] is skipped. See the argument ",
              "`skipfolders`.")
    } else {
      igmd_walk(paste0(folder_std, "/", d), paste0(folder_std, "/", d), opts, st)
    }
  }
  if (!length(l$all)) {
    igmd_place(folder_std, opts, st)
  } else if (opts$all) {
    if (!file.exists(file.path(folder_std, opts$newfile))) {
      igmd_place(folder_std, opts, st)
    } else if (!opts$skip && !opts$replace) {
      stop("The file ", opts$newfile, " already exists in [", folder_std, "]. Either ",
           "remove `all = TRUE` or use either `skip = TRUE` or `replace = TRUE`.",
           call. = FALSE)
    } else if (opts$replace) {
      igmd_place(folder_std, opts, st)
    }
  }
  invisible()
}

# Stata: iegitaddmd with comparefolder() (called recursively)
igmd_compare <- function(folder_std, folder, comparefolder, opts, st) {
  comp_std <- gsub("\\", "/", comparefolder, fixed = TRUE)
  dlist <- igmd_list(folder_std)$dirs
  comp_dlist <- igmd_list(comp_std)$dirs
  for (d in setdiff(comp_dlist, dlist)) {
    for (leaf in igmd_leaves(paste0(comp_std, "/", d))) {
      igmd_place(sub(comp_std, folder, leaf, fixed = TRUE), opts, st)
    }
  }
  for (d in intersect(comp_dlist, dlist)) {
    sub_folder <- paste0(folder_std, "/", d)
    igmd_compare(sub_folder, sub_folder, paste0(comparefolder, "/", d), opts, st)
  }
  invisible()
}

# Stata: findLeafFolders. A leaf folder has no subfolders.
igmd_leaves <- function(folder) {
  dl <- igmd_list(folder)$dirs
  if (!length(dl)) return(folder)
  unlist(lapply(dl, function(d) igmd_leaves(paste0(folder, "/", d))), use.names = FALSE)
}

# Stata: writePlaceholder
igmd_place <- function(folder, opts, st) {
  target <- paste0(folder, "/", opts$newfile)
  answer <- "Y"
  if (!opts$automatic && !is.null(opts$ask)) {
    question <- paste0(
      "You are about to create a file [", opts$newfile, "] in the folder [", folder,
      "]. If the folder does not exist it will be created. Do you want to do that? ",
      "To confirm type Y and hit enter, to abort type N and hit enter. Type BREAK ",
      "and hit enter to stop the code. Use `automatic = TRUE` to not be asked ",
      "before creating files.",
      if (opts$dryrun) " NO FILE WILL BE CREATED AS `dryrun = TRUE` IS USED!")
    answer <- ""
    while (!toupper(answer) %in% c("Y", "N") && answer != "BREAK") {
      answer <- as.character(opts$ask(question))
      if (!length(answer) || is.na(answer[1])) answer <- "" else answer <- answer[1]
    }
    if (answer == "BREAK") stop("iegitaddmd() was stopped by the user.", call. = FALSE)
    answer <- toupper(answer)
  }
  if (answer == "N") {
    message("No file or folder created.")
  } else if (opts$dryrun) {
    message("DRY RUN! Without `dryrun = TRUE` the file [", target,
            "] would have been created.")
    st$files <- c(st$files, target)
  } else {
    if (!dir.exists(folder)) dir.create(folder, recursive = TRUE)
    if (nzchar(opts$customfile)) {
      if (!file.copy(opts$customfile, target, overwrite = TRUE)) {
        stop("Could not copy \"", opts$customfile, "\" to \"", target, "\".", call. = FALSE)
      }
    } else {
      con <- file(target, open = "wb")
      writeBin(charToRaw(paste0(paste(igmd_default_text, collapse = "\n\n"), "\n\n")), con)
      close(con)
    }
    message("File [", target, "] created.")
    st$files <- c(st$files, target)
  }
  invisible()
}

# Paragraphs of the default README.md, as written by the Stata command
igmd_default_text <- c(
  "# Placeholder file",
  paste0("This file has been created automatically by the command ",
         "**iegitaddmd** from the Stata package ",
         "[**ietoolkit**](https://worldbank.github.io/ietoolkit) to make ",
         "GitHub sync this folder. GitHub does not sync empty folders or ",
         "folders that only contain ignored files, but in research projects ",
         "it is often important to share the full standardized folder ",
         "structure along with the actual files. This command is intended to ",
         "be used with **iefolder**, but it can be used in any folder ",
         "structure intended to be shared on GitHub."),
  paste0("In recently started projects, it is typical to create data folders, ",
         "script folders (do-files, r-files) and output folders, among ",
         "others. The output folders are initially empty, but the script ",
         "files might include a file path to them for later use. If an output ",
         "folder is empty and another collaborator clones the repository, ",
         "then the output folder expected by the scripts will not be included ",
         "by GitHub in the cloned repository, and the script will not run ",
         "properly."),
  "## You should replace the content of this placeholder file",
  paste0("The text in this file should be replaced with text that describes ",
         "the intended use of this folder. This file is written in markdown ",
         "(.md) format, which is suitable for GitHub syncing (unlike ",
         ".doc/.docx). If the file is named *README.md*, GitHub automatically ",
         "displays its contents when someone navigates to the containing ",
         "folder on GitHub.com using a web browser."),
  paste0("If you are new to markup languages (markdown, html etc.) then this ",
         "[Markdown Tutorial](https://www.markdowntutorial.com/) is a great ",
         "place to start. If you have some experience with markup languages, ",
         "then this [Markdown Cheat ",
         "Sheet](https://guides.github.com/pdfs/markdown-cheatsheet-online.pdf) ",
         "is a great resource."),
  "## Add similar files in other folders",
  paste0("The Stata command **iegitaddmd** does not add anything to folders ",
         "that already have content unless this is explicitly requested using ",
         "the option `all`. It is best practice to create a *README.md* file ",
         "in any folders that have content, for example, in folders which ",
         "purpose might not obvious to someone using the repository for the ",
         "first time. Again, if the file is named *README.md*, then the ",
         "content of the file will be shown in the browser when someone ",
         "explores the repository on GitHub.com. This is a very good way to ",
         "document your code and your data work."),
  paste0("Another great use of a *README.md* file is to use it as a ",
         "documentation on how the folder it sits in and its subfolders are ",
         "organized,  where its content can be found, and where new content ",
         "is meant to be saved. For example, if you have a folder called ",
         "`/Baseline/`, then you can give a short description of the ",
         "activities conducted during the baseline and where data, scripts ",
         "and outputs related to it can be found."),
  "## Removing this file",
  paste0("Our recommendation is to not remove this file, as GitHub may stop ",
         "syncing the parent folder unless the folder now has other content. ",
         "We recommend to not even remove this file when content that is ",
         "committed to this repository is added to this folder and the file ",
         "can be removed without breaking the GitHub functionality, as it is ",
         "better practice to replace the content of this file with content ",
         "describing this specific folder rather than deleting it.")
)

