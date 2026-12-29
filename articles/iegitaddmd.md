# iegitaddmd: placeholders for empty folders

Git does not track empty folders, or folders that contain only ignored
files. A folder structure created with
[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
is therefore not shared through GitHub until each folder has some
content, and a collaborator who clones the repository will be missing
the folders that the scripts expect.
[`iegitaddmd()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iegitaddmd.md)
solves this by creating a placeholder file, by default a `README.md`
that explains its purpose, in every empty subfolder. It reproduces the
Stata command `iegitaddmd` (ietoolkit 7.5), and the default placeholder
file has exactly the content of the file that Stata writes.

Each example below runs on the same small folder tree, which the
validation do-file and this page both build from scratch:

``` ie-out
proj/
  .git/
  .git/HEAD
  code/
  data/
  data/clean/
  data/clean/data.csv
  data/raw/
  docs/
  docs/README.md
  hidden/
  hidden/.gitkeep
  output/
  output/figures/
  output/tables/
  skipme/
  skipme/empty/
```

The folders `code`, `data/raw`, `output/tables`, `output/figures` and
`skipme/empty` are empty. The folder `hidden` contains only the hidden
file `.gitkeep`, so it is not empty. The folder `.git` is always
skipped.

The Stata call is on the left and the R call on the right, each with the
messages it printed; `<root>` stands for the full path of the folder
tree. The Stata messages are those that Stata printed when the
validation do-file ran; the R messages are produced when this page is
built. Stata visits subfolders in the order the file system lists them
while R visits them in alphabetical order, so the messages can come in a
different order. The green box compares the folder tree after the call,
including the size of every file, and the set of reported files and
skipped folders.

## Argument names

| Stata | R |
|----|----|
| `folder("$root")` | `folder = root` (first argument) |
| `comparefolder()`, `customfile()`, `skipfolders()` | `comparefolder`, `customfile`, `skipfolders` (a character vector) |
| `all`, `skip`, `replace`, `automatic`, `dryrun` | logical arguments, for example `all = TRUE` |
| the confirmation prompt | `prompt`: `TRUE` asks in the console, a function supplies the answers |

Without `automatic`, both versions ask for confirmation before each
file. The R function asks only when `prompt` allows it, which by default
is in an interactive session. In a non-interactive session it stops with
an error before creating anything, unless `automatic = TRUE` or
`dryrun = TRUE`, so a script never waits for input that cannot come.

## Example 1: placeholders in all empty folders

Stata

``` ie-code
iegitaddmd, folder("$root") automatic
```

``` ie-out
File [<root>/output/tables/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/code/README.md] created.
File [<root>/skipme/empty/README.md] created.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
File [<root>/data/raw/README.md] created.
```

R

``` ie-code
iegitaddmd(root, automatic = TRUE)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
File [<root>/code/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/skipme/empty/README.md] created.
```

**✔ Same result as Stata** — folder tree after the call identical (21
folders and files, with file sizes); 6 reported files and folders
identical.

## Example 2: a custom placeholder file

The custom file is copied unchanged and keeps its file name.

Stata

``` ie-code
iegitaddmd, folder("$root") automatic ///
  customfile("$custom/placeholder.txt")
```

``` ie-out
File [<root>/output/tables/placeholder.txt] created.
File [<root>/output/figures/placeholder.txt] created.
File [<root>/code/placeholder.txt] created.
File [<root>/skipme/empty/placeholder.txt] created.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
File [<root>/data/raw/placeholder.txt] created.
```

R

``` ie-code
iegitaddmd(root, automatic = TRUE,
           customfile = custom)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
File [<root>/code/placeholder.txt] created.
File [<root>/data/raw/placeholder.txt] created.
File [<root>/output/figures/placeholder.txt] created.
File [<root>/output/tables/placeholder.txt] created.
File [<root>/skipme/empty/placeholder.txt] created.
```

**✔ Same result as Stata** — folder tree after the call identical (21
folders and files, with file sizes); 6 reported files and folders
identical.

## Example 3: skipping folders by name

Stata

``` ie-code
iegitaddmd, folder("$root") skipfolders(skipme) ///
  automatic
```

``` ie-out
File [<root>/output/tables/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/code/README.md] created.
SKIPPED: Folder [<root>/skipme] is skipped. See option skipvars() in iegitaddmd.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
File [<root>/data/raw/README.md] created.
```

R

``` ie-code
iegitaddmd(root, skipfolders = "skipme",
           automatic = TRUE)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
File [<root>/code/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/tables/README.md] created.
SKIPPED: Folder [<root>/skipme] is skipped. See the argument `skipfolders`.
```

**✔ Same result as Stata** — folder tree after the call identical (20
folders and files, with file sizes); 6 reported files and folders
identical.

## Example 4: every folder, keeping existing files

With `all`, the placeholder is created in every folder, empty or not.
The folder `docs` already has a `README.md`; `skip` keeps it.

Stata

``` ie-code
iegitaddmd, folder("$root") all skip automatic
```

``` ie-out
File [<root>/hidden/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/README.md] created.
File [<root>/code/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/skipme/README.md] created.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
File [<root>/data/clean/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/data/README.md] created.
File [<root>/README.md] created.
```

R

``` ie-code
iegitaddmd(root, all = TRUE, skip = TRUE,
           automatic = TRUE)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
File [<root>/code/README.md] created.
File [<root>/data/clean/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/data/README.md] created.
File [<root>/hidden/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/output/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/skipme/README.md] created.
File [<root>/README.md] created.
```

**✔ Same result as Stata** — folder tree after the call identical (27
folders and files, with file sizes); 12 reported files and folders
identical.

## Example 5: every folder, replacing existing files

With `replace`, the existing `docs/README.md` is overwritten by the
placeholder; the folder trees show the new file size.

Stata

``` ie-code
iegitaddmd, folder("$root") all replace automatic
```

``` ie-out
File [<root>/hidden/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/README.md] created.
File [<root>/code/README.md] created.
File [<root>/docs/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/skipme/README.md] created.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
File [<root>/data/clean/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/data/README.md] created.
File [<root>/README.md] created.
```

R

``` ie-code
iegitaddmd(root, all = TRUE, replace = TRUE,
           automatic = TRUE)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
File [<root>/code/README.md] created.
File [<root>/data/clean/README.md] created.
File [<root>/data/raw/README.md] created.
File [<root>/data/README.md] created.
File [<root>/docs/README.md] created.
File [<root>/hidden/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/output/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/skipme/README.md] created.
File [<root>/README.md] created.
```

**✔ Same result as Stata** — folder tree after the call identical (27
folders and files, with file sizes); 13 reported files and folders
identical.

## Example 6: a dry run

A dry run lists the files that would be created and creates none, so the
folder tree after the call equals the fixture.

Stata

``` ie-code
iegitaddmd, folder("$root") automatic dryrun
```

``` ie-out
DRY RUN! Without option dryrun file [<root>/output/tables/README.md] would have been created.
DRY RUN! Without option dryrun file [<root>/output/figures/README.md] would have been created.
DRY RUN! Without option dryrun file [<root>/code/README.md] would have been created.
DRY RUN! Without option dryrun file [<root>/skipme/empty/README.md] would have been created.
SKIPPED: Folder [<root>/.git] is skipped. See option skipvars() in iegitaddmd.
DRY RUN! Without option dryrun file [<root>/data/raw/README.md] would have been created.
```

R

``` ie-code
iegitaddmd(root, automatic = TRUE, dryrun = TRUE)
```

``` ie-out
SKIPPED: Folder [<root>/.git] is skipped. See the argument `skipfolders`.
DRY RUN! Without `dryrun = TRUE` the file [<root>/code/README.md] would have been created.
DRY RUN! Without `dryrun = TRUE` the file [<root>/data/raw/README.md] would have been created.
DRY RUN! Without `dryrun = TRUE` the file [<root>/output/figures/README.md] would have been created.
DRY RUN! Without `dryrun = TRUE` the file [<root>/output/tables/README.md] would have been created.
DRY RUN! Without `dryrun = TRUE` the file [<root>/skipme/empty/README.md] would have been created.
```

**✔ Same result as Stata** — folder tree after the call identical (16
folders and files, with file sizes); 6 reported files and folders
identical.

## Example 7: comparing a clone with the original folders

Here `root` is a new clone that contains only `.git`, `code` (with a
script) and `data/clean`, and `original` is the full folder tree of the
fixture. Every folder that exists only in the original is created in the
clone, and a placeholder is written in each of its leaf folders. The
placeholder in `docs` is created even though the original `docs` folder
has its own `README.md`, because the comparison looks only at folders.

Stata

``` ie-code
iegitaddmd, folder("$clone") ///
  comparefolder("$original") automatic
```

``` ie-out
File [<root>/hidden/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/docs/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/data/raw/README.md] created.
```

R

``` ie-code
iegitaddmd(root, comparefolder = original,
           automatic = TRUE)
```

``` ie-out
File [<root>/docs/README.md] created.
File [<root>/hidden/README.md] created.
File [<root>/output/figures/README.md] created.
File [<root>/output/tables/README.md] created.
File [<root>/skipme/empty/README.md] created.
File [<root>/data/raw/README.md] created.
```

**✔ Same result as Stata** — folder tree after the call identical (21
folders and files, with file sizes); 6 reported files and folders
identical.

Stata

``` ie-code
iegitaddmd, folder("$clone") ///
  comparefolder("$original") automatic ///
  customfile("$custom/placeholder.txt")
```

``` ie-out
File [<root>/hidden/placeholder.txt] created.
File [<root>/output/tables/placeholder.txt] created.
File [<root>/output/figures/placeholder.txt] created.
File [<root>/docs/placeholder.txt] created.
File [<root>/skipme/empty/placeholder.txt] created.
File [<root>/data/raw/placeholder.txt] created.
```

R

``` ie-code
iegitaddmd(root, comparefolder = original,
           customfile = custom, automatic = TRUE)
```

``` ie-out
File [<root>/docs/placeholder.txt] created.
File [<root>/hidden/placeholder.txt] created.
File [<root>/output/figures/placeholder.txt] created.
File [<root>/output/tables/placeholder.txt] created.
File [<root>/skipme/empty/placeholder.txt] created.
File [<root>/data/raw/placeholder.txt] created.
```

**✔ Same result as Stata** — folder tree after the call identical (21
folders and files, with file sizes); 6 reported files and folders
identical.

## The default placeholder file

Stata

``` ie-code
* code/README.md written by Stata
```

``` ie-out
# Placeholder file

This file has been created automatically by the command **iegitaddmd**

In recently started projects, it is typical to create data folders, sc

## You should replace the content of this placeholder file
...
```

R

``` ie-code
# code/README.md written by R
```

``` ie-out
# Placeholder file

This file has been created automatically by the command **iegitaddmd**

In recently started projects, it is typical to create data folders, sc

## You should replace the content of this placeholder file
...
```

**✔ Same result as Stata** — the placeholder files are identical byte
for byte (3240 bytes).

## Calls that fail

The R function stops with an error in every situation in which the Stata
command stops. The table lists the calls of the validation do-file that
must fail, the return code that Stata gave, and the error message of the
R function.

| R arguments | Stata return code | R error message |
|----|----|----|
| folder = \<folder\>/nosuch, automatic = true | 693 | The folder used in \`folder\` \[\<folder\>/nosuch\] does not exist or you have not entered the full path. For example, full paths on most Windows computers start with C:/ and on most Mac computers with /Users/. Specify the whole file path to the repository folder, not just C:/ or /Users/, as that would create the placeholder file in every empty folder on your computer. |
| folder = /tmp, automatic = true | 693 | The folder used in \`folder\` \[/tmp\] does not exist or you have not entered the full path. For example, full paths on most Windows computers start with C:/ and on most Mac computers with /Users/. Specify the whole file path to the repository folder, not just C:/ or /Users/, as that would create the placeholder file in every empty folder on your computer. |
| comparefolder = \<folder\>/nosuch, folder = \<folder\>/errors/proj, automatic = true | 693 | The folder used in \`comparefolder\` \[\<folder\>/nosuch\] does not exist or you have not entered the full path. For example, full paths on most Windows computers start with C:/ and on most Mac computers with /Users/. Specify the whole file path to the repository folder, not just C:/ or /Users/, as that would create the placeholder file in every empty folder on your computer. |
| comparefolder = \<folder\>/errors/other/data, folder = \<folder\>/errors/proj, automatic = true | 693 | The last folder \[proj\] in \`folder\` \[\<folder\>/errors/proj\] is not identical to the last folder \[data\] in \`comparefolder\` \[\<folder\>/errors/other/data\]. This is an indication that the two folder trees to be compared are not two versions of the same folder tree. |
| customfile = \<folder\>/nosuch.md, folder = \<folder\>/errors/proj, automatic = true | 693 | File "\<folder\>/nosuch.md" was not found. Remember that you must enter the full path. For example, on most Windows computers it starts with C:/ and on most Mac computers with /Users/. |
| all = true, skip = true, replace = true, folder = \<folder\>/errors/proj, automatic = true | 198 | The arguments \`skip\` and \`replace\` may not be used at the same time. |
| comparefolder = \<folder\>/other/proj, all = true, folder = \<folder\>/errors/proj, automatic = true | 198 | The arguments \`all\`, \`skip\` and \`replace\` may not be used when \`comparefolder\` is used. |
| skipfolders = data/raw, folder = \<folder\>/errors/proj, automatic = true | 198 | \`skipfolders\` \[data/raw\] may not include forward or backward slashes, i.e., it may not include paths. Only folder names are accepted. |
| skipfolders = da\*, folder = \<folder\>/errors/proj, automatic = true | 198 | Wild cards like \* and ? are not supported in \`skipfolders\` \[da\*\]. While they are valid characters in folder names on Linux and Mac systems, they are not allowed on Windows and are therefore not accepted in folder names in this command. |
| all = true, folder = \<folder\>/errors/proj, automatic = true | 602 | The file README.md already exists in \[\<folder\>/errors/proj/docs\]. Either remove \`all = TRUE\` or use either \`skip = TRUE\` or \`replace = TRUE\`. |

**✔ Same result as Stata** — 10 calls fail in both Stata and R.
