# Set up DIME's standard project folders and master scripts

`iefolder()` is the R port of the Stata command `iefolder`. It creates
the `DataWork` folder of a project with DIME's standard folder structure
and the master scripts that define a path to every main folder, and it
adds folders for data collection rounds, units of observation and
subfolders to an existing `DataWork` folder. When an item is added, the
project master script is edited in place: the lines written by
`iefolder` mark where new content goes, and all other lines, including
manual edits, are kept as they are.

## Usage

``` r
iefolder(
  subcommand,
  itemtype = NULL,
  itemname = NULL,
  projectfolder,
  abbreviation = NULL,
  subfolder = NULL,
  language = c("r", "stata")
)
```

## Arguments

- subcommand:

  The subcommand. Only `"new"` exists. A complete Stata command line
  such as `"new round Baseline"` is also accepted, in which case
  `itemtype` and `itemname` are left out.

- itemtype:

  One of `"project"`, `"round"`, `"unitofobs"` or `"subfolder"`.

- itemname:

  Name of the round, unit of observation or subfolder. Not used with
  `"project"`.

- projectfolder:

  The folder in which `DataWork` is created (new projects) or already
  exists (all other item types).

- abbreviation:

  Optional abbreviation used in the folder paths of a round or a unit of
  observation instead of `itemname`, for example `"BL"` for `Baseline`
  gives `BL_dt` instead of `Baseline_dt`.

- subfolder:

  Name of a subfolder created earlier with `itemtype = "subfolder"`, in
  which a new round is created. Only used with rounds.

- language:

  `"r"` writes R scripts, `"stata"` writes the do-files of the Stata
  command. See the section Language.

## Value

Invisibly, a list with the folders created (`folders`) and the files
written or updated (`files`), as full paths.

## Item types

- `"project"` creates `DataWork`, `DataWork/MasterData`,
  `DataWork/EncryptedData`, the project master script and the
  `global_setup` script for constants.

- `"round"` creates the round folder (`DataSets`, `Dofiles`, `Output`,
  `Documentation`, `Questionnaire` and their subfolders), the encrypted
  round folder in `EncryptedData`, a round master script and one master
  script per task (import, cleaning, construct, analysis). The project
  master script gets the paths to the round folders and a block that
  runs the round master script.

- `"unitofobs"` creates a folder for a unit of observation in
  `MasterData` and in `EncryptedData`.

- `"subfolder"` creates a folder in `DataWork` (and in `EncryptedData`)
  in which rounds can be organised with the `subfolder` argument.

Names of rounds, units of observation and subfolders, and their
abbreviations, must be unique across all item types. They may contain
only letters, numbers and underscores, must start with a letter and must
have at least two characters.

## Language

With `language = "stata"` the function writes the same folders and the
same do-files as the Stata command, byte for byte except for the date in
the "Last date modified" lines and the project folder path, which depend
on when and where the command runs. The package validation compares this
output with Stata's. With `language = "r"` (the default) the folder
structure is the same, and the do-files are replaced by R scripts with
the same sections and comments: `DataWork/main.R` (project master),
`DataWork/global_setup.R`, `<round>_main.R` in each round folder and
`<abbreviation>_<task>_main.R` for each task. Folder paths are R
variables instead of Stata globals, for example
`Baseline_dt <- file.path(Baseline, "DataSets")`.

R is the default because users of an R package will usually want R
scripts; the Stata mode exists for teams that work in Stata and to
validate the port. When an item is added to an existing project and
`language` is not given, the language is taken from the project master
script that exists in `DataWork` (`main.R` or
`Project_MasterDofile.do`).

## Examples

``` r
project <- file.path(tempdir(), "ProjectABC")
dir.create(project)
iefolder("new", "project", projectfolder = project)
#> Command ran successfully, a new DataWork folder was created at:
#>   1) [/tmp/Rtmpufeg5S/ProjectABC/DataWork]
iefolder("new", "round", "Baseline", projectfolder = project,
         abbreviation = "BL")
#> Command ran successfully, for the round [Baseline] the following folders and master script were created:
#>   1) [/tmp/Rtmpufeg5S/ProjectABC/DataWork/Baseline]
#>   2) [/tmp/Rtmpufeg5S/ProjectABC/DataWork/EncryptedData/Round Baseline Encrypted]
#>   3) [/tmp/Rtmpufeg5S/ProjectABC/DataWork/Baseline/Baseline_main.R]
iefolder("new", "unitofobs", "household", projectfolder = project)
#> Command ran successfully, for the unit of observation [household] the following folders were created:
#>   1) [/tmp/Rtmpufeg5S/ProjectABC/DataWork/MasterData/household]
#>   2) [/tmp/Rtmpufeg5S/ProjectABC/DataWork/EncryptedData/Master household Encrypted]
list.files(file.path(project, "DataWork"), recursive = TRUE)
#> [1] "Baseline/Baseline_main.R"                                              
#> [2] "Baseline/Dofiles/BL_analysis_main.R"                                   
#> [3] "Baseline/Dofiles/BL_cleaning_main.R"                                   
#> [4] "Baseline/Dofiles/BL_construct_main.R"                                  
#> [5] "EncryptedData/Round Baseline Encrypted/Dofiles Import/BL_import_main.R"
#> [6] "global_setup.R"                                                        
#> [7] "main.R"                                                                

# The same structure with the do-files of the Stata command
project2 <- file.path(tempdir(), "ProjectDEF")
dir.create(project2)
iefolder("new project", projectfolder = project2, language = "stata")
#> Command ran successfully, a new DataWork folder was created at:
#>   1) [/tmp/Rtmpufeg5S/ProjectDEF/DataWork]
iefolder("new round Baseline", projectfolder = project2)
#> Command ran successfully, for the round [Baseline] the following folders and master do-file were created:
#>   1) [/tmp/Rtmpufeg5S/ProjectDEF/DataWork/Baseline]
#>   2) [/tmp/Rtmpufeg5S/ProjectDEF/DataWork/EncryptedData/Round Baseline Encrypted]
#>   3) [/tmp/Rtmpufeg5S/ProjectDEF/DataWork/Baseline/Baseline_MasterDofile.do]
unlink(c(project, project2), recursive = TRUE)
```
