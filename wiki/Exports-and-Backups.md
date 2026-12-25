[Wiki home](Home.md)

# Exports and backups

This guide covers the public export and backup workflows in **suso 1.9.0**, based on [suso.ado](../suso.ado), [installed help](../suso.sthlp), and the local regression tests. Export downloads and extraction leave the active Stata dataset in place; `export list` replaces it with the job list. `backup` temporarily loads API lists and restores the starting dataset on its normal completion path.

## Choose a workflow

| Need | Command sequence |
| --- | --- |
| Retain control of a long-running server job | `export start`, save its job ID, then `export status` and `export download` |
| Start, wait, download, and optionally extract in one call | `export get` |
| Export every version of a questionnaire and append them | [`export get, versions()`](#append-several-versions-of-one-questionnaire) |
| Append exports of several versions that are already on your disk | `export append, files(...) appendto(...)` |
| Download an already completed job again | `export download, id(...) saving(...)` |
| Extract an existing ZIP without contacting the server | `export extract, file(...)` |
| Archive questionnaire documents, exports, and selected workspace lists | `backup, dir(...)` |
| Download and load paradata for analysis | `paradata get`; see [Paradata analysis](Paradata-Analysis.md) |

Online operations need the server, workspace, and credentials described in [Configuration](Configuration.md). Downloads require HTTPS with certificate and hostname verification. A configured `insecure` session cannot download files.

Export creation also needs an effective questionnaire GUID and a positive version. Supply both on the command or set session defaults:

```stata
* Illustrative values: replace the URL, workspace, and questionnaire identity.
suso config, server("https://example.invalid") workspace(examplews) ///
    guid("11111111-2222-4333-8444-555555555555") qver(1)
```

This example does not set credentials. Use your established configuration or interactive `suso login`; unattended jobs should configure credentials before starting. `qver(0)` uses an existing configured version, so it is not a way to clear a version default.

## Start a job and retain its ID

```stata
suso export start, type(STATA) istatus(All) meta
local jobid `"`r(jobid)'"'
display as text "Started export job `jobid'"
```

Capture `r(jobid)` immediately. A later r-class command, including a status request, can replace `r()`. A local macro survives subsequent commands in the same do-file scope; it is not saved across Stata sessions. Record the job ID in your own job log if you need to resume later.

`export start` requires `type()`. The types are `STATA`, `SPSS`, `Tabular`, `Binary`, `DDI`, `Paradata`, and `AudioAudit`, in any case; another value stops with r(198) before a request is sent. `Binary` holds pictures, audio answers and other files; the audio audit has its own type. Other options are:

| Option | Behavior |
| --- | --- |
| `guid(uuid)`, `qver(integer)` | Override configured questionnaire defaults. A positive effective version is required. |
| `istatus(value)` | Interview status filter; defaults to `All`. The other values are in the [command reference](Command-Reference.md#exports). |
| `from(value)`, `to(value)` | Keep interviews by the time of their last change, in UTC. The wrapper does not validate the date format. |
| `translation(uuid)` | Export labels in this translation of the questionnaire. |
| `meta` | Explicitly send `IncludeMeta=true`. |
| `nometa` | Explicitly send `IncludeMeta=false`. Conflicts with `meta`. |
| `paradatareduced` | Send `ParadataReduced=true`; relevant to a paradata export. |
| `verbose` | Print request diagnostics. |

With neither `meta` nor `nometa`, **`start` leaves `IncludeMeta` unspecified**. This differs from `get` and `backup`, which explicitly include metadata by default.

## Check completion, then download

```stata
suso export status, id(`jobid') verbose
local exportstatus `"`r(exportstatus)'"'
local hasfile = lower(strtrim(`"`r(hasexportfile)'"'))

if "`exportstatus'" == "Completed" & inlist("`hasfile'", "true", "1", "yes") {
    suso export download, id(`jobid') saving("survey.zip")
}
```

This is one status check, not a polling loop. The wrapper prints a readable `r(preparation_state)`:

| Server status | Interpretation |
| --- | --- |
| `Created` or `Queued` | Queued on the server. |
| `Running` | Preparing on the server. |
| `Fail` or `Failed` | Export failed. `r(error)` holds the reason given by the server. |
| `Canceled` or `Cancelled` | Export cancelled. |
| `Completed` with a true file flag | Ready for download. |
| `Completed` with a false file flag | Completed with no export file. |
| `Completed` without a recognized file flag | Completed; file availability is unknown. |

`r(progress)` is the server's raw preparation-stage value. It may reset between stages and is **not** overall completion or download progress. The status wrapper preserves its raw value; `verbose` only displays a percentage when the value is numeric and between 0 and 100. Use `ExportStatus`, not a progress threshold, to recognize completion. `r(eta)` holds the server's estimate while the job runs.

`export download` requires `id()` and `saving()`. Optional options are `replace`, `unzip`, `unzipw()`, `unzipto()`, and `verbose`. It requests the existing job's file without creating another job. An existing target requires `replace`:

```stata
suso export download, id(`jobid') saving("survey.zip") replace
return list
```

The command does not load the exported data into Stata. Use the downloaded format's normal import/open workflow after extraction, or use the dedicated paradata workflow when appropriate.

To inspect jobs, `suso export list, all` loads a job dataset. Filters are `type()`, `istatus()`, `guid()`, `qver()`, `estatus()`, and `hasfile`. Paging options are `all`, `limit()`, `offset()`, and `pagesize()`; `anyquestionnaire` ignores the questionnaire stored with `suso config`. See [Command reference](Command-Reference.md#pagination-shared-by-rest-list-actions). Save or preserve your current data before listing jobs.

## Use the one-shot workflow

```stata
suso export get, type(STATA) saving("survey.zip") ///
    istatus(All) pollsecs(10) jobtimeout(3600) ///
    unzipto("survey_data")
local outcome `"`r(status)'"'
local saved `"`r(saved)'"'
local manifest `"`r(manifest)'"'
```

`get` starts one job, polls it, downloads its archive, and extracts it when requested. Required options are `type()` and `saving()`, plus an effective questionnaire GUID and positive version. It accepts the same creation filters as `start`, and these workflow options:

| Option | Default and effect |
| --- | --- |
| `pollsecs(integer)` | 10 seconds; positive integer. The early polling delays are 1, 2, and 5 seconds, then this interval, each limited by the requested interval, 60 seconds, and the remaining preparation budget. |
| `jobtimeout(integer)` | 3,600 seconds; positive integer preparation/wait budget. Includes API time and is checked between calls. |
| `replace` | Permit replacement of an existing archive at `saving()`. Without it, an output conflict is rejected before starting a job. |
| `unzip` | Extract after download to the default destination. |
| `unzipto(path)` | Extract into this exact destination folder. Supplying it implies extraction. |
| `unzipw(value)` | Archive password for extraction; supplying a nonempty value implies extraction. |
| `meta`, `nometa` | Metadata is included by default. Use `nometa` to exclude it; both together are an error. |
| `paradatareduced` | Reduced paradata request. The public export spelling is `paradatareduced`, not `reduced`. |
| `verbose` | Request and status diagnostics. |

`get` allows up to three failed status checks in a row before it stops, and it makes the folder of `saving()` when it does not exist.

The preparation budget is separate from `conntimeout()` and `readtimeout()`. An in-flight request can continue until its transport deadline; `jobtimeout()` is not a hard wall-clock deadline covering preparation, download, and extraction together.

On a completed job with an explicit false file flag, `get` succeeds with `r(status)="NoFile"`, empty `r(saved)`, and `r(download_seconds)=0`. It does not create a ZIP or extract anything. This is a possible result of the selected type/filter, not a download failure.

On success with a file, `r(status)="Completed"`. `r(prepare_seconds)` measures preparation and status checking; `r(download_seconds)` measures transfer/verification; optional `r(unzip_seconds)` measures local extraction. These values are separate stages, not percentages.

## Append several versions of one questionnaire

When a questionnaire was changed during fieldwork, the server exports each version separately. `versions()` exports them and appends them in one step:

```stata
suso export get, type(STATA) versions(all) saving("C:/survey/hh.zip") clear
tabulate questionnaire__version
```

`versions(all)` takes every version on the server; `versions(2 4)` or `versions(2/5)` names them. The files are:

| File or folder | Content |
| --- | --- |
| `hh_v1.zip`, `hh_v2.zip`, ... | The archive of each version, unchanged |
| `hh_v1/`, `hh_v2/`, ... | Its extracted files |
| `hh_appended/` | One main file, one file for each roster and system file, with the rows of all versions. `appendto()` chooses another folder. |
| `hh_appended/append__report.dta` | Every difference between the versions, and what suso did |

Each appended file has the variable `questionnaire__version`. Without `clear` the data in memory stay as they are. `replace` allows the archives and appended files of an earlier run to be replaced. When a version has no interviews this time, its old archive stays, and the command names it. `versions()` works with `type(STATA)` only, and takes the place of `qver()`.

For archives that you already have, use `export append`. It needs no server:

```stata
suso export append, files("C:/survey/hh_1.zip" "C:/survey/hh_2.zip") versions(1 2) ///
    appendto("C:/survey/both") clear
```

`files()` takes ZIP files or folders with the extracted files. A ZIP file is unpacked into the folder with its name, beside it. Files there with the same names are replaced, and a copy is kept below `.suso-backups`. If you corrected files in that folder, give the folder and not the ZIP file.

The version of each comes from `export__info.json` in the export or from its name (`hh_2_STATA_All.zip`, `hh_v2.zip`); give `versions()` when neither says it. Numbers that contradict `export__info.json` stop the command. When suso extracted several archives into one folder, only the `.dta` files of the last one are used, and the others are named.

### What happens when versions differ

Stata's own `append` keeps the first value label it meets, so a code that changed its meaning is silently shown with the wrong text. suso compares the versions first, with these rules:

| Difference | Result | In the report |
| --- | --- | --- |
| A question is only in some versions | Kept; missing (or empty text) for the other versions | note |
| Only versions without rows in the file have the question | Left out: nobody has answered it yet | note |
| A code has another meaning, and interviews of both versions use it | The code stays; the value label shows both meanings: `Mobile money [v2] / Other [v1]` | **check** |
| A code has another text, but only one of the versions has answers with it | The label has the text of that version. A plain number stays a number: it never takes the option text of another version. | note |
| The same answer has another code, and interviews of both versions have it | Codes stay; the labels become `No [v2]` and `No [v1]` | **check** |
| The same, but only one of the versions has the answer | Codes and labels stay | note |
| Number in one version, text in another | Text in all versions; codes become option texts, unanswered is `##N/A##` | **check** |
| The same, but only one of the versions has answers | The type of that version | note |
| Date in one version, date and time in another | Date and time; a date alone is at midnight | **check** |
| Number in one version, answer categories in another | Values stay | **check** |
| Number in one version, and so far only special values such as -9 or 88 "Refused" in another | Values stay | note |
| Another option behind a column of a multi-select question, and both versions have answers in it | Values stay; the variable label ends with `[differs by version]` | **check** |
| The same, but only one of the versions has answers in the column | The variable label shows the option of that version | note |
| The same option in another column | Values stay | **check** |
| Ordered in one version, unordered in another | Values stay (ranks, or 0 and 1) | **check** |
| Single-select or a list of texts in one version, multi-select in another | Both forms stay | **check** |
| Linked multi-select question in one version, fixed options in another | Values stay | **check** |
| Combobox with several answers in one version (its columns hold the codes), one column for each option in another | Values stay | **check** |
| A question moved to another roster or to the main file | It stays in both files | **check** |
| A roster has another name but the same questions | Both files stay, with one line for the roster. If it was only renamed, give its `__id` the same name and append the two files. | **check** |
| A roster has rows of interviews that the main file of its version does not have | The rows stay; the file is probably from another version | **check** |
| A roster is nested in another way | All row identifiers stay | **check** |
| Question text, option list, main file name, a file only in some versions | The newest version names it | note |

Texts that differ only in capital letters, in the number of spaces between words, in the kind of quotation marks or dashes, or in final marks such as `.`, `:` or `?` count as equal. "Self-employed" and "Self employed" are different texts. Files are matched by name; the main file is recognised by its content, because its name can change. The newest version that has rows in a file decides its order, labels and formats, and rows stand in the order of the versions.

The same `interview__id` in two versions stops the command with r(459) and nothing is written, because these interviews would count twice.

Read the rows marked `check` before you analyse the data:

```stata
use "C:/survey/hh_appended/append__report.dta", clear
list file variable versions detail action if level=="check"
```

**Limits.** The appending of versions was tested with made-up exports and a mock server, not yet with a real export or on a real server. The export holds only the first 80 characters of a question text, and of the text with the option for a multi-select column. A change after that cannot be seen: the note `cut labels` names the multi-select questions where this can happen. Neither can suso see a question that means something else under the same name, type and text. The [record of this version](../APPEND_VERSIONS_QA.md) has the exact rules and the tests.

## Extract an archive locally

```stata
suso export extract, file("survey.zip") unzipto("survey_data")
local extracted `"`r(unzipdir)'"'
local manifest `"`r(manifest)'"'
return list
```

`extract` requires only `file()`. Its only optional public options are `unzipto()` and `unzipw()`. It makes no API request, needs no server login, retains the original archive, and does not change the active dataset. Missing archives produce error 601.

Relative paths are resolved against Stata's working directory, shown by `pwd`. Without `unzipto()`, extraction uses the archive path with its final extension removed. Use an explicit destination to make your intended folder clear.

For an encrypted archive, pass its password in `unzipw()` or set the session default with `suso config, exportpw(...)`. An omitted `unzipw()` uses that configured default. The extractor supports the traditional ZIP encryption that Survey Solutions uses. A ZIP encrypted with AES is refused with a clear message. Avoid embedding passwords in shared do-files or logs.

**Special characters in a password.** Stata reads the command line first and replaces `$name` and backticks before suso sees them. Type a backslash before each dollar sign and each opening backtick: the password `qa$QA_LITERAL` is given as `unzipw("qa\$QA_LITERAL")`. Do the same in `exportpw()`. Without the backslash the wrong password is used, and extraction usually fails with r(679). The characters `#` and `\*` need nothing.

Bare `unzip` is the extraction switch, while `unzip(...)` is accepted as an abbreviation of **`unzipto(...)`** and supplies a destination, not a password. Use the full `unzipto()` spelling for clarity.

There is no `replace` option on `export extract`. For `get`/`download`, `replace` controls the ZIP download target; it does **not** control replacement of matching files during extraction. Extraction installs archive files into the chosen folder, keeps unrelated files, and saves replaced files in a recovery backup. Choose a fresh destination when you want to keep existing extracted files separate.

## File integrity and overwrite behavior

The implementation in [Http.java](../src/org/worldbank/suso/Http.java) and [TransferFiles.java](../src/org/worldbank/suso/TransferFiles.java) checks the transfer before publishing the final archive:

- It downloads to a temporary sibling file, requires HTTP 200 and a nonempty body, checks a supplied content length, and calculates SHA-256. ZIP downloads undergo ZIP validation.
- Replacing an existing archive requires an atomic filesystem move. It retains an independent previous copy and returns its path in `r(backup)`. For a new destination, the implementation may use a regular move if an atomic move is unavailable. A failed transfer does not replace the target with a partial archive.
- Downloads require verified HTTPS. Redirects cannot downgrade to HTTP, and origin authorization is removed on a change of origin.
- Retriable GET responses are limited to HTTP 429, 502, 503, and 504, with at most two retries. Eligible `Retry-After` values and the request deadline further limit retries. Write requests are not automatically repeated.

The extraction backend ([Zip.java](../src/org/worldbank/suso/Zip.java), [ZipPublisher.java](../src/org/worldbank/suso/ZipPublisher.java)) stages and verifies archive contents before publication. It checks sizes/CRCs, rejects unsafe paths and unsupported filesystem entries, and records file hashes. Matching destination files are backed up under `.suso-backups`; `r(unzip_backup)` identifies recovery material when present. The original ZIP remains available.

Installation is atomic per file, with rollback on handled failure; it is not one atomic replacement of the entire destination folder. An interrupted operation or failed rollback can leave recovery material and a marker that blocks further extraction. Follow the reported recovery location and diagnose the incomplete operation before retrying. Do not treat removal of a recovery marker as a repair.

Each successful extraction writes a run-specific manifest under `.suso-manifests` and updates `.suso-manifest.json` as the latest manifest. Save `r(manifest)` if several archives share one destination. From the project directory, an optional local integrity check is:

```text
python tools/verify_download.py "C:/survey/survey_data"
```

You can instead pass the exact path captured from `r(manifest)`. The [verification tool](../tools/verify_download.py) checks the recorded files' sizes and SHA-256 values. Current manifests cover that archive's files, so unrelated files in a shared destination do not cause a failure. This checks local integrity against the manifest; it does not authenticate the manifest or prove that the server exported every survey record.

## Back up the configured workspace

```stata
suso backup, dir("C:/survey/archive") types("STATA Paradata") ///
    istatus(All) pollsecs(10) jobtimeout(3600)
local complete = r(complete)
local failed = r(failed)
local runfolder `"`r(dir)'"'
display as text "Backup folder: `runfolder'; complete=`complete'; failed=`failed'"
```

The only required command option is `dir()`, and server/workspace configuration must already exist. The command allocates a fresh run folder *inside* that root; existing runs remain in place. A typical layout is:

```text
archive/
  suso_backup_YYYYMMDD-HHMMSS/
    backup_status.txt
    questionnaires/
      questionnaires_list.dta
      <title>_<guid>_v<version>_document.json
    exports/
      <title>_<guid>_v<version>_STATA.zip
      <title>_<guid>_v<version>_Paradata.zip
    workspace/
      assignments.dta
      supervisors.dta
      assignments_archived.dta   (option archived)
      interviewers.dta           (option interviewers)
```

The title portion is sanitized/truncated; the GUID and version distinguish questionnaire versions. Same-second run-folder collisions receive a numeric suffix. The command rejects a file as `dir()`, a bare filesystem root, and `.`/`..`; use a named folder with an existing writable parent. It does not redirect a conflicting destination into a sibling folder.

| Backup option | Behavior |
| --- | --- |
| `types("STATA Paradata")` | Export types separated by spaces or commas, checked before the folder is made. Defaults to `STATA`. Each questionnaire version is exported once per requested type. |
| `istatus(value)` | Export interview-status filter; defaults to `All`. |
| `nometa` | Exclude export metadata. Metadata is included by default. There is no separate public `meta` backup option. |
| `pollsecs(integer)` | Passed to each export's polling workflow; default 10. |
| `jobtimeout(integer)` | Passed to each export's preparation workflow; default 3,600. Applies per export, not to the total backup run. |
| `noexports` | Skip export jobs/downloads. |
| `noquestionnaires` | Skip questionnaire **documents**. The questionnaire list is still fetched and saved. |
| `noworkspace` | Skip assignment and supervisor snapshots. |
| `archived` | Also save the archived assignments. |
| `interviewers` | Also save the interviewers, with their supervisor. Needs one request or more per supervisor. |
| `verbose` | Pass diagnostics to the per-export workflow. |

The questionnaire list is fetched even when all three skip switches are supplied. Its successful snapshot is always saved as `questionnaires/questionnaires_list.dta`. If that list fails, questionnaire documents and exports are skipped, and one failure is counted. The run still attempts workspace snapshots unless `noworkspace` is present.

Backup keeps downloaded archives as ZIPs; it does not extract them. It accepts no `guid()`, `qver()`, `from()`, `to()`, `paradatareduced`, `unzip`, `unzipto()`, or `replace` option. Use the individual export workflow for those choices, or extract selected backup ZIPs afterward.

### Scope and completion

This is a local archive of the implemented operations, not a complete server image or a restore workflow. It does not archive every possible workspace resource, such as maps, all user records, or every setting. Multiple requests also do not guarantee a single point-in-time server snapshot.

The questionnaire, assignment, supervisor and interviewer lists stop at `maxrows()` (see [Configuration](Configuration.md)). When one was cut, the command and `backup_status.txt` say `LIMITED` and name the list. The assignments of all questionnaires are saved, whatever questionnaire is stored with `suso config`. Archived assignments and interviewers are saved only when asked for.

`backup_status.txt` begins as `INCOMPLETE`. On normal completion it becomes `COMPLETE` when no captured operation failed, otherwise `PARTIAL`. These words describe the requested operations, not proof of a full-server backup.

| Result | Meaning |
| --- | --- |
| `r(ok)` | Number of exports successfully saved; not the total number of backup artifacts. |
| `r(skipped)` | Number of export jobs completed with no file. Skip switches do not increment this counter. |
| `r(failed)` | Number of captured failed operations, including document/list/export failures. It is not a count of every absent artifact. |
| `r(complete)` | 1 when the captured failure count is zero; otherwise 0. |
| `r(scope)` | Which lists were cut by `maxrows()`; empty when none was. |
| `r(root)` | Requested backup root after path normalization. |
| `r(dir)` | Fresh run folder actually used. |

Captured API failures can yield Stata return code 0 with `r(complete)=0`: inspect the completeness result and status file. An uncaptured filesystem error or interruption can terminate earlier and leave `INCOMPLETE`. Treat a nonzero return code as failure even if some files were saved. On the normal completion path, the original Stata dataset is restored.

## Recover from failures

| Situation | Next step |
| --- | --- |
| Existing download target, error 602 | Choose a new `saving()` path, or deliberately use `replace`. `get` rejects this conflict before creating an export. |
| Preparation timeout or status-request error | Keep the printed job ID. Check that existing job with `export status`; the command did not cancel it. |
| Server reports failed/cancelled | Read `r(error)` or the printed reason before starting another job. The one-shot workflow returns error 459. |
| Job completed with no file | Review the export type and filters. `get` returns `NoFile` without treating it as an error. |
| Completed job's download failed | Fix authentication, TLS, permissions, destination, or transport problems, then retry `export download` for the same ID. Avoid starting another job solely to retry its download. |
| Wrong ZIP password or extraction problem | Keep the downloaded archive and use `export extract` after resolving the problem. Re-downloading is not required merely to retry extraction. |
| Extraction reports recovery material | Inspect the indicated files/marker and recover the interrupted operation before retrying in that folder. |
| Backup returns partial/incomplete | Inspect its status file and logged failures. Retain successful artifacts and rerun selected operations, or start a new backup run. |

`export cancel, id(...) confirm` deliberately cancels/deletes a server export job and is audited. Neither a local polling timeout nor a local download error automatically issues cancellation. The client does not promise that a server will retain old jobs indefinitely.

## Not supported

Letting the server write an export to cloud storage is not supported. Download the file and copy it. The format of geography answers (WKT by default from server 26.04) is a setting of the workspace; it cannot be chosen in an export request. From server 26.09 a `|` in exported text is escaped by the server.

## Stored results

Capture results immediately after success, before another r-class command. Server object fields are generally local macros; wrapper-added counts/times are numeric scalars.

| Command | Relevant returned values |
| --- | --- |
| `export start` | Available server fields, including local `r(jobid)` and `r(exportstatus)` when supplied; `r(http)`. |
| `export status` | Server fields such as `r(exportstatus)`, `r(hasexportfile)`, and raw `r(progress)`; local `r(preparation_state)`; `r(http)`. A standalone public status call does not add elapsed preparation time. |
| `export download` | Local `r(saved)`, `r(sha256)`, `r(backup)`; numeric `r(bytes)`, `r(elapsed_seconds)`, `r(attempts)`, `r(download_seconds)`; `r(http)`. |
| `export get` with a file | Download results plus numeric `r(jobid)`, local `r(status)`, and numeric `r(prepare_seconds)`. |
| `export get` with no file | Numeric `r(jobid)`, `r(prepare_seconds)`, `r(download_seconds)=0`; local `r(status)="NoFile"` and empty `r(saved)`. No download/extraction metadata is promised on this branch. |
| `get`/`download` with extraction | Additionally local `r(unzipdir)`, `r(manifest)`, `r(unzip_backup)`; numeric `r(unzipped)`, `r(unzip_bytes)`, `r(unzip_seconds)`. |
| `export extract` | The same extraction values, plus numeric `r(nfiles)` and local `r(archive)` containing the supplied archive path. |
| `export append`, and `export get` with `versions()` | Local `r(main)` (the appended main file), `r(dir)`, `r(files)`, `r(report)`, `r(versions)`, `r(empty)` (versions without interviews); numeric `r(n_versions)`, `r(n_files)`, `r(n_interviews)`, `r(n_conflicts)` (rows marked check), `r(n_notes)`. |
| `export get` with `versions()`, in addition | Local `r(status)`, `r(archives)`, and `r(nofile)` (versions left out because nothing matched). |
| `backup` | The counts and paths defined in [Scope and completion](#scope-and-completion). |

`r(backup)` refers to the prior **downloaded file**; `r(unzip_backup)` refers to **extraction replacement/recovery files**. An empty backup path means that operation did not report a previous-file backup. Downloaded/extracted output paths are resolved paths; the backup wrapper's root/run paths may retain a relative form when `dir()` was relative.

For supporting checks, see the [download workflow smoke test](../tests/download_flow_smoke.do) and the [folder workflow smoke test](../tests/folder_flow_smoke.do). For diagnosis beyond this workflow, use [Troubleshooting](Troubleshooting.md).
