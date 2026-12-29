# Create placeholder files so that Git tracks empty folders

`iegitaddmd()` is the R port of the Stata command `iegitaddmd`. Git does
not track empty folders, or folders that only contain ignored files, so
a folder structure created with
[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
is not shared through GitHub until each folder has content.
`iegitaddmd()` creates a placeholder file (by default a `README.md` that
explains its purpose) in every empty subfolder of `folder`. The default
file has exactly the content of the file written by the Stata command.

## Usage

``` r
iegitaddmd(
  folder,
  comparefolder = NULL,
  customfile = NULL,
  all = FALSE,
  skip = FALSE,
  replace = FALSE,
  skipfolders = NULL,
  automatic = FALSE,
  dryrun = FALSE,
  prompt = interactive()
)
```

## Arguments

- folder:

  Full path of the folder (usually a clone of a Git repository) in which
  placeholder files are created. Paths of 10 characters or less are
  refused, as in Stata, to protect against creating files all over a
  drive.

- comparefolder:

  Full path of a folder tree to compare with `folder`. The last folder
  name of `folder` and `comparefolder` must be the same.

- customfile:

  Path of a file to use as placeholder instead of the default
  `README.md`. The copies keep the file name of `customfile`.

- all:

  Create the placeholder file in `folder` and in every subfolder, empty
  or not.

- skip:

  With `all = TRUE`, do nothing in folders that already have a file with
  the name of the placeholder file.

- replace:

  With `all = TRUE`, overwrite files that have the name of the
  placeholder file.

- skipfolders:

  Names (not paths) of folders that are skipped together with all their
  subfolders. `.git` is always skipped. Not used with `comparefolder`,
  as in Stata.

- automatic:

  Create the files without asking for confirmation.

- dryrun:

  List the files that would be created without creating them.

- prompt:

  How to ask for confirmation when `automatic = FALSE`: `TRUE` asks in
  the console with [`readline()`](https://rdrr.io/r/base/readline.html),
  `FALSE` means that nobody can be asked (see the section Confirmation),
  and a function receives the question as a string and returns the
  answer.

## Value

Invisibly, the full paths of the placeholder files created, or that
would have been created with `dryrun = TRUE`. Each file is also reported
with a message.

## Details

With `comparefolder`, the function instead compares `folder` (for
example a new clone of a repository) with another copy of the same
folder tree (for example the old project folder in a synced drive). For
every folder that exists in `comparefolder` but not in `folder`, the
folder is created in `folder` with a placeholder file in each of its
leaf folders.

## Confirmation

Like the Stata command, `iegitaddmd()` asks for confirmation before it
creates each file unless `automatic = TRUE`. The answer is `Y` (create),
`N` (do not create) or `BREAK` (stop with an error). In a
non-interactive session there is nobody to answer, so the function stops
before creating anything unless `automatic = TRUE` or `dryrun = TRUE`;
it never waits for input. A dry run without `automatic` lists the files
without asking.

## Examples

``` r
repo <- file.path(tempdir(), "my_repository")
dir.create(file.path(repo, "data", "raw"), recursive = TRUE)
dir.create(file.path(repo, "output"))
iegitaddmd(repo, dryrun = TRUE)
#> DRY RUN! Without `dryrun = TRUE` the file [/tmp/RtmpoTgB9g/my_repository/data/raw/README.md] would have been created.
#> DRY RUN! Without `dryrun = TRUE` the file [/tmp/RtmpoTgB9g/my_repository/output/README.md] would have been created.
iegitaddmd(repo, automatic = TRUE)
#> File [/tmp/RtmpoTgB9g/my_repository/data/raw/README.md] created.
#> File [/tmp/RtmpoTgB9g/my_repository/output/README.md] created.
list.files(repo, recursive = TRUE)
#> [1] "data/raw/README.md" "output/README.md"  
unlink(repo, recursive = TRUE)
```
