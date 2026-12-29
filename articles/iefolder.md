# iefolder: DIME project folders

[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
creates the `DataWork` folder of a project with the folder structure
that DIME Analytics recommends, together with master scripts that define
a path to every main folder. It then adds folders for data collection
rounds, units of observation and subfolders as the project grows. It
reproduces the Stata command `iefolder` (ietoolkit 7.5).

The function writes either R scripts or Stata do-files. With
`language = "stata"` it writes the same folders and the same do-files as
the Stata command. Each example below shows the Stata call on the left
and the R call on the right, together with the folders and files that
the call added and the lines it added to the project master do-file. The
Stata output is the record that Stata wrote when the validation do-file
ran; the R output is created when this page is built. The green box
under each example compares the complete folder tree and the complete
project master do-file with Stata’s.

Two kinds of lines are expected to differ, and the comparison replaces
them with placeholders before testing equality: the “Last date modified”
lines contain the date of the run, and the line
`global projectfolder "..."` contains the folder in which the command
ran. All other lines must be identical byte for byte.

## Argument names

The Stata command line becomes the first arguments of the R function,
either as separate strings or as one string. The default language is R,
because users of an R package will usually want R scripts. When an item
is added to an existing project and `language` is not given,
[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
uses the language of the master script it finds in `DataWork`.

| Stata | R |
|----|----|
| `iefolder new project, projectfolder("$proj")` | `iefolder("new", "project", projectfolder = proj)` or `iefolder("new project", projectfolder = proj)` |
| `iefolder new round Baseline, projectfolder("$proj")` | `iefolder("new", "round", "Baseline", projectfolder = proj)` |
| `abbreviation(BL)` | `abbreviation = "BL"` |
| `subfolder(followup)` | `subfolder = "followup"` |
| do-files (always) | `language = "stata"`; R scripts with `language = "r"` (the default) |

## Example 1: a new project

Stata

``` ie-code
iefolder new project, projectfolder("$proj")
```

Folders and files added

``` ie-out
DataWork/
DataWork/EncryptedData/
DataWork/MasterData/
DataWork/Project_MasterDofile.do
DataWork/global_setup.do
```

R

``` ie-code
iefolder("new", "project", projectfolder = proj,
         language = "stata")
```

Folders and files added

``` ie-out
DataWork/
DataWork/EncryptedData/
DataWork/MasterData/
DataWork/Project_MasterDofile.do
DataWork/global_setup.do
```

**✔ Same result as Stata** — full folder tree identical (5 folders and
files); project master do-file identical in all 165 lines after
normalising the date and project folder lines.

The project master do-file contains the lines that `iefolder` uses to
find its sections when it edits the file later, such as
`*iefolder*1*FolderGlobals*endRounds****`, and one line per item type
that lists the names already used. These lines must not be edited by
hand.

## Example 2: a new round

Stata

``` ie-code
iefolder new round Baseline, projectfolder("$proj")
```

Folders and files added

``` ie-out
DataWork/Baseline/
DataWork/Baseline/Baseline_MasterDofile.do
DataWork/Baseline/DataSets/
DataWork/Baseline/DataSets/Deidentified/
DataWork/Baseline/DataSets/Final/
DataWork/Baseline/DataSets/Intermediate/
DataWork/Baseline/Documentation/
DataWork/Baseline/Dofiles/
DataWork/Baseline/Dofiles/Analysis/
DataWork/Baseline/Dofiles/Baseline_analysis_MasterDofile.do
DataWork/Baseline/Dofiles/Baseline_cleaning_MasterDofile.do
DataWork/Baseline/Dofiles/Baseline_construct_MasterDofile.do
DataWork/Baseline/Dofiles/Cleaning/
DataWork/Baseline/Dofiles/Construct/
DataWork/Baseline/Output/
DataWork/Baseline/Output/Final/
DataWork/Baseline/Output/Raw/
DataWork/Baseline/Questionnaire/
DataWork/Baseline/Questionnaire/PreloadData/
DataWork/Baseline/Questionnaire/Questionnaire Develop/
DataWork/Baseline/Questionnaire/Questionnaire Documentation/
DataWork/Baseline/Questionnaire/Questionnaire Final/
DataWork/EncryptedData/Round Baseline Encrypted/
DataWork/EncryptedData/Round Baseline Encrypted/Dofiles Import/
DataWork/EncryptedData/Round Baseline Encrypted/Dofiles Import/Baseline_import_MasterDofile.do
DataWork/EncryptedData/Round Baseline Encrypted/High Frequency Checks/
DataWork/EncryptedData/Round Baseline Encrypted/Raw Identified Data/
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*****************************************************************

*iefolder*1*RoundGlobals*rounds*Baseline*Baseline*******************************
*iefolder will not work properly if the line above is edited

   *Baseline folder globals
   global Baseline               "$dataWorkFolder/Baseline" 
   global Baseline_encrypt       "$encryptFolder/Round Baseline Encrypted" 
   global Baseline_dt            "$Baseline/DataSets" 
   global Baseline_do            "$Baseline/Dofiles" 
   global Baseline_out           "$Baseline/Output" 


*iefolder*3*RunDofiles*Baseline*Baseline****************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the Baseline master dofile
       do "$Baseline/Baseline_MasterDofile.do" 
   }
```

R

``` ie-code
iefolder("new", "round", "Baseline", projectfolder = proj,
         language = "stata")
```

Folders and files added

``` ie-out
DataWork/Baseline/
DataWork/Baseline/Baseline_MasterDofile.do
DataWork/Baseline/DataSets/
DataWork/Baseline/DataSets/Deidentified/
DataWork/Baseline/DataSets/Final/
DataWork/Baseline/DataSets/Intermediate/
DataWork/Baseline/Documentation/
DataWork/Baseline/Dofiles/
DataWork/Baseline/Dofiles/Analysis/
DataWork/Baseline/Dofiles/Baseline_analysis_MasterDofile.do
DataWork/Baseline/Dofiles/Baseline_cleaning_MasterDofile.do
DataWork/Baseline/Dofiles/Baseline_construct_MasterDofile.do
DataWork/Baseline/Dofiles/Cleaning/
DataWork/Baseline/Dofiles/Construct/
DataWork/Baseline/Output/
DataWork/Baseline/Output/Final/
DataWork/Baseline/Output/Raw/
DataWork/Baseline/Questionnaire/
DataWork/Baseline/Questionnaire/PreloadData/
DataWork/Baseline/Questionnaire/Questionnaire Develop/
DataWork/Baseline/Questionnaire/Questionnaire Documentation/
DataWork/Baseline/Questionnaire/Questionnaire Final/
DataWork/EncryptedData/Round Baseline Encrypted/
DataWork/EncryptedData/Round Baseline Encrypted/Dofiles Import/
DataWork/EncryptedData/Round Baseline Encrypted/Dofiles Import/Baseline_import_MasterDofile.do
DataWork/EncryptedData/Round Baseline Encrypted/High Frequency Checks/
DataWork/EncryptedData/Round Baseline Encrypted/Raw Identified Data/
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*****************************************************************

*iefolder*1*RoundGlobals*rounds*Baseline*Baseline*******************************
*iefolder will not work properly if the line above is edited

   *Baseline folder globals
   global Baseline               "$dataWorkFolder/Baseline" 
   global Baseline_encrypt       "$encryptFolder/Round Baseline Encrypted" 
   global Baseline_dt            "$Baseline/DataSets" 
   global Baseline_do            "$Baseline/Dofiles" 
   global Baseline_out           "$Baseline/Output" 


*iefolder*3*RunDofiles*Baseline*Baseline****************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the Baseline master dofile
       do "$Baseline/Baseline_MasterDofile.do" 
   }
```

**✔ Same result as Stata** — full folder tree identical (32 folders and
files); project master do-file identical in all 184 lines after
normalising the date and project folder lines.

## Example 3: a second round with an abbreviation

The abbreviation replaces the round name in the globals, so the path to
the data sets of the endline round is `$EL_dt` instead of `$Endline_dt`.
The folders keep the full name.

Stata

``` ie-code
iefolder new round Endline, projectfolder("$proj") ///
  abbreviation(EL)
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Round Endline Encrypted/
DataWork/EncryptedData/Round Endline Encrypted/Dofiles Import/
DataWork/EncryptedData/Round Endline Encrypted/Dofiles Import/EL_import_MasterDofile.do
DataWork/EncryptedData/Round Endline Encrypted/High Frequency Checks/
DataWork/EncryptedData/Round Endline Encrypted/Raw Identified Data/
DataWork/Endline/
DataWork/Endline/DataSets/
DataWork/Endline/DataSets/Deidentified/
DataWork/Endline/DataSets/Final/
DataWork/Endline/DataSets/Intermediate/
DataWork/Endline/Documentation/
DataWork/Endline/Dofiles/
DataWork/Endline/Dofiles/Analysis/
DataWork/Endline/Dofiles/Cleaning/
DataWork/Endline/Dofiles/Construct/
DataWork/Endline/Dofiles/EL_analysis_MasterDofile.do
DataWork/Endline/Dofiles/EL_cleaning_MasterDofile.do
DataWork/Endline/Dofiles/EL_construct_MasterDofile.do
DataWork/Endline/Endline_MasterDofile.do
DataWork/Endline/Output/
DataWork/Endline/Output/Final/
DataWork/Endline/Output/Raw/
DataWork/Endline/Questionnaire/
DataWork/Endline/Questionnaire/PreloadData/
DataWork/Endline/Questionnaire/Questionnaire Develop/
DataWork/Endline/Questionnaire/Questionnaire Documentation/
DataWork/Endline/Questionnaire/Questionnaire Final/
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*Endline*EL******************************************************

*iefolder*1*RoundGlobals*rounds*Endline*EL**************************************
*iefolder will not work properly if the line above is edited

   *Endline folder globals
   global EL                     "$dataWorkFolder/Endline" 
   global EL_encrypt             "$encryptFolder/Round Endline Encrypted" 
   global EL_dt                  "$EL/DataSets" 
   global EL_do                  "$EL/Dofiles" 
   global EL_out                 "$EL/Output" 


*iefolder*3*RunDofiles*Endline*EL***********************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the Endline master dofile
       do "$EL/Endline_MasterDofile.do" 
   }
```

R

``` ie-code
iefolder("new", "round", "Endline", projectfolder = proj,
         abbreviation = "EL", language = "stata")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Round Endline Encrypted/
DataWork/EncryptedData/Round Endline Encrypted/Dofiles Import/
DataWork/EncryptedData/Round Endline Encrypted/Dofiles Import/EL_import_MasterDofile.do
DataWork/EncryptedData/Round Endline Encrypted/High Frequency Checks/
DataWork/EncryptedData/Round Endline Encrypted/Raw Identified Data/
DataWork/Endline/
DataWork/Endline/DataSets/
DataWork/Endline/DataSets/Deidentified/
DataWork/Endline/DataSets/Final/
DataWork/Endline/DataSets/Intermediate/
DataWork/Endline/Documentation/
DataWork/Endline/Dofiles/
DataWork/Endline/Dofiles/Analysis/
DataWork/Endline/Dofiles/Cleaning/
DataWork/Endline/Dofiles/Construct/
DataWork/Endline/Dofiles/EL_analysis_MasterDofile.do
DataWork/Endline/Dofiles/EL_cleaning_MasterDofile.do
DataWork/Endline/Dofiles/EL_construct_MasterDofile.do
DataWork/Endline/Endline_MasterDofile.do
DataWork/Endline/Output/
DataWork/Endline/Output/Final/
DataWork/Endline/Output/Raw/
DataWork/Endline/Questionnaire/
DataWork/Endline/Questionnaire/PreloadData/
DataWork/Endline/Questionnaire/Questionnaire Develop/
DataWork/Endline/Questionnaire/Questionnaire Documentation/
DataWork/Endline/Questionnaire/Questionnaire Final/
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*Endline*EL******************************************************

*iefolder*1*RoundGlobals*rounds*Endline*EL**************************************
*iefolder will not work properly if the line above is edited

   *Endline folder globals
   global EL                     "$dataWorkFolder/Endline" 
   global EL_encrypt             "$encryptFolder/Round Endline Encrypted" 
   global EL_dt                  "$EL/DataSets" 
   global EL_do                  "$EL/Dofiles" 
   global EL_out                 "$EL/Output" 


*iefolder*3*RunDofiles*Endline*EL***********************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the Endline master dofile
       do "$EL/Endline_MasterDofile.do" 
   }
```

**✔ Same result as Stata** — full folder tree identical (59 folders and
files); project master do-file identical in all 203 lines after
normalising the date and project folder lines.

## Example 4: units of observation

Stata

``` ie-code
iefolder new unitofobs household, ///
  projectfolder("$proj") abbreviation(HH)
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Master household Encrypted/
DataWork/EncryptedData/Master household Encrypted/DataSet/
DataWork/EncryptedData/Master household Encrypted/Sampling/
DataWork/EncryptedData/Master household Encrypted/Treatment Assignment/
DataWork/MasterData/household/
DataWork/MasterData/household/DataSet/
DataWork/MasterData/household/Dofiles/
```

Lines added to the project master do-file

``` ie-out
*untObs*household*HH************************************************************
   *household folder globals
   global HH                     "$mastData/household" 
   global HH_encrypt             "$encryptFolder/Master household Encrypted" 
```

R

``` ie-code
iefolder("new", "unitofobs", "household",
         projectfolder = proj, abbreviation = "HH",
         language = "stata")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Master household Encrypted/
DataWork/EncryptedData/Master household Encrypted/DataSet/
DataWork/EncryptedData/Master household Encrypted/Sampling/
DataWork/EncryptedData/Master household Encrypted/Treatment Assignment/
DataWork/MasterData/household/
DataWork/MasterData/household/DataSet/
DataWork/MasterData/household/Dofiles/
```

Lines added to the project master do-file

``` ie-out
*untObs*household*HH************************************************************
   *household folder globals
   global HH                     "$mastData/household" 
   global HH_encrypt             "$encryptFolder/Master household Encrypted" 
```

**✔ Same result as Stata** — full folder tree identical (66 folders and
files); project master do-file identical in all 207 lines after
normalising the date and project folder lines.

Stata

``` ie-code
iefolder new unitofobs village, projectfolder("$proj")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Master village Encrypted/
DataWork/EncryptedData/Master village Encrypted/DataSet/
DataWork/EncryptedData/Master village Encrypted/Sampling/
DataWork/EncryptedData/Master village Encrypted/Treatment Assignment/
DataWork/MasterData/village/
DataWork/MasterData/village/DataSet/
DataWork/MasterData/village/Dofiles/
```

Lines added to the project master do-file

``` ie-out
*untObs*household*HH*village****************************************************
   *village folder globals
   global village                "$mastData/village" 
   global village_encrypt        "$encryptFolder/Master village Encrypted" 
```

R

``` ie-code
iefolder("new", "unitofobs", "village",
         projectfolder = proj, language = "stata")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Master village Encrypted/
DataWork/EncryptedData/Master village Encrypted/DataSet/
DataWork/EncryptedData/Master village Encrypted/Sampling/
DataWork/EncryptedData/Master village Encrypted/Treatment Assignment/
DataWork/MasterData/village/
DataWork/MasterData/village/DataSet/
DataWork/MasterData/village/Dofiles/
```

Lines added to the project master do-file

``` ie-out
*untObs*household*HH*village****************************************************
   *village folder globals
   global village                "$mastData/village" 
   global village_encrypt        "$encryptFolder/Master village Encrypted" 
```

**✔ Same result as Stata** — full folder tree identical (73 folders and
files); project master do-file identical in all 211 lines after
normalising the date and project folder lines.

## Example 5: a subfolder and a round inside it

Stata

``` ie-code
iefolder new subfolder followup, projectfolder("$proj")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Subfolder followup Encrypted/
DataWork/followup/
```

Lines added to the project master do-file

``` ie-out
*subFld*followup****************************************************************
   *followup sub-folder globals
   global followup               "$dataWorkFolder/followup" 
   global followup_encrypt       "$encryptFolder/Subfolder followup Encrypted" 
```

R

``` ie-code
iefolder("new", "subfolder", "followup",
         projectfolder = proj, language = "stata")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Subfolder followup Encrypted/
DataWork/followup/
```

Lines added to the project master do-file

``` ie-out
*subFld*followup****************************************************************
   *followup sub-folder globals
   global followup               "$dataWorkFolder/followup" 
   global followup_encrypt       "$encryptFolder/Subfolder followup Encrypted" 
```

**✔ Same result as Stata** — full folder tree identical (75 folders and
files); project master do-file identical in all 215 lines after
normalising the date and project folder lines.

Stata

``` ie-code
iefolder new round studentFU, projectfolder("$proj") ///
  subfolder(followup) abbreviation(sFU)
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Dofiles Import/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Dofiles Import/sFU_import_MasterDofile.do
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/High Frequency Checks/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Raw Identified Data/
DataWork/followup/studentFU/
DataWork/followup/studentFU/DataSets/
DataWork/followup/studentFU/DataSets/Deidentified/
DataWork/followup/studentFU/DataSets/Final/
DataWork/followup/studentFU/DataSets/Intermediate/
DataWork/followup/studentFU/Documentation/
DataWork/followup/studentFU/Dofiles/
DataWork/followup/studentFU/Dofiles/Analysis/
DataWork/followup/studentFU/Dofiles/Cleaning/
DataWork/followup/studentFU/Dofiles/Construct/
DataWork/followup/studentFU/Dofiles/sFU_analysis_MasterDofile.do
DataWork/followup/studentFU/Dofiles/sFU_cleaning_MasterDofile.do
DataWork/followup/studentFU/Dofiles/sFU_construct_MasterDofile.do
DataWork/followup/studentFU/Output/
DataWork/followup/studentFU/Output/Final/
DataWork/followup/studentFU/Output/Raw/
DataWork/followup/studentFU/Questionnaire/
DataWork/followup/studentFU/Questionnaire/PreloadData/
DataWork/followup/studentFU/Questionnaire/Questionnaire Develop/
DataWork/followup/studentFU/Questionnaire/Questionnaire Documentation/
DataWork/followup/studentFU/Questionnaire/Questionnaire Final/
DataWork/followup/studentFU/studentFU_MasterDofile.do
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*Endline*EL*studentFU*sFU****************************************

*iefolder*1*RoundGlobals*rounds*studentFU*sFU***********************************
*iefolder will not work properly if the line above is edited

   *studentFU folder globals
   global sFU                    "$dataWorkFolder/followup/studentFU" 
   global sFU_encrypt            "$encryptFolder/Subfolder followup Encrypted/Round studentFU Encrypted" 
   global sFU_dt                 "$sFU/DataSets" 
   global sFU_do                 "$sFU/Dofiles" 
   global sFU_out                "$sFU/Output" 


*iefolder*3*RunDofiles*studentFU*sFU********************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the studentFU master dofile
       do "$sFU/studentFU_MasterDofile.do" 
   }
```

R

``` ie-code
iefolder("new", "round", "studentFU",
         projectfolder = proj, subfolder = "followup",
         abbreviation = "sFU", language = "stata")
```

Folders and files added

``` ie-out
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Dofiles Import/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Dofiles Import/sFU_import_MasterDofile.do
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/High Frequency Checks/
DataWork/EncryptedData/Subfolder followup Encrypted/Round studentFU Encrypted/Raw Identified Data/
DataWork/followup/studentFU/
DataWork/followup/studentFU/DataSets/
DataWork/followup/studentFU/DataSets/Deidentified/
DataWork/followup/studentFU/DataSets/Final/
DataWork/followup/studentFU/DataSets/Intermediate/
DataWork/followup/studentFU/Documentation/
DataWork/followup/studentFU/Dofiles/
DataWork/followup/studentFU/Dofiles/Analysis/
DataWork/followup/studentFU/Dofiles/Cleaning/
DataWork/followup/studentFU/Dofiles/Construct/
DataWork/followup/studentFU/Dofiles/sFU_analysis_MasterDofile.do
DataWork/followup/studentFU/Dofiles/sFU_cleaning_MasterDofile.do
DataWork/followup/studentFU/Dofiles/sFU_construct_MasterDofile.do
DataWork/followup/studentFU/Output/
DataWork/followup/studentFU/Output/Final/
DataWork/followup/studentFU/Output/Raw/
DataWork/followup/studentFU/Questionnaire/
DataWork/followup/studentFU/Questionnaire/PreloadData/
DataWork/followup/studentFU/Questionnaire/Questionnaire Develop/
DataWork/followup/studentFU/Questionnaire/Questionnaire Documentation/
DataWork/followup/studentFU/Questionnaire/Questionnaire Final/
DataWork/followup/studentFU/studentFU_MasterDofile.do
```

Lines added to the project master do-file

``` ie-out
*round*Baseline*Endline*EL*studentFU*sFU****************************************

*iefolder*1*RoundGlobals*rounds*studentFU*sFU***********************************
*iefolder will not work properly if the line above is edited

   *studentFU folder globals
   global sFU                    "$dataWorkFolder/followup/studentFU" 
   global sFU_encrypt            "$encryptFolder/Subfolder followup Encrypted/Round studentFU Encrypted" 
   global sFU_dt                 "$sFU/DataSets" 
   global sFU_do                 "$sFU/Dofiles" 
   global sFU_out                "$sFU/Output" 


*iefolder*3*RunDofiles*studentFU*sFU********************************************
*iefolder will not work properly if the line above is edited

   if (0) { //Change the 0 to 1 to run the studentFU master dofile
       do "$sFU/studentFU_MasterDofile.do" 
   }
```

**✔ Same result as Stata** — full folder tree identical (102 folders and
files); project master do-file identical in all 234 lines after
normalising the date and project folder lines.

## Round and task master do-files

Each round has a master do-file and four task master do-files (import,
cleaning, construct and analysis); the import do-file is stored in the
encrypted round folder because it is likely to handle identifying
information. The excerpt below is the part of the round master do-file
of the endline round that runs the task master do-files.

Stata

``` ie-code
* DataWork/Endline/Endline_MasterDofile.do
```

``` ie-out
   **Set the locals corresponding to the tasks you want
   * run to 1. To not run a task, set the local to 0.
   local importDo       0
   local cleaningDo     0
   local constructDo    0
   local analysisDo     0

   if (`importDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_doImp/EL_import_MasterDofile.do" 
   }

   if (`cleaningDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_cleaning_MasterDofile.do" 
   }

   if (`constructDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_construct_MasterDofile.do" 
   }

   if (`analysisDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_analysis_MasterDofile.do" 
   }

*iefolder*3*End_RunDofiles******************************************************
*iefolder will not work properly if the line above is edited
```

R

``` ie-code
# DataWork/Endline/Endline_MasterDofile.do
```

``` ie-out
   **Set the locals corresponding to the tasks you want
   * run to 1. To not run a task, set the local to 0.
   local importDo       0
   local cleaningDo     0
   local constructDo    0
   local analysisDo     0

   if (`importDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_doImp/EL_import_MasterDofile.do" 
   }

   if (`cleaningDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_cleaning_MasterDofile.do" 
   }

   if (`constructDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_construct_MasterDofile.do" 
   }

   if (`analysisDo' == 1) { // Change the local above to run or not to run this file
       do "$EL_do/EL_analysis_MasterDofile.do" 
   }

*iefolder*3*End_RunDofiles******************************************************
*iefolder will not work properly if the line above is edited
```

**✔ Same result as Stata** — 17 of 17 do-files in the final project
identical to Stata's after normalising the date and project folder
lines: the project master, global_setup.do, three round masters and
twelve task masters.

## Calls that fail

[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
stops with an error in every situation in which the Stata command stops,
and it checks all names before it creates anything, so a failed call
leaves the folders and the master do-file unchanged. The table lists the
calls of the validation do-file that must fail, the return code that
Stata gave, and the error message of the R function.

| Stata call (options other than projectfolder) | Stata return code | R error message |
|----|----|----|
| iefolder new project | 693 | The new folder cannot be created since the folder "\<folder\>/ProjectABC/DataWork" already exists. You may not use a name twice for the same type of folder. |
| iefolder new project | 693 | A new folder cannot be created in "\<folder\>/nosuch" as that folder does not exist. iefolder will not work properly if the names of the folders it depends on are changed. |
| iefolder new round Baseline | 693 | The new folder cannot be created since the folder "\<folder\>/ProjectABC/DataWork/Baseline" already exists. You may not use a name twice for the same type of folder. |
| iefolder new round Midline, abbreviation(EL) | 507 | The name EL has already been used as a folder name or abbreviation. No new folders are created and the master scripts have not been changed. |
| iefolder new round household | 507 | The name household has already been used as a folder name or abbreviation. No new folders are created and the master scripts have not been changed. |
| iefolder new subfolder HH | 507 | The name HH has already been used as a folder name or abbreviation. No new folders are created and the master scripts have not been changed. |
| iefolder new round Midline, subfolder(nosuch) | 507 | The subfolder nosuch has not been created by iefolder. Please only create subfolders with iefolder, and do not change the names once they are created. No new folders are created and the master scripts have not been changed. |
| iefolder create round Midline | 198 | You have not used a valid subcommand. You entered "create". The only subcommand is "new". |
| iefolder new survey Midline | 198 | You have not used a valid item type. You entered "survey". Use "project", "round", "unitofobs" or "subfolder". |
| iefolder new project Midline | 198 | You may not specify a name \[Midline\] when creating a new project. |
| iefolder new round | 198 | You must specify a name of the round. |
| iefolder new subfolder midsub, abbreviation(ms) | 198 | You may not use the argument \`abbreviation\` together with item type subfolder. |
| iefolder new round Mid line | 198 | You have specified too many words in \[new round Mid line\] or used a space in the item name. Spaces are not allowed in the item name. Use under_scores or camelCase. |
| iefolder new round 2ndround | 198 | Invalid item name. The item name \[2ndround\] can only include letters, numbers, or underscores, and the first character must be a letter. |
| iefolder new round A | 198 | Invalid item name. The item name \[A\] can only include letters, numbers, or underscores, and the first character must be a letter. |
| iefolder new round Midline, abbreviation(2M) | 198 | Invalid name in the argument \`abbreviation\`. The name \[2M\] can only include letters, numbers, or underscores, and the first character must be a letter. |
| iefolder new unitofobs school, subfolder(followup) | 198 | The argument \`subfolder\` can only be used together with item type "round" as only "round" folders can be organized in subfolders. |
| iefolder new round Midline, subfolder(a b) | 198 | You have specified too many words in \`subfolder\` \[a b\]. Spaces are not allowed, use under_scores or camelCase instead. |
| iefolder new round Midline | 601 | The project master file "\<folder\>/nomaster/DataWork/Project_MasterDofile.do" was not found. Items can only be added to a DataWork folder created by iefolder. |

**✔ Same result as Stata** — 19 calls fail in both Stata and R; after
the failed calls the folder tree and the project master do-file are
unchanged, as in Stata.

## R scripts instead of do-files

With `language = "r"`,
[`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md)
creates the same folders and writes R scripts in place of the do-files:
`DataWork/main.R` instead of `Project_MasterDofile.do`,
`global_setup.R`, `<round>_main.R` in each round folder and
`<abbreviation>_<task>_main.R` for each task. The scripts keep the
sections, comments and marker lines of the do-files, with `#` in place
of `*`. Folder paths are R variables built with
[`file.path()`](https://rdrr.io/r/base/file.path.html), and
[`source()`](https://rdrr.io/r/base/source.html) takes the place of
`do`. Stata has no R output to compare with, so the check below compares
the folder tree with Stata’s after each do-file name is replaced by the
name of the matching R script, and checks that every R script parses.

One difference from the do-files is deliberate. In the Stata master
do-file, the globals of subfolders and units of observation refer to
`$encryptFolder` before the line that defines it, so in a fresh Stata
session these paths start with an empty string. In `main.R` the
variables `mastData` and `encryptFolder` are defined together with
`dataWorkFolder`, before any section that uses them.

Stata

``` ie-code
* the same calls as in Examples 1 to 5
* DataWork/Project_MasterDofile.do, rounds section
```

``` ie-out
*iefolder*1*RoundGlobals*rounds*Baseline*Baseline*******************************
*iefolder will not work properly if the line above is edited

   *Baseline folder globals
   global Baseline               "$dataWorkFolder/Baseline" 
   global Baseline_encrypt       "$encryptFolder/Round Baseline Encrypted" 
   global Baseline_dt            "$Baseline/DataSets" 
   global Baseline_do            "$Baseline/Dofiles" 
   global Baseline_out           "$Baseline/Output" 


*iefolder*1*RoundGlobals*rounds*Endline*EL**************************************
*iefolder will not work properly if the line above is edited

   *Endline folder globals
   global EL                     "$dataWorkFolder/Endline" 
   global EL_encrypt             "$encryptFolder/Round Endline Encrypted" 
   global EL_dt                  "$EL/DataSets" 
   global EL_do                  "$EL/Dofiles" 
   global EL_out                 "$EL/Output" 


*iefolder*1*RoundGlobals*rounds*studentFU*sFU***********************************
*iefolder will not work properly if the line above is edited

   *studentFU folder globals
   global sFU                    "$dataWorkFolder/followup/studentFU" 
   global sFU_encrypt            "$encryptFolder/Subfolder followup Encrypted/Round studentFU Encrypted" 
   global sFU_dt                 "$sFU/DataSets" 
   global sFU_do                 "$sFU/Dofiles" 
   global sFU_out                "$sFU/Output" 

*iefolder*1*FolderGlobals*endRounds*********************************************
```

R

``` ie-code
iefolder("new", "project", projectfolder = proj_r)
iefolder("new", "round", "Baseline", projectfolder = proj_r)
iefolder("new", "round", "Endline", projectfolder = proj_r,
         abbreviation = "EL")
iefolder("new", "unitofobs", "household",
         projectfolder = proj_r, abbreviation = "HH")
iefolder("new", "unitofobs", "village", projectfolder = proj_r)
iefolder("new", "subfolder", "followup", projectfolder = proj_r)
iefolder("new", "round", "studentFU", projectfolder = proj_r,
         subfolder = "followup", abbreviation = "sFU")
# DataWork/main.R, rounds section
```

``` ie-out
#iefolder#1#RoundGlobals#rounds#Baseline#Baseline###############################
#iefolder will not work properly if the line above is edited

   # Baseline folder paths
   Baseline                      <- file.path(dataWorkFolder, "Baseline")
   Baseline_encrypt              <- file.path(encryptFolder, "Round Baseline Encrypted")
   Baseline_dt                   <- file.path(Baseline, "DataSets")
   Baseline_do                   <- file.path(Baseline, "Dofiles")
   Baseline_out                  <- file.path(Baseline, "Output")


#iefolder#1#RoundGlobals#rounds#Endline#EL######################################
#iefolder will not work properly if the line above is edited

   # Endline folder paths
   EL                            <- file.path(dataWorkFolder, "Endline")
   EL_encrypt                    <- file.path(encryptFolder, "Round Endline Encrypted")
   EL_dt                         <- file.path(EL, "DataSets")
   EL_do                         <- file.path(EL, "Dofiles")
   EL_out                        <- file.path(EL, "Output")


#iefolder#1#RoundGlobals#rounds#studentFU#sFU###################################
#iefolder will not work properly if the line above is edited

   # studentFU folder paths
   sFU                           <- file.path(dataWorkFolder, "followup", "studentFU")
   sFU_encrypt                   <- file.path(encryptFolder, "Subfolder followup Encrypted", "Round studentFU Encrypted")
   sFU_dt                        <- file.path(sFU, "DataSets")
   sFU_do                        <- file.path(sFU, "Dofiles")
   sFU_out                       <- file.path(sFU, "Output")

#iefolder#1#FolderGlobals#endRounds#############################################
```

**✔ Same result as Stata** — folder tree identical to Stata's (102
folders and files) once do-file names are mapped to R script names; 17
of 17 R scripts parse.

The beginning of `main.R`, with the section that sets the project folder
for each user:

``` ie-out
   # Users
   # -----------

   # User Number:
   # You                     1    # Replace "You" with your name
   # Next User               2    # Assign a user number to each additional collaborator of this code

   # Set this value to the user currently using this file
   user <- 1

   # Root folder paths
   # ---------------------

   if (user == 1) {
       projectfolder <- "<projectfolder>"
   }

   if (user == 2) {
       projectfolder <- ""  # Enter the file path to the project folder for the next user here
   }

# These lines are used to test that the name is not already used (do not edit manually)
#round#Baseline#Endline#EL#studentFU#sFU########################################
#untObs#household#HH#village####################################################
#subFld#followup################################################################
#iefolder will not work properly if the lines above are edited


   # Project folder paths
   # ---------------------

   dataWorkFolder                <- file.path(projectfolder, "DataWork")
   mastData                      <- file.path(dataWorkFolder, "MasterData")
   encryptFolder                 <- file.path(dataWorkFolder, "EncryptedData")
```
