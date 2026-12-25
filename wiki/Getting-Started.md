[Wiki home](Home.md)

# Getting started

## Install

The project contains `suso.ado`, `suso.sthlp` and `suso.jar`, with matching copies in `install/`. Use all three files from the same build. This package is v1.8.0. To install it from GitHub:

```stata
discard
net install suso, from("https://raw.githubusercontent.com/arehman10/survey_solutions_api/main/install") replace
```

To try a downloaded copy, start a fresh Stata session and set its working directory to the extracted `survey_solutions_api-main` folder. Without replacing an installed package, type:

```stata
adopath ++ "./install"
which suso
suso version
suso doctor, strict
help suso
```

`which suso` should identify `install/suso.ado` in this folder. `suso doctor, strict` should succeed and report ADO `1.8.0-FULLREVIEW` and backend `1.8.0`. Stata 17 and newer bring the Java that suso needs (11 or newer). In Stata 16, install a JDK 11 or newer and type `java set home "<its folder>"`. In Stata 14.2 and 15 only paradata commands on a `.tab` file work, without `qx()`. A successful diagnostic checks the local environment; it does not contact the survey server.

For a persistent Stata installation, edit the example path to the local `install` directory:

```stata
discard
net install suso, from("C:/path/to/survey_solutions_api-main/install") replace
```

**Type `discard` before `net install`, or install right after opening Stata.** Stata holds on to a `suso.jar` that it has used, and Windows then does not let the file be replaced. If `net install` still says that `suso.jar` already exists, close Stata, open it and install before any other suso command. If the two files do not belong together, suso stops with r(459) and sends nothing to the server.

`suso.jar` must be next to `suso.ado`, or in another folder on the adopath. Only when there is none on the adopath, name it yourself:

```stata
suso config, jar("C:/path/to/survey_solutions_api-main/install/suso.jar")
suso doctor, strict
```

A `suso.jar` on the adopath is used before the one in `jar()`. The line `running from` of `suso doctor` shows the file that Stata really uses.

See [troubleshooting](Troubleshooting.md) if Stata finds a different copy or reports a build mismatch.

## First offline workflow

Stata's `help suso` starts with basic data downloading, then covers exports and offline paradata work. Its quick start includes connection setup, questionnaire selection, ZIP extraction and opening the main dataset.

API credentials are unnecessary for files already on disk. Substitute your own file paths:

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata report, saving("C:/survey/behaviour.html") replace
```

Open `behaviour.html` in a browser. The report contains its analysis payload and works offline. Its raw-history explorer separately asks you to select the paradata file locally.

To try the commands without any survey, start Stata in the package folder and run the [offline example](../examples/README.md) with 18 synthetic interviews:

```stata
do examples/example.do
```

With the questionnaire HTML and one-row-per-interview main Stata export, create a combined suite:

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata suite, qx("C:/survey/questionnaire.html") ///
    data("C:/survey/main.dta") ///
    saving("C:/survey/qc-suite.html") replace
```

The suite presents Behaviour, Skips & removals and Data QC. The [report guide](Reports-and-Data-QC.md) explains their distinct scopes and filters, how interviewers are compared, and how to make a list for [back-checks](Reports-and-Data-QC.md#back-checks). The command does not email, upload or publish these HTML files.

## First API workflow

Use the server URL, workspace short name and API account provided for your survey. The hostname below is deliberately non-resolving; replace it before connecting.

```stata
suso config, server("https://survey.example.invalid") ///
    workspace("primary") user("API_USER")
suso config, show
```

For Basic authentication, the command reads the `SUSO_PASSWORD` environment variable when available. Set that in the environment before launching Stata, or use the masked prompt in an interactive session:

```stata
suso login
suso ping
suso whoami
```

The prompt collects credentials; `suso ping` actually checks a server request. `suso whoami` shows the account, its role and its workspaces, and says when the account is not an API user or is not assigned to the configured workspace. Batch runs have no window: without a user and password a request stops with r(198), so set `SUSO_PASSWORD` before Stata starts. See [configuration](Configuration.md) for bearer tokens and explicit settings.

Save any active dataset before a list call. Then inspect the first page:

```stata
suso assignment list
return list
```

Add `all` for every page, subject to the configured `maxrows()` limit, or `limit(#)` for a number of rows:

```stata
suso assignment list, all
save "C:/survey/assignments.dta", replace
```

The rows of a list count as unsaved data. Loading another file afterwards needs `use ..., clear`.

For interviews, start with the counts by status, then search:

```stata
suso interview count
suso interview search, status(Completed) updatedfrom(2026-12-01)
```

Use [the command reference](Command-Reference.md) for filters and other actions, or [exports and backups](Exports-and-Backups.md) for bulk downloads.

## Stata conventions used in the wiki

| Convention | Meaning |
| --- | --- |
| `suso noun verb, options` | Standard command form; utilities such as `config` and `doctor` omit the verb |
| `///` | Continue a command on the next line in a do-file |
| `file("C:/survey/paradata.tab")` | Example input path; substitute a file that exists |
| `saving("...") replace` | Allow replacement of the named output; omit `replace` when you want an existing output to stop the operation |
| `return list` | Inspect command results in `r()` before another command changes them |

Quote paths containing spaces. Ordinary relative file paths resolve from Stata's working directory; inspect it with `pwd`. Use canonical, fully spelled option names when writing shared do-files.

## Find help from Stata

```stata
suso examples
suso endpoints
help suso
suso about
```

The [source help file](../suso.sthlp) and [installation note](../install/INSTALL.md) are in this repository. The [wiki command reference](Command-Reference.md) adds action-specific explanations and links to complete workflows.
