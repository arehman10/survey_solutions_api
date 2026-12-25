# SuSo v1.9.0 — append several versions of one questionnaire (25 December 2026)

Build `2026-12-25-VERSIONS`. The Java backend is unchanged (`1.8.0`), and no result of an existing command changes.

**New: one appended data set for all versions of a questionnaire.**

```stata
suso export get , type(STATA) versions(all) saving("hh.zip") clear
```

- `versions()` in `suso export get` exports every version of the questionnaire, or those you name, and appends the main files,
  the rosters and the system files. Each row has its version in `questionnaire__version`.
- `suso export append` does the same with archives or folders that you already have, without a server.
- Versions that differ are compared before anything is appended. Codes are never recoded. A code with two meanings gets a value
  label that shows both, for example `Mobile money [v2] / Other [v1]`. A question that is a number in one version and a text in another
  becomes text. `append__report.dta` lists every difference, and `r(n_conflicts)` says how many need a decision.
- The same interview in two versions stops the command.
- When suso unpacks an archive, a dollar sign or a backtick in the name of the archive or the folder is now read as it is.

The rules are in [Exports and backups](wiki/Exports-and-Backups.md#append-several-versions-of-one-questionnaire); the tests and the limits
are in [APPEND_VERSIONS_QA.md](APPEND_VERSIONS_QA.md). All tests used made-up data and a local mock server.
**This version has not been tested on a real server or with a real export.**

# SuSo v1.8.0 — full review of every command (24 December 2026)

Build `2026-12-24-FULLREVIEW`, Java backend `1.8.0`. Every command and the Java backend were read, compared with the
Survey Solutions documentation and server source, and tested on made-up data. The exact rules are in
[METHODS_v1.8.0.md](METHODS_v1.8.0.md).

**When you install:** type `discard` before `net install` (the Java file changed; if `net install` still says that `suso.jar`
already exists, close Stata, open it and install first). Then load the raw paradata again, and make old
reports again. Do not mix results of v1.8.0 and v1.7.43 in one table.

**In short:** some interviews move up or down in the review list, the interviewer table has a new order, and the data
check reads many more questions. The first part says what changes and for whom. All signals remain reasons to look at an
interview, not proof of a problem.

## What changes numbers, lists or priorities

### Which interviews and interviewers come first

- **Interviewers are compared fairly.** The interviewer table used to start with the highest flagged share, so 1 flagged of 1
  interview stood above 12 of 40. Now the order follows the lower end of a 95 percent range of the share, which is wide when there are
  few interviews. Interviewers with fewer than 10 interviews are listed last and not ranked. An interviewer is highlighted only when the share
  is higher than that of all others together by more than chance explains (one-sided Fisher exact test, with the
  Benjamini-Hochberg correction at 5 percent). In a test survey "8 flagged" of 10 interviewers became "1 higher than expected".
  With only three or four interviewers the test is careful and misses more real cases, so read the share and its range as well.
  *Who:* everybody who opens a report or suite page or prints `suso paradata flags`. `Order by: Flag share` and `rank(share)` give the old order.
- **Faster than peers (P).** An interviewer is now compared with the *other* interviewers only. Before, the interviewer's own answers were part of the
  usual time, so somebody who did most of the interviews could hardly be found: with one fast interviewer holding 80 percent of the
  interviews, the average ratio fell from 0.90 to 0.26. *Who:* surveys in which a few people did most of the work. Surveys with
  fewer than three named interviewers are now "not assessed"; with many similar interviewers nothing visible changes.
- **Pauses that the software added.** When a tablet recorded no pause, Survey Solutions adds one later. It is no longer evidence, and the page
  shows it as "Pause added later by the software" with the true length of the break. *Who:* interviews whose only finding was such a pause leave Investigate.
- **Mock GPS positions** are at least Watch. *Who:* exports from servers 26.09 and newer. An external GPS receiver is reported as mock too.
- **Status mismatch.** Interviews that are in progress or were unapproved by headquarters are no longer listed for it.

### Time and flags from paradata

- **Corrected clocks.** When a tablet's clock was set back once, all timing of that interview used to be thrown away. Now only
  the two gaps around the correction are left out. *Who:* these interviews can now get the speed, burst, short and
  outlier flags. Time after the correction is no longer counted twice (test interview: 8.4 minutes became 3.7).
- **Interviews left without pausing.** Up to 15 idle minutes before a pause that the software added used to count as work. They no longer do
  (test interview: 15.1 minutes became 3.1). *Who:* more interviews can be flagged as too short. The first and last time, the
  span, the number of sessions and the longest pause also ignore the added pause (one test interview: span 149.0 minutes became 101.7).
- **Interviews reopened by the same interviewer.** Work after reopening stays in the first pass even when the software wrote its
  own events in between (test interview: 3.1 minutes became 11.7).
- **Changed answers (churn).** Answers that the software removes because another answer switched their questions off no longer count
  against the interviewer (test interview: 0.29 became 0). *Who:* questionnaires with many conditions. Web interviews no longer get this flag.
- **Duration outliers.** Only completed interviews are compared and flagged. Before, unfinished ones were too. When more than half of the interviews
  last equally long, nobody is an outlier; a rounding error used to flag the others.
- **Web answers** carry the time zone of the server. They are left out of night work, the hour chart and the time-zone check.
- **Interview mode.** A mode that is not recorded as CAPI or CAWI is unknown, and the interview gets no timing flags. Before it was treated as CAPI.
  A comment that mentions CAWI no longer turns a CAPI interview into a web interview.
- **Files without a role column, or `allroles`:** time between events before the first real work of a session is no longer counted
  (smallest case: 10.7 minutes became 0.7).
- **Validation errors** are missing, not 0, when the export holds only the reduced set of events.
- **GPS answers of servers 26.09 and newer** are read again; they were taken for roster questions.
- **Paradata loaded twice** stops with a message. Before, answer times looked half as long.
- **Work after a restart without a role** counts as rework. Before, it counted as work after completion.
- **Ties** in `timing, by(question)` and `by(interviewer)` are in the order of the names. Before, the order was arbitrary.

### Skip logic: `skips`, `check` and `report` with `qx()`

- **Groups and rosters inside each other.** A question now has the conditions of *every* group and roster around it. Before, only the last one was
  used, sometimes that of another group. In a test questionnaire about a third of the questions (23 of 71) had the wrong condition.
  *Who:* every questionnaire with nested groups or rosters. The numbers of questions that should have been asked can change a lot.
- **More conditions are evaluated.** `IsAnswered()`, multi-select, list and GPS questions, negative codes, long conditions and conditions that mix "and" with "or"
  are read. When suso cannot read one part, only that part is unknown and the others still decide.
- **Conditions that fail.** When a condition asks for the value of an unanswered question, the server reports an error and switches the question off. suso now does the same,
  also for `Contains()` on a multi-select that nobody answered.
- **Calculated variables are no longer counted as questions** in the data check. A name must match exactly (`q1` is no longer read as `q10`).
- **How much it can change.** One made-up survey (620 questions, 5,000 records) was built to be difficult. Of its conditions v1.7.43 could evaluate 88 and v1.8.0
  evaluates 525. Answers on switched-off questions rose from 23,071 to 54,642, unanswered questions from 118,993 to 209,343. Expect
  smaller changes in a normal survey.
- **Removed answers.** A blank whose condition cannot be evaluated is settled from the exported cell when the export shows it. The nearby answer is
  compared correctly for ordered, yes/no, combo-box, list, GPS, date and decimal questions; many were reported as different before.
- `n_triggers` counts the answers that are named in the review, not the nearest answers.
- A data file without records stops with r(2000). Before, it gave a page saying that there were no problems.
- When `data()` has several rows per interview, `check` warns that its counts are records, not interviews.

### Report page

- "Unanswered cells across N questions" counts only the questions that have such cells.
- `filters()` works for codes with 10 or more digits, decimal codes, and an ID stored as strL. Before, such a filter could show no interviews.
- The hour chart includes answers by a second interviewer. Nearby GPS points with an unknown time are no longer counted as the same day.
- **Answer times** in an interview's row are always those of its main interviewer. When this person had no timed answer, the row showed the times of the
  second interviewer; now they are missing. *Who:* interviews answered by two people.
- Above 2,500 interviewer-days the daily chart uses seven-day blocks, and its heading now says so.
- An empty or zero threshold box is no longer replaced silently by another value. Missing values are shown as "—".

### Lists from the server

- `limit(90)` returns 90 rows. Before it returned one page, for example 40.
- When a list changes on the server while it is read, no row is kept twice, and a message says that others may be missing.
- `responsible()` and `supervisor()` accept logins. An unknown login stops with r(111). Before, it returned **everybody's** assignments.
- `guid()` for another questionnaire no longer takes the version saved with `suso config`. The assignment and export lists refuse `guid()`
  without a version, because the server would ignore it.
- `questionnaire get` returns all versions (before: 10). `statistics report` returns all rows (before: 10), as numbers.
- `maps list` shows each map once, sorted by name. `backup` saves the assignments of all questionnaires and says when a list was cut.
- Dates with a UTC offset or with one or two decimals of a second are converted correctly. A column is a date only when every value on every page is one.
- **Do-files may need `clear`:** the rows of a list count as unsaved data. `use` without `clear` after a list stops with r(4).

### Scripts that read suso files

- Review CSV: seven columns are added at the end. Several codes in `actor_flag_evidence` are separated by `|`, and "sent again without a
  change" has its own code instead of sharing R with reading speed.
- Interviewer CSV: 16 columns are added at the end, and the rows follow the order on the page.
- `suso paradata timing`: 12 variables are added. `suso paradata flags` has the same 12 and nine more, for peers and GPS. `n_flags` does not include
  the new peer and GPS signals.
- **Page names.** `report`, `suite`, `skips` and `check` refuse a page name that ends like a data or office file, such as `results.xlsx` or
  `main.dta`. Before, they wrote a web page into that file.
- After `report` the data in memory have no file name, so `save` needs one. `skips` with nothing loaded returns 459 instead of 2000.

## What was broken and now works

- **Passwords and text** with `$`, backticks or quotes are sent unchanged. An answer from the server can no longer print the password on the screen.
- **Your data are safe when a command fails.** Failed server calls, paradata commands and reports leave the data in memory as they were.
  An old report stays until the new one is complete; if only the last step fails, the finished page is kept as `<name>.new.html`.
- **Success is reported only when it happened.** A web page returned instead of the API's answer is an error. `workspace delete` no longer says
  "deleted" after a refusal. A backup that was cut or failed in part says so.
- **Batch runs do not hang.** Without a password a batch run used to wait at a sign-in window that nobody saw. Now it stops with r(198) and says how to set `SUSO_PASSWORD`.
- `suso user archive` and `unarchive` accept a login. `suso settings globalnotice get` shows the notice.
- Lists no longer stop because a column has different content on two pages, or has a long name or a name such as `if` or `in`.
- `suso graphql, all` reads all pages also when the server sends fewer rows per page than asked.
- Long comments, for example with `interview reject`, are sent. `suso raw "path"` accepts quotes.
- The reason given by the server is shown for more errors, and is in `r(message)` with the HTTP status in `r(http)`. Problems with a file on your
  own computer start with "Local file error:" and are no longer reported as network problems.
- A `suso.jar` that does not belong to `suso.ado` is noticed before anything is sent. `suso doctor` shows which file is running.
- **Changes without an answer.** When the connection breaks after a change was sent, or a proxy gives up waiting (HTTP 502 or 504), suso says that the
  server may have carried it out. Before, repeating the command could create the same assignment or user twice.
- Half a reply, or the text of a proxy, sent with HTTP 200 is an error for commands that read. Before, the values were blank.
- A server address without `https://` is refused by `suso config`. A password in `SUSO_PASSWORD` with letters that Stata cannot read stops
  with r(198) and is not sent.
- Paradata files saved again by another program with quotation marks around every field are read correctly.
- Updating in a session that has used suso left the old `suso.jar` in place. suso now says so, and `discard` before `net install` avoids it.
- Printing the suite shows the whole list. The Enumerators heading says "too few interviews to compare" when nobody could be compared.
- The audit log also records deletions that failed or were not confirmed, warns when it cannot be written, and loses no line when two Stata sessions write at once.
- The Break key stops `maps deleteall` and `backup`.
- Names and texts with quotes, `$`, line breaks, tabs, `||` or long non-Latin text no longer stop a report, create interviews that do not exist, or show broken characters. CSV
  files keep Arabic, Urdu, Thai and accented names.
- Reports made with a decimal comma (`set dp comma`) and time zones with quarter hours show correct numbers.
- **A result cannot replace the file it is made from.** `check` and `skips` with `saving("main.dta") replace` wrote their table over the exported data in
  `data("main.dta")`, and a page could replace the questionnaire in `qx()`. Now they stop with r(198), and `report` and `suite` do the same.
- `report` says when `vars()` matches no question. A paradata file without event numbers is read correctly when an answer has a line break.
- Missing folders, read-only files and existing files are reported before the work starts. Reports with very long details no longer run out of memory.
- Reports show no coordinates, also not in the texts on removed answers. The data check page shows only the file name of `data()`, not its folder.
- Open validation errors are named: question, roster row and condition number as in Designer.
- Pause lengths are written with units, such as 4 s, 12 min 30 s or 3 days 4 h.
- The event history can be used with the keyboard and works for files without a responsible column.

## New commands and options

**Back-checks and interviewers**

- `suso paradata report, backcheck("backcheck.xlsx")` writes a list of interviews to call again: the most urgent ones, a random sample of the rest, and at
  least one for each interviewer. `top()`, `random()` and `seed()` set its size and make the draw repeatable.
- `suso paradata backcheck, file("backcheck.xlsx")` reads the filled-in list and shows the share of problems in each group with a 95 percent range.
- `suso paradata flags, by(interviewer)` gives one row per interviewer with the comparison and the workload, and prints how many interviews were
  faster than colleagues or have mock GPS positions.
- The report shows the **workload** of each interviewer (largest day, interviews inside another one, quick starts) and the **approvals by
  supervisors** (how many without opening the interview). Both are information and change no priority.

**Rules you can set**

- `pausemins(#)` in `report` and `suite`: only pauses of at least # minutes are evidence, and they are Watch instead of Investigate. Without the option every
  recorded pause during fieldwork means Investigate, as before.
- `mininterviews(#)`: how many interviews an interviewer needs to be ranked (default 10).

**Server**

- `suso graphql` sends any query. `suso whoami` shows the account, its role and workspaces.
- `suso interview search` finds interviews by status, dates, interviewer, cover-page answers and more; `suso interview count` counts them by
  status; `suso interview gps` loads the coordinates of one GPS question.
- `suso calendar list` shows appointments; `suso questionnaire items` shows the questions and options of a questionnaire.
- `suso assignment downsize` and `setstatus`; `status()` in `assignment list`; audio recording scope and protected variables in `assignment create`.
- `suso export`: `translation()`, audio audit files, the reason of a failed export and the expected end.
- `suso backup`: archived assignments and interviewers. `suso maps list`: `name()`, `users`, `extent`. `suso config, noproxy`. `anyquestionnaire` for three lists.
- `suso statistics report`: filters, two-way tables and saved files.

**Paradata and report page**

- `suso paradata timing`: `by(assignment)` and `by(language)`, and columns that show how much time was left out and why.
- `suso paradata load` says what it finds out about the export: reduced set of events, whole seconds, gaps in the event numbers, old server versions.
- `suso paradata check` returns lists of the questions concerned (`r(violvars)`, `r(badvars)` and others), the number of interviews
  (`r(ninterviews)`), and two lines that compare its logic with the missing codes of the export.
- GPS source (gps, network) and mock positions, from servers 26.09.
- Report page: CSV files of the interviewer and question tables, sorting by column, search by interview key or assignment, printing, and
  explanations of the raw event text.
- Scripts in `tools/` look for private details and check a release. An offline example is in `examples/`.

## Speed

Measured with made-up data on one computer that was also busy with other work, so the figures are approximate.

- `timing` with 398,000 events: 33-35 seconds became 12-17; memory 370 MB became 117 MB.
- `skips` with 364,000 events: 31 minutes became under 3.
- `report` with 400,000 events and 10,000 interviews: 233 seconds became about 80.
- `suite` with 400,000 events and 8,750 interviews: 330 seconds became 102 (middle of three runs each).
- Unpacking an archive with 1,000 files: 56 seconds became 9. Long lists: 20 to 40 percent faster.
- `check` with 620 questions and 5,000 records: 5 seconds became 8, because it now evaluates six times as many conditions.
- A back-check list adds a few seconds for 10,000 interviews.

## Not included

Letting the server write an export to cloud storage; resuming a stopped backup; roster files in `skips`; changing calendar appointments; AES-encrypted
archives. Nothing was tested on a real server or a real export yet.

# SuSo v1.7.43 — reading speed, worked backwards, GPS checks (3 October 2026)

- **Reading speed (R):** long questions answered faster than they can be read aloud (readable words / 3.5 per second, without question codes and ALL-CAPS interviewer instructions) and faster than 95% of other interviewers on the same question. Raised for 10+ assessed answers with 25%+ unread; scored per interviewer; up to five examples in the evidence. Needs `qx()`; scripts without word spaces are not assessed.
- **Worked backwards:** three or more parts of the questionnaire in a row, each started earlier than the one before, from the same first answers as the question-order check. Works with sections, sub-sections or none; detours to a late-enabled question are ignored. New enumerator-table column with mean backward jumps.
- **GPS checks:** impossible travel between an interviewer's consecutive GPS captures (over 100 km/h after allowing for both accuracies, 1 km or more) and repeated locations within 20 m captured 12+ hours apart (Watch only). New option `gpsvar()` on `report` and `suite` names the interview-location question. Distances only; no coordinates in the HTML.
- **Evidence panel:** one heading per issue with its risk domain and a one-line summary, compact tables for question order, reading speed, worked backwards and GPS, and the fixed explanation once under About this check. The review list's reason column and Open checks count follow the headings.
- Stata table adds `read_*`, `flag_read`, `back_parts`, `back_jumps`, `flag_backwards`, `gps_*`, `flag_gps_travel`, `note_gps_near`; `report` returns `r(nread)`, `r(nbackwards)`, `r(ngpstravel)`, `r(ngpsnear)`, `r(ngpscaptures)`, `r(gpsvar)`. The review CSV adds 14 columns at the end.
- New synthetic regressions: `tests/qa_v1743_signals.*` (75 interviews checked against an independent Python recomputation), `tests/qa_v1743_perf.do`. These tests are not in this repository. Java backend `1.7.40-ZIPPASSWORD` unchanged.

# SuSo v1.7.42 — restart-aware first pass and check repairs (3 October 2026)

- Work after a same-interviewer tablet restart, before any supervisor or HQ action, now counts as first-pass work for the short-interview, speed, night, duration, question-order and start-date checks. The restart stays visible as a Watch note that separates changed values, first-time answers, identical re-entries and removals; the CSV has matching `restart_*` and `post_completion_field_*` columns.
- An event recorded with offset `00:00:00` between the same actor's events at the device offset (seen on `Restarted`) keeps its UTC time; its device-local time uses the neighbouring offset. The event history no longer shows a false offset rail or a backwards local clock; local dates and work-day counts are corrected.
- Short-interview fixes: exactly five minutes is no longer short because of floating-point drift; missing interviewer timestamps mark timing incomplete; completed interviews without answers respect CAWI/unknown mode; unmeasurable durations are missing, not zero; evidence never displays a below-threshold value as the threshold.
- Question-order fixes: results no longer depend on the interview's position in the export when some event orders are missing; untimed rows do not split ties; edits of preloaded answers are not deviations; a question repeated inside one tie no longer hides a deviation; ambiguous counts and the not-assessed reason are corrected; order evidence follows higher-priority flags.
- New synthetic regressions: `tests/qa_offset_restart.*`, `tests/qa_v1742_edges.*`, `tests/history_offset_regression.js`. These tests are not in this repository. Java backend `1.7.40-ZIPPASSWORD` unchanged.

# SuSo v1.7.39 — paradata review update

- Adds `startvar()` and `endvar()` to paradata `report` and `suite`, allowing each questionnaire's interview clock fields to be selected explicitly.
- Embeds the complete questionnaire wording for variable hover and keyboard focus, including local event history and roster instances.
- Adds explicit Investigate evidence for in-survey pauses, end-before-start values, and substantial same-actor clock revisions. Evidence follows actor filters and CSV export.
- Fixes the selected-row background on even-numbered rows in What needs attention.
- Updates the interactive offline wiki and the synthetic Stata/browser regressions.
- Retains the compatible Java backend `1.7.38-WINDOWSQA` unchanged.

## Historical v1.7.38 — Windows production QA

Build: `1.7.38-WINDOWSQA`. The full local Windows QA run passed on 19 September 2026.

- Fixed negative-option parsing, invalid numeric input handling, Windows relative
  paths, extraction return values, paginated-list preservation/order, optional
  roster arguments, default removal analysis, final-data `if` evaluation, cached
  timing/flag settings, replacement of an existing suite HTML file, and rejection
  of malformed or structurally invalid GraphQL responses. Fixed authenticated
  proxies stripping origin authorization and offline settings prompting for
  credentials; retained useful HTTP diagnostics for non-JSON GraphQL errors.
- Added real Stata option matrices, loopback HTTPS request validation, encrypted
  ZIP and 200,000-event checks, and actual generated-HTML integration in Chrome.
  Passed: 157 paradata cases, 273 API cases/217 checked HTTPS requests, 17 Java
  build/regression steps including ABI, 6 Stata smoke suites, 5 source suites,
  13 offline JavaScript/DOM suites, 6 Chrome scenario groups, and installed ADO
  autoloading. Proxy tests passed 32 assertions across both tunneling policies.
- Not certified: actual Stata 14.2, live API/SMB behavior, interactive GUI dialogs and all option
  combinations. Two host-filesystem symlink scenarios require privileges
  unavailable on this machine; archive symlink rejection was tested.

## Prior v1.7.37 — filter-aware interview search

Build: `2026-09-08-FILTERSEARCH`; unchanged backend: `1.7.32-SECTIONS`.

- Reproduced a matching interview disappearing because the duration
  benchmark recalculated and its Watch signal cleared. The old search operated
  only on flagged records; data membership was correct in the reproduction.
- Search now includes all matching interviews within the current data/actor/status
  filters, with explicit No signal labels. Default browsing remains a review
  queue. Added No active signals to the priority selector.
- Evidence shows the filter values saved at report generation. Empty-result
  messages distinguish priority mismatch from exclusion by the main filters.
- CSV export uses the same search/priority result across all pages. Duration
  evidence names the current comparison group. Calculations and KPI counts,
  Stata filter joins/serialization, Java and download behavior are unchanged.
- Added a synthetic mixed-population example and regressions.

## Prior v1.7.36 alignment update

Build: `2026-09-05-CENTERED`; unchanged backend: `1.7.32-SECTIONS`.

Numeric headings and values in the selected-interview section timing table are
now centered. Section names retain left alignment. Calculations, filters and
other report tables are unchanged.

## Prior v1.7.35 layout update

Build: `2026-09-05-HISTORYLAYOUT`; unchanged backend: `1.7.32-SECTIONS`.

- Removed the separate unnamed-actor minutes column and subtotal text. That time
  remains part of Active min, with the same actor/event/search filters.
- Right-aligned numeric headings with their values and kept section names on the
  left. Body row labels now use the same light backgrounds as their data cells.
- Matched cell padding and restored the section panel's inner spacing, which a
  more specific workspace rule previously removed. Narrow screens scroll the
  table horizontally instead of squeezing its columns.
- Updated the explanatory text and interactive synthetic example. Timing
  allocation, local indexing and the Java/download code are unchanged.

## Prior v1.7.34 history update

Build: `2026-09-05-HISTORY`; unchanged backend: `1.7.32-SECTIONS`.

- Question timing displays percentages (76.0%, not an ambiguous 0.76 fraction)
  with an explicit heading. Missing values remain unavailable and sorting still
  uses the underlying fractions.
- Literal TSV indexing uses native byte searches, reuses consecutive ID decoding
  and bounded buffers, and reads one 8 MiB chunk ahead. Quoted/multiline parsing,
  fragmented IDs, exact source offsets and memory-limit fallback are retained.
- Cancellation checks after async reads prevent an older selection from
  corrupting a new file's index. Short reads fail explicitly; worker URLs are
  released on file changes. Elapsed indexing time appears in the status line.
- Event history guidance uses full-width plain-language bullets.
- Added per-interview section timing from the loaded raw history, including all
  roles and an explicit included subtotal for events with no responsible actor.
  Actor/event/search filters use precomputed full-chain intervals; periods are
  before/after first completion or all activity. Unmapped activity stays visible.
- Added report-based assignment lookup; multiple matching interviews require
  choosing one. No cross-interview timeline or timing aggregation is implied.
- Embedded the complete question/section map and the configured inactivity
  limit. The timeline's exact-limit boundary now agrees with active timing;
  missing timestamps cannot bridge an artificial raw-history gap.
- Added a preloaded synthetic history example and regression/benchmark tools.
  Java, downloads and exact-folder publication behavior are unchanged.

## Prior v1.7.33 layout update

Build: `2026-09-05-LAYOUT`; unchanged backend: `1.7.32-SECTIONS`.

- Question timing guidance fills the table width and uses seven plain-language
  bullets explaining counts, timed reaches, statistics, filters and ordering.
- Widened the review-list priority column from 88 to 112 px, gave chips a
  minimum width and prevented wrapping. Narrow screens can scroll the table.
- No calculation, filter, download or Java behavior changes.

## Prior v1.7.32 section timing update

Build: `2026-09-05-SECTIONS`; backend: `1.7.32-SECTIONS`.

- Added a Section timing page in the standalone Behaviour report and suite.
  Displays per-section median/P90 minutes, total hours, observed/timed interview
  counts, and time shares; first-pass, correction and all-activity views.
- Uses the existing actor/status/data-value filter intersection. Actor selection
  uses own time; all-actor quantiles sum contributions within each interview.
- Assigns existing active intervals to questionnaire sections before filtering.
  Session/actor boundaries and unknown questions prevent false carry-forward;
  unmapped time stays visible. Automatic validation events cannot move context.
- Keeps unvisited sections with empty quantiles, section search/sorting, filter
  disclosure, timestamp-quality counts and CSV export. Full compact timing
  detail is retained for large reports. Added a source-template synthetic demo.
- Previous secure download, exact-folder and export-progress corrections remain.
  Java behavior is unchanged; only its package version identifiers advance.

## Prior v1.7.31 correction

Build: `2026-09-05-PULLFIX`; backend: `1.7.31-PULLFIX`.

- Preparation now displays queued/preparing/ready states and elapsed time.
  The raw resettable server percentage remains in `r(progress)` and verbose
  diagnostics. Automatic downloads still wait for Completed status.
- Extraction journals use new numbered snapshots instead of repeatedly
  replacing journal.json. Completed snapshots retain sequence and recovery
  state; each snapshot is forced, closed and atomically published.
- Atomic publication retries AccessDeniedException up to five times with
  1.55 seconds of total backoff. This covers journal, data, latest-manifest,
  rollback and downloaded-archive renames. No delete/copy fallback was added.
- Rollback recognizes an original file that remained unchanged after a denied
  move, avoiding a second unnecessary rename. Unresolved recovery still retains
  its material and blocks the next extraction.
- A downloaded ZIP can be reused with `suso export extract`; this
  correction does not require another server export. The exact-folder and
  paradata report improvements are retained.

## Prior v1.7.30 correction

Build: `2026-09-05-SAMEFOLDER`; backend: `1.7.30-SAMEFOLDER`.

The v1.7.29 preservation behavior moved an explicitly requested existing
extraction directory into a sibling. That broke scripts resolving questionnaire
and data files relative to their dated output folder. This build honors the
requested destination, stages within it, keeps unrelated files, and preserves
replaced files in internal backups. Handled publication failures roll back;
interrupted or unresolved transactions retain their recovery information.

Added `suso export extract` for reusing a downloaded archive locally. Per-run
version 2 manifests verify archive files within a shared destination. Full
backup runs now stay inside their requested root.

## Retained v1.7.29 changes

Build: `2026-09-05-DOWNLOADSAFE`; backend: `1.7.29-DOWNLOADSAFE`.
Retains all v1.7.28 report/correction changes below.

- Reuses bounded HTTP clients and polls quick exports sooner. Reports server
  preparation, transfer and extraction times separately.
- Requires verified HTTPS for downloads, rejects downgrade redirects and avoids
  forwarding authorization or write bodies to another origin.
- Retries only transient GET responses, at most twice within the original
  per-hop deadline. Errors retain the existing export JobId for manual recovery.
- Verifies transfer lengths and ZIP structure, computes SHA-256 during receipt,
  and retains an independent prior-file copy before a successful replacement.
- Validates the entire archive in staging before publishing a fresh extraction
  folder. Every extracted file has size/CRC verification and a recorded SHA-256.
- Preserves existing extraction and backup folders. Uses returned actual paths
  when loading paradata; rejects ambiguous input choices and restores the
  previous dataset if import fails.
- Includes `tools/verify_download.py` for later offline integrity checks.

See `DOWNLOAD_SAFETY.md` for changed folder behavior, HTTPS requirements,
timing interpretation and recovery. No end-to-end speedup is claimed.

## Retained v1.7.28 changes

Build: `2026-09-04-REVIEWFIX`; Java backend: `1.7.28-REVIEWFIX`.

## Corrected calculations and data checks

- Enumerator fast-answer and night-work shares now follow the live thresholds
  used in the interview review. Peer reference calculations use the same context.
- The default review queue includes qualifying findings from secondary actors.
  An interview is counted once; evidence stays with its actor. Findings from
  different actors are not combined to manufacture a stronger priority tier.
- `misscodes()` passes through the whole suite, including removal final-state
  checks and Data QC. An explicit numeric list replaces the default list.
- Removal trigger candidates must fall within the configured time window.
  A distant later answer is no longer retained as if it explained a removal.
- Reduced paradata exports without a question-variable column can still produce
  removal inventories, with unavailable trigger context left unexplained.
- Single-select validation uses complete questionnaire option lists, including
  lists longer than 60 values. Incomplete metadata fails explicitly instead of
  reporting a misleading zero-error result.
- Live fast-answer cutoffs are limited to exact half-second steps from 0.5 to
  10 seconds, matching the stored histogram. Unsupported cutoffs are rejected.
  Lite reports retain their disclosed build-time timing settings.

## Revised paradata report

- A searchable, paginated interview queue sits beside the selected interview's
  evidence panel. Review actors and primary-actor context are distinguished.
- Direct navigation exposes questions, enumerators, removals and event history
  without scrolling through every chart. Existing CSV exports remain available.
- The suite mirrors the applicable actor, status and variable filters across
  tabs. Scope exceptions are named; Data QC does not imply unsupported joint
  filtering when only separate marginal results are available.
- Native buttons, keyboard tab navigation, focus return, responsive tables and
  expandable details improve access. Embedded reports share the outer page's
  scrolling and suppress repeated mastheads.
- Removal links include histories outside the compact prioritization subset.
  Priority and evidence copy describe screening signals, not proof of misconduct.

## Backend and distribution

- Restored the missing questionnaire parser and complete bridge source from
  the shipped binary, preserving its parser behavior and SFI signatures.
- HTTP timeouts cover the complete response body, with cancellation and cleanup.
  A failed download preserves an existing destination. The configured limit is
  applied per HTTP hop, including redirected requests.
- Source builds retain the shipped redirect and ZIP-containment protections.
  Reproducible Java packaging and checksum-validated recovery are included.
- Root/install files, the SSC archive and base64 recovery payload are generated
  from the same canonical files. The local ZIP includes a SHA-256 manifest.

## Try it

See `README.md` for local setup, `examples/README.md` for the interactive preview
and real Stata example, and `TEST_RESULTS.md` for validation limits. The preview
uses the actual revised templates with illustrative synthetic payloads; its
numbers are not results calculated by Stata from the supplied raw fixture.
