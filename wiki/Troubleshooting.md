[Wiki home](Home.md)

# Troubleshooting

Start by identifying whether the failure concerns installation, an API call, a local file, or an analysis result. Keep the complete error message and the command that produced it. `return list` shows results after successful commands. After a failed server command, `r(http)` and `r(message)` hold the HTTP status and the server's text.

## Check the loaded command and backend

Run these commands in Stata:

```stata
which suso
suso version
suso doctor, strict
```

`which suso` identifies the ADO Stata finds. `suso version` reports the frontend version and expected backend. `suso doctor` locates the JAR, calls Java, reports the actual JVM and backend build, and checks compatibility. v1.9.0 expects backend `1.8.0`. Without `strict`, inspect `r(ok)`; `strict` returns error 459 when the check fails.

If the JAR is missing, install the matching `suso.ado`, `suso.sthlp`, and `suso.jar`. Only when there is no `suso.jar` on the adopath, select one yourself:

```stata
suso config, jar("C:/tools/suso/suso.jar")
```

**r(459) and a message about `suso.jar` or the backend** means mixed package files, a different copy earlier on the adopath, or an older JAR that Stata loaded before the update. suso sends nothing to the server in this case. Type `discard`, install again with `net install`, and run `suso doctor`: the line `running from` names the JAR that Stata uses, and doctor lists every copy when there is more than one. If `net install` says that `suso.jar` already exists, close Stata, open it again and install before you use suso. Configuration is session-local, so configure the new session again. See [Getting Started](Getting-Started.md).

## Credentials, HTTPS, and proxies

After installation checks pass, configure the intended server and workspace, then run:

```stata
suso config, show
suso ping, verbose
```

Use [Configuration](Configuration.md) for the supported options. `suso whoami` shows the account, its role and its workspaces, and explains HTTP 401 and 403. A successful environment check does not establish network access, valid API credentials, or permission to use a particular endpoint. A password that holds `$` or a backtick needs a backslash before that character when you type it in a command; the sign-in window of `suso login` does not. Check server/workspace spelling, authentication mode, account permissions, and the HTTP status in the message. A proxy's 407 response concerns proxy authentication; origin-server 401/403 responses concern API authentication or authorization.

For a TLS handshake error, first confirm that Stata uses the expected Java runtime and trust store. A corporate interception certificate must be trusted by that runtime; coordinate the correct CA configuration with the environment administrator. A certificate valid for another hostname still fails hostname verification. Using an IP address in place of the server's certificate hostname can therefore fail even with the CA installed.

The current backend's `insecure` option bypasses certificate-chain validation only. **Hostname verification remains active, and file downloads reject insecure mode.** The command does not silently downgrade HTTPS or disable JVM-wide hostname checks. Return to verified operation with:

```stata
suso config, noinsecure
```

Proxy host, port, username, and password are separate from API credentials. The backend preserves the API `Authorization` header while sending configured proxy credentials for the proxy connection. Basic authentication for an HTTPS CONNECT tunnel also depends on the JVM's tunneling policy; supplying `proxyuser()` and `proxypass()` does not override a policy that blocks it. Resolve the permitted proxy method with the administrator. Do not disable machine-wide security policy as a general troubleshooting step.

Normal remote requests require HTTPS. The backend's narrowly scoped unauthenticated literal-loopback HTTP exception is for local testing. It is not an HTTP alternative for a production server.

## Paths, quoting, and output files

Check Stata's working directory and the exact inputs before rerunning:

```stata
pwd
confirm file "C:/survey/paradata.tab"
confirm file "C:/survey/Questionnaire/Preview/English questionnaire.html"
```

Quote paths containing spaces. Forward slashes are convenient in Windows Stata commands. Use the questionnaire HTML and data files actually produced by the export; do not assume their names from a different survey. Relative paths resolve against Stata's working directory.

| Symptom | Next check |
| --- | --- |
| Error 4 | The data in memory have unsaved changes, and a list counts as unsaved data. Save it, or use `clear`. |
| Error 111 | A login that the server does not know, or a variable that is not in the file. Nothing was changed on the server. |
| Error 198 | Check syntax, required options, valid numeric ranges, and conflicting switches such as `meta nometa` or `insecure noinsecure`. In a batch run: the user or the password is missing. Set `SUSO_PASSWORD` before Stata starts. |
| Error 601 or a missing-input message | Check the resolved filename, extension, working directory, and configured JAR location. |
| Error 602 or output-conflict message | Use a new output filename, or add `replace` when replacing that output is intended. A back-check list that already holds results is not replaced by `replace`: choose another name, or write `backcheck("list.xlsx", overwrite)` to lose them. |
| Error 603 | The output folder does not exist, or the file is read-only or open in another program. The old file is kept. A page that was already finished is beside it as `<name>.new.html`. |
| Error 900 | The data file has more variables than Stata allows now. Run `set maxvar` with a larger number and repeat the command. |
| `Local file error:` | Something is wrong with a file or folder on your computer, such as a full disk, a missing folder or a file in use. It is not a problem of the network or the server. |
| Error 2000 | There is nothing to work on: no events, no interviewer answers, or no record selected. The data in memory stay. |
| Error 459 | Read the preceding diagnostic: this can report files that do not belong together, a failed API operation, a list that the server sent twice, incompatible saved timing data, events that are in the file twice, or a word in a back-check list that suso does not know. |
| Java/bridge error | Run `suso doctor, strict`; preserve the original Java diagnostic rather than treating every bridge return code as a file-path error. |

Use `guid()` with `qver()` for API questionnaire identities and `qx()` for local questionnaire HTML. Let suso build the questionnaire identity; a literal dollar sign in a Stata command can be read as a macro.

**A list is shorter than expected.** Without `all` or `limit(#)`, one page is loaded and a message says how many rows the server has. A questionnaire stored with `suso config` also narrows assignments, interviews and exports; `anyquestionnaire` lists all. `r(incomplete)` is 1 when rows were left out. Refer to [Command Reference](Command-Reference.md) for action-specific syntax.

## Export preparation, timeout, and recovery

Server preparation, file transfer, and local extraction are separate stages. The raw server progress field can reset between preparation stages; it is not a reliable overall download percentage. Polling displays status and elapsed time. `pollsecs()` and `jobtimeout()` use seconds, while configured connection/read timeouts use milliseconds. When a job fails, suso prints the reason given by the server and returns it in `r(error)`.

If the client stops waiting, the server job is **not cancelled**. Keep the JobId from the diagnostic and check that job before starting another export:

```stata
suso export status, id(12345) verbose
suso export download, id(12345) saving("C:/survey/recovered.zip")
```

Replace the example JobId and filename. A completed job with no export file can return `r(status) == "NoFile"`; inspect that outcome instead of assuming a ZIP was written. `jobtimeout()` is checked between API calls, while a call already in flight has its own read timeout. See [Exports and Backups](Exports-and-Backups.md).

If a ZIP was downloaded successfully, extract it locally instead of creating a new server job:

```stata
suso export extract, file("C:/survey/recovered.zip") unzipto("C:/survey/recovered")
```

Supply the archive password through the documented extraction option or configured `exportpw()` when required. Wrong/missing passwords and damaged archives fail verification. A ZIP encrypted with AES is not supported and the message says so. `export extract` does not contact the server or replace the dataset in memory.

If a correct password works in another ZIP application but fails in `suso`, use v1.7.40 or later for the repaired password forwarding and compatible ZipCrypto header checks. Update the ADO and JAR together and restart Stata. For a password typed directly, escape each literal dollar sign as `\$` and each literal opening backtick with a preceding backslash; Stata processes these before the command receives the password. For example, actual password `qa$QA_LITERAL` is entered as `unzipw("qa\$QA_LITERAL")`. Retry the saved ZIP with `export extract` rather than downloading again.

Downloads preserve prior files before successful replacement. Extraction validates the complete archive, retains the source ZIP, and preserves replaced files under `.suso-backups`. If the diagnostic reports a pending transaction or failed rollback, retain its lock, journal, staging, and backup material. Do not delete the marker merely to force another extraction. Numbered complete journal snapshots describe recovery state; an unfinished `.next` file is not a committed snapshot, and a malformed complete snapshot requires investigation. There is no automatic crash-recovery command.

To check the recorded files after a successful extraction, run from the package root:

```powershell
python tools/verify_download.py "C:/survey/recovered"
```

You can instead supply the per-run manifest returned in `r(manifest)`. A version-2 manifest covers that archive's recorded files, not every unrelated file in the shared destination. A passing integrity check does not prove that the server exported every intended interview.

## Cached analysis and apparently inconsistent reports

`timing` replaces events with an aggregated timing dataset. `flags` can reuse it and inherit omitted timing settings, but it cannot reconstruct events discarded by aggregation. If the error says `gapmins()`/`fastsecs()` differ, `allroles` needs a different scope, or the timing table comes from an older version, reload the original paradata and rebuild:

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata timing, by(interview) gapmins(30) fastsecs(2)
suso paradata flags
```

Changing review thresholds on a compatible timing table is different from changing how timing was derived. See [Paradata Analysis](Paradata-Analysis.md).

A report made with v1.7.43 or earlier can differ from a new one made from the same files. The [changelog](../CHANGELOG_LOCAL.md) lists the results that changed in v1.8.0 and why. Compare reports only when the same version made them.

**The list of interviewers is in another order than before.** It now follows the lower end of a 95 percent range, and interviewers with fewer than 10 interviews come last. *Order by: Flag share* on the page or `rank(share)` in `flags` gives the old order. `flags, by(interviewer)` and the page can show different counts, because the page uses more signals and every contributor.

**Too many interviews are under Investigate.** Every pause that a tablet recorded puts an interview there. Use `pausemins(30)` to count only pauses of 30 minutes or more, as Watch notes.

**"Not assessed" for faster than peers.** At least three named interviewers must have answered the same questions, and an interview needs 10 of them.

Before comparing report counts, compare their scopes: actor, interview status, period, selected variable/value, and search. Data QC's default HTML status scope is fieldwork done; command-level `status()` and an `if` qualifier may restrict the source sample further. A `check` or `suite if` qualifier is evaluated against `data()`. Suite Behaviour/Skips controls do not redefine the separately built Data QC sample, and not every filter applies to every panel; read the scope text displayed by the panel.

Use the same intended `misscodes()` policy across related outputs. An explicit list replaces the default numeric sentinel list. Unsupported questionnaire expressions remain unknown rather than becoming an assumed valid/invalid skip. When `check` warns that an interview appears more than once, its counts are records; use the main file with one row per interview. Missing metadata and untimed observations can therefore affect denominators without indicating a calculation failure. `litecap()` also changes available detail for large surveys. See [Reports and Data QC](Reports-and-Data-QC.md).

The history explorer needs the original local paradata file selected in the browser; the report does not upload that file. Reopen the report after regenerating it and select the intended file again when diagnosing stale results.

Source basis: [suso.ado](../suso.ado) diagnostics, request wrappers, export polling and cached timing checks; [Http.java](../src/org/worldbank/suso/Http.java); [Stata help](../suso.sthlp); and [ZIP transaction details](../tests/ZIP_TRANSACTION_VALIDATION.md).
