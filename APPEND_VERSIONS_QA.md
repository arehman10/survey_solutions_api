# Appending versions of a questionnaire (v1.9.0): rules, tests and limits

`suso export get , versions()` and `suso export append`, frontend 1.9.0 (`2026-12-25-VERSIONS`), Java backend 1.8.0 (unchanged). Written 25 December 2026. All data in the tests are made up; the server is a mock server on the same computer. **Nothing was run on a real server or with a real export.**

## Exact rules

### Versions and files

1. `versions(all)` reads the complete list of versions of the questionnaire. When the list is not complete, for example because of `suso config, maxrows()`, the command stops before the first export (r(459)). A version that is named but not on the server stops it with r(111).
2. Each version is one export job, one after the other. `istatus()`, `from()`, `to()`, `meta`, `nometa` and `translation()` apply to every version. A version without an export file is left out and returned in `r(nofile)`; its archive of an earlier run stays and is named. When one version fails, nothing is appended and the archives stay.
3. The version of an export comes from `export__info.json`, otherwise from its name (`_<number>_STATA` or `_v<number>`, at most six digits), otherwise from `versions()`. A number in `versions()` that contradicts `export__info.json` stops the command; one that contradicts only the name is used, with a note.
4. An archive is read as it is. A folder is read with the list that suso wrote at the last extraction, as long as the listed `.dta` files still have the listed sizes; other `.dta` files in it are named and left out. A folder without such a list is read completely. When another type of export, such as paradata, was extracted into the folder later, the last extraction with `.dta` files counts; if `export__info.json` is not the one of that extraction, it does not give the version, and `versions()` is needed. The same holds for files that were unpacked by hand into a folder where suso extracted another type of export.
5. The main file is the file with `interview__id` and without another row identifier. Its name can change; the newest name is used. The other files are matched by name, capitals ignored. `r(files)` has all of them.
6. The files are written after everything was compared, and `append__report.dta` is written last. The output folder cannot be the folder of an export, under whatever name. `suso export get , versions()` tests before the first export that the output folder can be made and written. Files of an earlier run that are not part of this append are named and stay.

### Rows and variables

1. Rows stand in the order of the versions, oldest first, and inside a version as in the export. Every file has `questionnaire__version`.
2. Variables stand in the order of the newest version that has rows, then those that only older versions have. A variable that a version does not have is missing in its rows (`.` or empty text). Names that differ only in capitals are one variable, with the newest spelling.
3. The newest version that has the variable gives its label and its format.
4. A version without rows in a file changes nothing in that file: neither types nor labels nor variables. A variable that only such versions have is left out and named (note `variable`).

### Types

| Versions with answers have | Result |
| --- | --- |
| One type only | That type. The other versions have no answers, so nothing is converted (note). |
| Number and text | Text. A number is written so that it reads back as the same number; a code with an option text becomes that text; `.a` becomes `##N/A##` and `.` becomes empty text (check). |
| Date, and date and time | Date and time; a date alone is at midnight (check). |
| Another mix of dates and numbers | Text, dates as `2026-03-01` (check). |

Storage types only grow, so no number loses digits.

### Answer codes and value labels

Texts are compared without regard to capital letters, the number of spaces between words, the kind of quotation marks and dashes, and final marks (`. , ; : ! ?` and those of Arabic, Urdu, Hindi and Chinese). "Self-employed" and "Self employed" are different texts. A code without a text in the list of its own version is a plain number there.

1. A code is never recoded.
2. Interviews of several versions have the code, with different meanings: the label shows each meaning with its versions, newest first, for example `Mobile money [v2] / Other [v1]` or `Do not know [v2] / (no label) [v1]`. Check `answer codes`, with the number of these records.
3. Only one meaning has records: the label is that text. When these records are plain numbers, the code gets no label. Note `answer texts`.
4. One text has different codes in two versions, and both have records with it: the labels become `No [v2]` and `No [v1]`. Check `same answer, other code`, with the number of records that have these codes with this meaning.
5. A code is in the list of only some versions: note `answer options`.
6. A number question in one version and a question with answer categories in another: check `question type`. A version counts as a number when at least one of its answers has no option text. It counts as categorical when all its answers have one and its list has two or more ordinary codes; negative codes and codes such as 77, 88, 98, 99, 777, 888, 998 and 999 are special values. When the other version has only special values so far, the row is a note. Beside this check, a check `answer codes` still compares the versions that are not categorical with each other, and the option texts of those that are.

### Columns of multi-select questions

1. The label of a column is `question:option`. The question text is what the columns of a version share up to the last colon that can stand between the two: a colon before a space (`Loan: bank`, `Section 2: Who`), between two digits (`8:00`) or after a question number (`A1:`) is taken only when there is no other. When options have a colon themselves, the place is chosen at which the options agree best with those of one other version.
2. Another option in the same column, both with answers: the variable label keeps the newest option and ends with `[differs by version]`; a long question text is shortened for it. Check `option columns`. When only one version has answers in the column, the label shows its option (note).
3. The same option in another column, both with answers: check `same option, other column`.
4. An export cuts these labels at 80 characters. An option that is cut is equal to a longer one that begins with it; when it could be two different ones, it is not compared. When no option can be seen, it is not compared either. If the newest version has answers in such a column, its label stays or gets `[differs by version]`; it never gets the option of another version. The note `cut labels` names these questions.
5. Ranks in one version and only 0 and 1 in another: check `question type`. One column in one version and one column for each option in another, or a list of texts in one version and options in another: check `question type`; both forms stay.
6. The columns of a linked question hold the codes of the chosen items, and the export leaves their labels empty (read in the published source code of the export service, 25 December 2026). Labels with the question text alone are accepted too. Linked in one version and with fixed options in another: check `question type`.
7. The columns 0, 1, 2 ... of a combobox with several answers hold the codes of the answers. Codes are told from ranks by their values: the highest rank equals the number of chosen options. Codes in one version and one column for each option in another: check `question type`. A version whose few answers all look like ranks cannot be told apart.
8. A version with an open list takes no part in the comparison of the options; the other versions are still compared with each other.

### Rosters

1. Row identifiers that differ because a roster is nested in another way: check `roster identifiers`; all identifiers stay.
2. A question in another file than before: check `moved question`. When two or more rosters have the same questions and no version has these rosters together, one line names them and the number of common questions, because the roster may only have a new name. They stay separate files.
3. Rows whose `interview__id` is not in the main file of the same version: check `interviews`.
4. The same `interview__id` in the main files of two versions stops the command with r(459).

## Tests

The test files are not in this repository. All data are made up, and the server is a mock server on the same computer.

| What was tested | Result |
| --- | --- |
| Three small versions with every kind of change, returned results, refusals | 64 checks, 0 failed |
| One small case for each rule above, and a regression test for each corrected fault | 141 checks, 0 failed |
| `suso export get , versions()` against a local HTTPS server: which versions are asked for, failures in the middle, versions without a file, passwords, an incomplete list, refusals | 65 cases, 0 failed |
| Random questionnaires with 2 to 4 versions; every cell of the result is compared with its source by code that shares nothing with the append | 180 questionnaires, 0 differences |
| Random answer lists with up to 9 versions; the label of every code and the report rows with their record counts are compared with the source | 175 questionnaires, 0 differences |
| Random multi-select questions, with labels cut at 80 characters | 300 questionnaires, 0 differences |
| One question that changes at random between fixed options, a linked question, an open list, a combobox, a single-select question and no question | 420 questionnaires, 0 differences |
| Finished package, installed with `net install` in a new Stata: every cell of three appended versions recalculated from the exports with pandas; options that differ at character 79, 80 and 81 of a label; versions without rows; Stata stopped while it writes, then the same command again; exports unpacked by 1.8.0 | No failure |
| 147 test cases of the server commands, run with 1.8.0 and with 1.9.0 on the mock server: requests, return codes and printed text | Equal, apart from times |
| Speed: 3 versions with 100,000 interviews and 300,000 roster rows each; 3 versions with 20,000 interviews and 1,400 variables | about 10 and 20 seconds on the laptop of the tests |

## Limits

- No real export and no real server were used yet. Compare the counts by version with your Headquarters page before you rely on the result.
- The label of a question has the first 80 characters of its text. A change after them cannot be seen; for multi-select columns the option itself can be hidden.
- A question that means something else under the same name, type and text cannot be found by a program.
- Codes, ranks and columns are shown as different, not harmonised. That is a decision for the analysis.
- The size check of an extraction folder does not find files that were replaced by hand with others of exactly the same size.
- A multi-select question with one option and a long text such as `Section A:Please ...` (no space after the colon) can be reported as a changed option when only the question text changed.
- Milliseconds of a date and time are lost when the variable becomes text. The exports have whole seconds.
- Tested with StataNow 19.5 on Windows; an older Stata, macOS and Linux were not tested. Exports and ZIP files need Stata 17 or newer, or Stata 16 with a JDK 11 or newer.
