# suso project wiki

**[Open the interactive HTML wiki](index.html)** — light theme, search, clear navigation, and copyable examples. Download the repository and open the file in a browser; it works offline.

`suso` connects Stata to Survey Solutions and turns exported paradata into offline fieldwork quality reports. This wiki documents **v1.9.0** (`2026-12-25-VERSIONS`, Java backend `1.8.0`). New: [all versions of a questionnaire in one appended data set](Exports-and-Backups.md#append-several-versions-of-one-questionnaire).

**When you update from v1.7.43 or earlier:** type `discard` before `net install`, because the Java file changed ([details](Getting-Started.md)). Make old HTML reports again. Some results differ from v1.7.43: the v1.8.0 part of the [changelog](../CHANGELOG_LOCAL.md) lists the changes in numbers first, and the [methods note](../METHODS_v1.8.0.md) gives every rule. New for fieldwork: [back-checks](Reports-and-Data-QC.md#back-checks), a [comparison of interviewers](Reports-and-Data-QC.md#compare-interviewers) with their workload, and a [rule for long pauses](Reports-and-Data-QC.md#investigate-pauses-and-interview-time-anomalies). New server commands: [`graphql`](Command-Reference.md#raw-requests), [`whoami`](Command-Reference.md#top-level-commands-and-aliases), [`interview search`, `count` and `gps`](Command-Reference.md#interviews), [`calendar list`](Command-Reference.md#calendar), [`questionnaire items`](Command-Reference.md#questionnaires), [`assignment downsize` and `setstatus`](Command-Reference.md#assignments).

Use the command to manage assignments and interviews, retrieve questionnaires and exports, and analyse timing, removals and final-data quality. API workflows need a configured server and appropriate account permissions. Analysis of files already on disk works offline.

## Start here

| What you want to do | Read |
| --- | --- |
| Install suso and run your first command | [Getting started](Getting-Started.md) |
| Set credentials, questionnaire defaults, timeouts or a proxy | [Configuration](Configuration.md) |
| Look up an API action and its options | [Command reference](Command-Reference.md) |
| Download, extract or archive survey data | [Exports and backups](Exports-and-Backups.md) |
| Append several versions of a questionnaire | [Exports and backups](Exports-and-Backups.md#append-several-versions-of-one-questionnaire) |
| Calculate timing and flags or investigate removed answers | [Paradata analysis](Paradata-Analysis.md) |
| Build a report, run Data QC or use the combined suite | [Reports and Data QC](Reports-and-Data-QC.md) |
| Compare interviewers, or choose interviews to check again | [Reports and Data QC](Reports-and-Data-QC.md#back-checks) |
| Resolve a command, network, file or report problem | [Troubleshooting](Troubleshooting.md) |

## Two starting points

For an offline behaviour report, substitute the locations of your own export and output:

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata report, saving("C:/survey/behaviour.html") replace
```

For API work, first follow [installation and authentication](Getting-Started.md), then:

```stata
suso questionnaire list, all
return list
```

List commands replace the active Stata dataset. Save work before loading API results or paradata. Returned results in `r()` should be copied into locals before another command overwrites them.

## Explore an example

The checked-in [combined report preview](../examples/preview/paradata-example.html) and [interview history preview](../examples/preview/history-timing-example.html) use synthetic data. Open the HTML files in a browser to explore the controls. Their numbers are illustrative. [The offline example](../examples/README.md) makes its own pages from synthetic interviews in Stata.

## Validation status

**Version 1.9.0 has not been tested on a real server or with a real export.** All tests used made-up data and a mock server on the same computer, with StataNow 19.5 on Windows and Java 21. The ADO declares Stata 14.2 language mode and the JAR targets Java 11; other versions and systems were not tested. The rules, tests and limits of the new commands are in [APPEND_VERSIONS_QA.md](../APPEND_VERSIONS_QA.md).

Behaviour flags are screening signals for review, not proof of a problem with an interview or an interviewer.

## Documentation and source

Canonical references are [Stata help](../suso.sthlp), [the ADO](../suso.ado), [the methods note](../METHODS_v1.8.0.md) and [the changelog](../CHANGELOG_LOCAL.md).

The project is authored by Attique Ur Rehman and distributed under the [MIT license](../LICENSE). The primary wiki is the standalone [interactive HTML guide](index.html). These Markdown files retain the detailed text reference.
