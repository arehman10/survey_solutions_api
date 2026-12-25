# suso — Survey Solutions REST API client for Stata

**The World Bank · DEC · Enterprise Surveys**

**Documentation:** [User guide](wiki/Home.md) · [Command reference](wiki/Command-Reference.md) · [Getting started](wiki/Getting-Started.md)

Download the repository and open `wiki/index.html` in a browser for the light-theme, offline guide with search, navigation, and copyable Stata examples.

This package is **v1.9.0** (build `2026-12-25-VERSIONS`, Java backend **1.8.0**). New: suso exports all versions of a
questionnaire and [appends them](wiki/Exports-and-Backups.md#append-several-versions-of-one-questionnaire), with a report of
what differs. No result of an existing command changed since v1.8.0, which was a full review of every command. Three things matter most when you
update from v1.7.43 or earlier:

- **Some results change.** Interviewers are compared with a 95 percent range and a test instead of the plain
  share, so the interviewer table has a new order. Clock corrections, pauses that the software added later,
  removals made by the software, unfinished interviews and web interviews are treated differently in the paradata
  checks. `suso paradata check` evaluates many more questions, and questions inside several groups or rosters have
  all their conditions. The v1.8.0 part of the [changelog](CHANGELOG_LOCAL.md) starts with what changes and for whom; the
  [methods note](METHODS_v1.8.0.md) gives the exact rules.
- **The Java file changed.** Type `discard` before `net install`, because Stata holds on to a `suso.jar` that it has
  used. If the old file is still there, suso stops with r(459) before anything is sent and says what to do.
- **Old HTML reports stay as they are.** Make them again to get the new checks and page features.

New for fieldwork: a list of interviews to [check again by phone or visit](wiki/Reports-and-Data-QC.md#back-checks), a fair
[comparison of interviewers](wiki/Reports-and-Data-QC.md#compare-interviewers) with their workload, and `pausemins()` to count only long pauses.

**Version 1.9.0 has not been tested on a real server or with a real export.** All tests used made-up data and local mock
servers, so check a few results that you know before you rely on it. What was tested for the new part, and its limits, is in
[APPEND_VERSIONS_QA.md](APPEND_VERSIONS_QA.md).

`suso` is a safety-first Stata command that wraps the World Bank **Survey Solutions**
REST API. A small Java backend (`suso.jar`) performs the authenticated HTTPS calls
(every verb, including `PATCH`/`DELETE`), list endpoints load **directly into a Stata
dataset**, and destructive operations are guarded at two independent layers.

---

## What you get

```
install/      The files to install: suso.ado, suso.sthlp, suso.jar, suso.pkg, stata.toc
suso.ado      Stata frontend (commands, options, safety, pagination)
suso.sthlp    Stata help file       (help suso)
suso.jar      Java backend          (HTTP + JSON, no dependencies)
src/          Complete Java source  (including HTTP, ZIP and file publication)
build.sh      Rebuild the jar       (macOS / Linux)
build.bat     Rebuild the jar       (Windows)
examples/     Offline example with synthetic interviews (no server, no password)
wiki/         User guide; open wiki/index.html
tests/        Test suites; see tests/README.md
```

## Requirements

- **Stata 17 or newer** for everything. It brings its own Java 11 or newer, which the server commands, `.zip`
  archives and `qx()` need. In Stata 16, install a JDK 11 or newer and type `java set home "<its folder>"`. In
  Stata 14.2 and 15 only paradata commands on a `.tab` file work, without `qx()`. This follows the Stata manuals.
  Verify with `suso doctor` (it prints the JVM version and flags anything older).
  Java 11+ is required because Survey Solutions uses `PATCH` extensively
  (approve / reject / assign / archive / change-quantity / audio / criticality).
  Only StataNow 19.5 on Windows was available for testing.
- `suso.jar` next to `suso.ado` on the adopath. `net install` puts it there.

## Install

Straight from GitHub inside Stata:

```stata
discard
net install suso, from("https://raw.githubusercontent.com/arehman10/survey_solutions_api/main/install") replace
```

`discard` makes Stata let go of the old `suso.jar`. If `net install` still says that `suso.jar` already exists, close
Stata, open it and install before any other suso command. Then check that both files belong together:

```stata
which suso
suso doctor, strict      // ADO 1.9.0-VERSIONS, backend 1.8.0
```

If you downloaded this repository, `net install` also works with the `install` folder on your computer:

```stata
net install suso, from("C:/path/to/survey_solutions_api/install") replace
```

To install by hand, copy `suso.ado`, `suso.sthlp` and `suso.jar` to the `s` subfolder of your `PLUS` folder or to
your `PERSONAL` folder (`display c(sysdir_plus)`, `display c(sysdir_personal)`). Keep the three files together, and
delete an older `suso.jar` in the `jar` subfolder of `PLUS` first; `net install` puts it there.
More detail, including uninstalling, is in [install/INSTALL.md](install/INSTALL.md).

Connect once per Stata session:

```stata
suso config , server("https://<your-server>") workspace(<workspace>) user(<api-user>)
suso login           // asks for the password without showing it
suso ping            // connectivity + auth check
suso whoami          // the account, its role and its workspaces
```

Instead of typing the password you can set the `SUSO_PASSWORD` environment variable before
starting Stata, so it never enters your command history. A batch run needs this, because it has no window
for a password: without it the first request stops with r(198). Configuration is held in this Stata
session only and is **never written to disk**. Survey Solutions' convention is to create an
**API user** account and use Basic auth (the default; `auth(bearer) token()` is also supported).

## Quick start

These commands need a server. Replace the parts in `<...>`.

```stata
suso config , guid(<questionnaire-guid>) qver(<version>)   // set the questionnaire once
suso assignment list , all                       // -> dataset of assignments
suso interview list   , status(Completed) all    // -> dataset of interviews
suso interview search , status(Completed) updatedfrom(2026-12-01)   // faster, more filters
suso interview count                             // interviews by status; keeps your data
suso export get , type(STATA) saving("survey.zip") unzipto("data") replace   // start, wait, download, extract
suso interview reject , id(<uuid>) comment("Please check the GPS point again")
```

When the questionnaire has several versions, one command exports and appends them:

```stata
suso export get , type(STATA) versions(all) saving("hh.zip") clear                  // hh_appended/ has the files and a report
suso export append , files("hh_v1.zip" "hh_v2.zip") appendto("both") clear          // the same with archives you already have
```

An export can also be run in steps. Keep the job number in a local, because the next command replaces `r()`:

```stata
suso export start , type(STATA) istatus(ApprovedBySupervisor)
local job = r(jobid)
suso export status   , id(`job')                 // repeat until the status is Completed
suso export download , id(`job') saving("survey.zip") replace
```

List commands replace the current dataset and return `r(nobs)`, `r(nvars)`, `r(incomplete)` and (when the
server reports it) `r(totalcount)`. The rows count as unsaved data: a later `use` needs `clear`. ISO-8601 date
columns are converted to Stata `%tc` in UTC. Single-object commands put the fields into `r()` (e.g. `r(jobid)`,
`r(exportstatus)`, `r(canbedeleted)`). Server commands return `r(http)`, also after a failure, together with the
server's text in `r(message)`.

A list without `all` or `limit(#)` is one page. `limit(#)` reads as many pages as it needs.

## Paradata analysis (timing + behaviour QC)

`suso paradata` turns the Survey Solutions event log into information about fieldwork quality. Get the events
from the server with `suso paradata get`, or load an export you already have with `suso paradata load`.

This example runs as it is, without a server. Start Stata in the package folder; the files in
`examples/synthetic/` are made up.

```stata
adopath ++ "./install"
import delimited using "examples/synthetic/final-data.csv", clear
save "final-data.dta", replace                    // the main export, one row per interview

suso paradata load , file("examples/synthetic/paradata.tab")
save "events.dta", replace                        // keep the events: most commands below replace them

* All pages in one HTML file. The events stay in memory.
suso paradata suite , qx("examples/synthetic/questionnaire.html") data("final-data.dta") ///
    misscodes(-9) saving("qc_suite.html") replace

* Flags: one row per interview, and a table of interviewers.
suso paradata flags , saving("flags.dta") replace

* One row per interviewer: share of flagged interviews with its range, test and workload.
use "events.dta", clear
suso paradata flags , by(interviewer)

* The slowest questions first.
use "events.dta", clear
suso paradata timing , by(question)

* Which answers were removed, near which other answer, and what the final data say.
use "events.dta", clear
suso paradata skips , qx("examples/synthetic/questionnaire.html") data("final-data.dta") ///
    misscodes(-9) html("skips.html") messages("messages.txt") replace

* The behaviour report, and a list of interviews to check again by phone or visit.
use "events.dta", clear
suso paradata report , qx("examples/synthetic/questionnaire.html") saving("report.html") ///
    backcheck("backcheck.xlsx") top(10) random(5) seed(20261224) replace

* The final data against the questionnaire. No paradata needed.
suso paradata check if region==1 , qx("examples/synthetic/questionnaire.html") data("final-data.dta") ///
    misscodes(-9) filters(has_employees) html("data_qc.html") replace
```

`timing`, `flags`, `skips` and `report` replace the events in memory, so save them first and load them again
before the next command. `suite` leaves the events. `check` reads `data()` and needs no events, but it also puts
its own table in memory.
When the back-checks are done, `suso paradata backcheck , file("backcheck.xlsx")` counts what they found.

With your own files, `qx()` is the questionnaire preview saved as HTML from Designer, and `data()` is the main
export with one row per interview. If your survey uses special numeric missing codes, give the same
`misscodes()` list everywhere. An explicit list replaces the default (`-999999999`).

`timing` gives one row per interview, question, interviewer, assignment or language: active time (gaps above
`gapmins(30)` minutes and time between Paused and Resumed do not count), work sessions, median and 90th
percentile seconds per answer, the share of answers faster than `fastsecs(2)`, the share of answers between
22:00 and 05:59 device-local time, and answers removed by the interviewer. Work by supervisors and
headquarters is left out of timing when the `role` column identifies interviewers.

`flags` raises six screening flags per interview: **S** sustained speeding, **B** answer bursts, **T** too short,
**N** night work, **C** answer churn, **Z** duration outlier among completed interviews. The report adds reading
speed, a comparison with colleagues on the same questions, working backwards, GPS checks and more. Flags are signals for review, not proof of a problem with an
interview or an interviewer. Most cut-offs are conventions of this package; the
[methods note](METHODS_v1.8.0.md) says which.

`skips` looks at removed answers. Survey Solutions removes answers when another answer switches their questions
off, so a removal is normal. The command lists each run of removals, names the nearest or linked answer, and
compares with the final data whether the questions should be blank.

## Safety design (destructive operations)

Defense in depth — the Stata layer requires explicit opt-in, and the Java backend
independently refuses any destructive request unless the Stata layer set its internal
allow-flag. A bug on either side cannot silently destroy data.

| Operation | Guard |
|---|---|
| `interview delete`, `export cancel`, `assignment archive`, `user archive`, `workspace disable`, `settings globalnotice clear`, `maps delete` | require `, confirm` |
| `workspace delete` | retype the exact name in `iknowthis(name)`, **plus** an automatic pre-flight `status` check that refuses unless the server says the workspace can be deleted (override with `force`) |
| `maps deleteall` | retype the workspace name in `iknowthis(name)`; stops if the list of maps changes while it is read |
| `graphql` queries that change data | refused without `allowmutation`; delete operations also need `confirm` |
| `raw` with `method(DELETE)` | requires `allowdestructive` |

Destructive actions are appended to an audit log
(default `<PERSONAL>/suso_audit.log`; change with `suso config , auditfile()`),
recording timestamp, user, server/workspace, action, target and HTTP status. Attempts that failed after
they may have reached the server are recorded as unconfirmed. Several Stata sessions can use the same file.

Lists stop at `SUSO_MAXROWS` rows (default 100,000) to avoid accidental mega-pulls; raise it with
`suso config , maxrows()` or use `suso export` for bulk data.

## SSL and proxy on a corporate network

**Preferred:** import the corporate root CA into the trust store of the Java runtime that
Stata uses. Find that runtime with `suso doctor` (it prints *Java home*), then:

```bash
keytool -importcert -alias corporate-root -file corporate-root.crt -cacerts
# (older layout: -keystore "<java.home>/lib/security/cacerts" -storepass changeit)
```

**Proxy:** ask your IT department for the name and port.

```stata
suso config , proxyhost(<proxy-host>) proxyport(<port>)
suso config , proxyhost(<proxy-host>) proxyport(<port>) proxyuser(<name>) proxypass(<password>)
suso config , noproxy                             // stop using the proxy
```

`suso config , insecure` skips certificate-chain verification for non-download
requests only; hostname verification remains enabled. Downloads require verified
TLS. Use `suso config , noinsecure` to restore chain verification. See the
[configuration guide](wiki/Configuration.md#tls-and-proxies) for the current behavior.

## `suso raw` and `suso graphql` — reach anything

```stata
suso raw /api/v1/settings/globalnotice                          // GET, flatten to r()
suso raw /api/v1/assignments , query(Limit=5&Offset=0) todata arraykey(Assignments)
suso raw "/api/v1/assignments?Limit=5&Offset=0" , todata arraykey(Assignments)   // quotes, because of ? and =
suso graphql , query("query{viewer{userName role}}")
```

`suso graphql , file("maps.graphql") node(maps.nodes) all` sends a query from a text file and loads the list in
the reply. In `query()` type a backslash before each dollar sign; in a file none is needed.

## Rebuilding the jar from source

A prebuilt `suso.jar` ships in the root and `install` folders. The complete
backend source is in `src`.

```bash
./build.sh /path/to/sfi-api.jar           # macOS / Linux; needs JDK 11+
build.bat                                 # Windows; finds Stata below Program Files
```

On Windows no separate JDK is needed: the script uses the compiler in Stata's own Java when `javac` is not on
the PATH. Give the path of `sfi-api.jar` as an argument if Stata is installed elsewhere
(`display c(sysdir_stata)` shows the folder).

The build writes `dist/suso.jar`, compiled to Java 11 bytecode with no external
runtime dependencies. It contains only `org/worldbank/suso/*` and relies on
Stata's own `com.stata.sfi` at runtime. Compile-only test substitutes are never
included in the distribution JAR. The base64 recovery script validates
`suso.jar.sha256` before replacing a JAR; recovery reconstructs the same release
binary and is not a source rebuild.

## Notes

- For large lists of interviews use `suso interview search`, `suso interview count` or `suso export`. The older
  list endpoints still work and print a one-line reminder.
- Workspace commands are first sent to the server root. After HTTP 403, `list`, `get`, `update` and `assign` are
  tried once through the configured workspace; `usews` asks for that route directly.
- Questionnaire identities are passed as separate `guid(<guid>)` and `qver(#)` options. The version set with
  `suso config` is used only for the questionnaire set there, never for another `guid()`.
- Letting the server upload an export to cloud storage is not supported. Download the file and copy it.

## Citation

If `suso` supports your research or fieldwork, please cite it:

> Rehman, A. U. (2026). *suso: A Survey Solutions API client for Stata* (v1.9.0)
> \[Computer software]. https://github.com/arehman10/survey_solutions_api

## Contributing

Issues and pull requests are welcome. For backend changes, please rebuild the jar from
`src/`, run `python3 tests/run_offline.py`, and confirm `suso doctor` / `suso ping` pass against a test workspace.

## Acknowledgments

Thanks to [Fahad Mirza](https://github.com/fahad-mirza) (World Bank / CERP) for his
insights and guidance, and for his self-contained Stata tooling
([sparkta](https://github.com/fahad-mirza/sparkta_stata),
[wordcloud2](https://github.com/fahad-mirza/wordcloud2_stata)), which helped shape the
design of this package.

## License

[MIT](LICENSE) © 2026 Attique Ur Rehman (The World Bank, Development Economics).
