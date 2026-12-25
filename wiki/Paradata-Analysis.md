[Wiki home](Home.md) · [Reports and Data QC](Reports-and-Data-QC.md) · [Command reference](Command-Reference.md)

# Paradata analysis

Use `suso paradata` to turn a Survey Solutions event export into timing tables,
behaviour flags, removal histories and offline reports. Work from the original
event stream: answer timing, actor attribution and workflow boundaries depend on
events that a question-only extract would lose. Flags are prompts for review,
not proof of fabrication or a substitute for the final interview data.

These pages document the public options in the current [ADO](../suso.ado) and
[Stata help](../suso.sthlp). The exact rule behind every figure is in the
[methods note](../METHODS_v1.8.0.md). For server configuration and the export lifecycle,
see [Configuration](Configuration.md) and [Exports and backups](Exports-and-Backups.md).

## Choose a command and understand what stays in memory

| Command | Input and purpose | Data in memory after success |
| --- | --- | --- |
| `get` | Request, poll, download and extract a Paradata export, then load it | Prepared event rows; ZIP remains on disk |
| `load` | Read a local ZIP, tab-delimited file or extracted folder | Prepared event rows |
| `timing` | Summarize loaded events by interview, question, interviewer, assignment or language | The requested summary table |
| `flags` | Score loaded events, or a compatible interview timing/flags table; `by(interviewer)` compares interviewers | One row per interview with six `f_*` flags and `n_flags`, or one row per interviewer |
| `qx` | Parse a questionnaire preview HTML file | Questionnaire metadata rows |
| `skips` | Inventory historical `AnswerRemoved` runs in loaded events | Interview-level removal summary |
| `report` | Build interactive Behaviour HTML from loaded events | Combined interview-level QC table |
| `check` | Audit `data()` against `qx()`; loaded events are not required | One row per codebook question |
| `suite` | Build Behaviour, Skips and optional Data QC tabs | Original loaded event dataset restored |
| `backcheck` | Count what the back-checks of a list found | Unchanged |

The last four commands are detailed in [Reports and Data QC](Reports-and-Data-QC.md).
Save any work already in memory before starting. Successful `load` replaces it;
`timing`, `flags`, `skips`, `qx`, `report` and `check` also leave new data in memory.
After collapsing to a summary, reload events before a command that needs events.
A question or interviewer timing table is not an input to `flags`.

For report variable hover text and explicit Investigate checks for pauses and interview start/end anomalies, see [Reports and Data QC](Reports-and-Data-QC.md#investigate-pauses-and-interview-time-anomalies).

The report review list also has sortable interview start dates and first-answer
question-order checks, plus a combined short/order filter. See [review dates and
order rules](Reports-and-Data-QC.md#review-dates-question-order-and-short-interviews).
Reports also check reading speed, working backwards through the questionnaire
and GPS travel/location; see [reading speed, worked backwards and GPS
checks](Reports-and-Data-QC.md#reading-speed-worked-backwards-and-gps-checks).
These report signals and adjustable HTML thresholds do not add a seventh flag
to the standalone `flags` command. `flags` shows the peer speed and the GPS counts in
columns of their own, outside `n_flags`.

## Start with local files

Assume `C:/survey` already contains your full `paradata.tab`, the matching
questionnaire preview `questionnaire.html`, and the Survey Solutions main export
`main.dta`. Forward slashes work in Stata on Windows; substitute your own paths.

```stata
capture mkdir "C:/survey/output"
suso paradata load, file("C:/survey/paradata.tab")
save "C:/survey/output/events.dta", replace

suso paradata timing, by(interview) gapmins(30) fastsecs(2)
suso paradata flags, saving("C:/survey/output/flags.dta") replace

* Reuse prepared events for a different summary.
use "C:/survey/output/events.dta", clear
suso paradata timing, by(question) vars("employment* sales*")
save "C:/survey/output/question_timing.dta", replace
```

The command recognizes current `timestamp_utc`/`tz_offset` and legacy
`timestamp`/`offset` layouts. Import/schema errors keep the previously loaded
dataset. Events saved with v1.7.43 open normally, also after you appended them to newly
loaded events: the answers are read again and a
message asks you to save the file again. Older event files without the columns that
say whether a time is usable, and timing tables from v1.7.43, are refused with
r(459); load the original tab file again.

**What `load` reads beside the events.** When `export__readme.txt` and
`export__info.json` are in the same folder, `load` reads whether the export is
reduced and the server version. It prints a note for a reduced export, for times in
whole seconds (servers before 23.09), for event numbers that do not run 1, 2, 3, and
for older layouts. Stored results: `r(reduced)`, `r(hqversion)`, `r(whole_seconds)`
and `r(n_order_broken)`. Broken event numbers mean that events were removed, added or
repeated after the export; times there can be wrong. Events that are in the data
twice stop `timing`, `flags` and `report` with r(459), and the message names the
command that removes the copies.

**GPS and validation details.** `para_gps_source` (gps, network, fused) and
`para_gps_mode` (device, mock) are filled for exports from servers 26.09 and later.
`para_failed_conditions` holds the numbers of the failed validation conditions as the export
writes them; 0 is the first condition in Designer. The report page counts them from 1, as
Designer does.

Device-local time is `para_tsl`. An event recorded with offset `00:00:00` between
events of the same responsible actor that share another offset keeps its UTC time;
its local time uses that shared offset (`para_off_local`, flagged by
`para_off_inferred`). Survey Solutions has been seen to stamp tablet `Restarted`
events this way. Offset-quality checks still use the recorded `para_off`. Answers given in a
browser carry the time zone of the server, so their local hour is not known and they
are left out of night work.

A missing `order` keeps the event at its file position between the nearest
recorded orders of the same interview, so results never depend on where an
interview sits in the export.

### `load`: local data and encrypted archives

| Option | Meaning and default |
| --- | --- |
| `file("path")` | Local `.zip`, `.tab`, `.tsv` or `.txt`; the non-ZIP formats must be tab-delimited |
| `dir("path")` | Extracted folder to search when `file()` is absent; extraction destination when `file()` is a ZIP |
| `unzipw("password")` | Archive password; otherwise use the session's configured `exportpw()` |
| `pwd("password")` | Accepted password synonym; explicit `unzipw()` wins if both are supplied |

Supply `file()` or `dir()`. The default ZIP extraction destination is a folder
beside the ZIP named after its base filename. Folder loading looks for
`paradata.tab`, otherwise accepts exactly one `.tab` file. An ambiguous folder
requires an explicit `file()`; it does not guess between several candidates.

```stata
suso paradata load, file("C:/survey/paradata.zip") ///
    dir("C:/survey/extracted") unzipw("your export password")

* Once extracted, no password or server access is needed for this file.
suso paradata load, file("C:/survey/extracted/paradata.tab")
```

Keep real passwords out of shared do-files. A previously downloaded archive can
be retried locally after an extraction failure without starting another export.

### `get`: download and load

`get` uses the configured server/workspace and questionnaire defaults. It performs
the complete export chain for `type(Paradata)` and keeps the downloaded ZIP.

| Option | Meaning and default |
| --- | --- |
| `saving("path.zip")` | Download filename; default `suso_paradata_<timestamp>.zip` |
| `dir("path")` | Extraction destination; otherwise the ZIP's base-name folder |
| `guid("id")`, `qver(#)` | Questionnaire and version; omitted values use configured defaults (`qver(0)` is the unset value) |
| `istatus("status")` | Export interview status; default `All` |
| `from("YYYY-MM-DD")`, `to("YYYY-MM-DD")` | Keep interviews by the time of their last change, in UTC |
| `reduced` | Request reduced paradata; absent by default |
| `unzipw("password")`, `pwd("password")` | Same password precedence as `load` |
| `pollsecs(#)` | Positive integer polling interval in seconds; default `10` |
| `jobtimeout(#)` | Positive integer export-job timeout in seconds; default `3600` |
| `replace` | Allow replacement of the named download |
| `verbose` | Additional API diagnostics |

```stata
* Configure server/workspace, credentials and questionnaire first.
suso paradata get, saving("C:/survey/paradata.zip") ///
    dir("C:/survey/extracted") istatus(All) ///
    from("2026-09-01") to("2026-09-30") pollsecs(10) jobtimeout(3600)
```

A no-file export result leaves nothing to load. Reduced exports carry a warning:
omitted enablement/validity events can change timing and adjacency context. Use
full paradata for a substantive QC review.

## Timing: what the numbers mean

`timing` derives intervals on the complete stream before any question focus.
Active time is an estimate from eligible within-session inter-event intervals,
with zero contribution across pauses, workflow or session boundaries, actor
handoffs and any gap longer than `gapmins()` (such a gap is excluded, not capped).
Minutes are computed from whole milliseconds, so exactly five minutes is 5. It is not the same as
the first-to-last wall-clock span. Milliseconds are retained; invalid timestamps
and clock reversals are reported as timing limitations, not converted into fast
answers.

A clock that was set back removes only the gaps next to the step, not the timing of
the whole interview. `n_clock_excluded` counts them and `clock_back_max_s` gives the
largest step. Speed and duration flags need at least 10 timed answers for each
backward step. A clock that was set forward cannot be seen in paradata. When a tablet
recorded no pause, the server adds one later with a made-up time; suso finds these
(`n_pause_added`) and does not count that time as work. Time before the first answer, removal
or comment after such a break is not counted either.

First-pass work ends at the interviewer completion after which the interview
leaves the tablet. A completion whose next decisive event is a `Restarted` by the
same interviewer, with no supervisor, headquarters or API action, receipt,
approval or rejection in between, continues the first pass (`para_restartwork`
marks the work after such a restart). Later corrections stay in total and
workflow metrics. Events written by the software itself (role 0) do not end the first
pass. Any interviewer event without a valid time makes `timing_ok`
zero. A completed interview with no measured first-pass interval has a missing
`active_first_min`; one without answers takes its mode from its completion. Useful interview columns include `active_min`,
`active_first_min`, `span_min`, `sessions`, `ans_med_s`, `ans_p90_s`,
`fast_share`, `night_share`, `churn`, `started`, `primary_interviewer` and
`last_editor`. Read variable labels to distinguish first-pass from total metrics.

Initial CAPI preload answers remain in history but are excluded from fieldwork
counts and timing. Documented interviewer roles are used by default; supervisor,
HQ and API traffic is excluded. Unknown legacy codes use a Completed-event
fallback. If there is no role column, role exclusion is unavailable. `allroles`
explicitly broadens the role scope; it does not make preload or unreliable timing
valid. CAWI, mixed-mode and unknown-mode histories suppress the relevant
mode-dependent timing signals.

| `timing` option | Meaning and default |
| --- | --- |
| `by(interview)` | Default; one row per interview |
| `by(question)` | First-pass question timing, sorted slowest first; requires question identities in event parameters |
| `by(interviewer)` | Pooled actor timing, sorted fastest first; for a fair comparison of interviewers use `flags, by(interviewer)` |
| `by(assignment)` | One row per assignment; needs an export from server 26.07 or later, otherwise r(2000) |
| `by(language)` | One row per questionnaire language; `(not switched)` is work before any change of language |
| `gapmins(#)` | Finite positive gap limit in minutes; default `30` |
| `fastsecs(#)` | Fast-answer cutoff; default `2`, accepted range `0.5`–`10` in steps of `0.5` |
| `allroles` | Include other roles; absent by default |
| `vars("patterns")` | Space-separated variable names or wildcard patterns for question timing; no restriction of whole-interview metrics and ignored for interviewer timing |

Answer speed concerns newly reached question instances within the same actor and
session. Repeated taps on the same question are not counted as new fast reaches.
Night work uses device-local 22:00–05:59; missing, changing or atypical offsets
limit interpretation.

`n_invalid` counts the validation errors that reached the server. Tablets normally send
these only from the last completion on, so do not compare interviewers on it. It is
missing for reduced exports.

## Six Stata flags and safe threshold iteration

| Flag | Default rule and relevant support |
| --- | --- |
| `f_speed` / S | Median answer gap below `fastsecs(2)`; at least 10 timed answers |
| `f_burst` / B | Longest fast run at least `burstrun(8)`; at least 10 timed answers |
| `f_short` / T | Completed interview with first-pass active time below `minactive(5)` minutes |
| `f_night` / N | Night share above `nightshare(0.25)`; at least 10 timed answers and usable local timing |
| `f_churn` / C | Answers removed by the interviewer divided by answers set, above `churn(0.20)`; at least 10 supporting answers; not for web interviews |
| `f_outlier` / Z | Absolute robust z-score of log first-pass active time above `zcut(3.5)`; completed interviews only; requires at least 10 of them and nonzero median absolute deviation |

When an answer switches other questions off, the software removes their answers at the
same moment. These removals (`n_removed_auto`) are not counted in churn. In files with
whole seconds, an interviewer's own removal in the same second is also left out.

Standalone S/B/N/C use the deterministic primary actor's metrics, with timing and
mode safeguards. Duration flags use interview-level first-pass duration. The
interactive report scores contributors separately and has additional signals;
its queue is not simply `n_flags` sorted descending.

`flags` accepts `gapmins()`, `fastsecs()`, `allroles`, all six threshold options
shown above, `by()`, `mininterviews()`, `rank()`, `top(15)`, `saving("file.dta")` and `replace`. `top()` controls printed
lists, not the saved population. `minactive()`, `churn()` and integer `top()` must
be nonnegative; integer `burstrun()` and `zcut()` must be positive;
`nightshare()` must be between zero and one. Churn is a ratio and may exceed one.
The accepted compatibility option `burstshare(-1)` is deprecated: values `-1`
or `0`–`1` are accepted, but B is defined by `burstrun()`, not by that share.

On loaded events, omitted timing settings mean `gapmins(30)` and `fastsecs(2)`.
On an existing compatible interview timing/flags table, omitted settings inherit
the cached values. Changing either setting, or adding `allroles` to a table built
without it, requires reloading events. Rerunning `flags` alone does not remove an
existing all-role scope; reload events to return to interviewer-only timing.

With loaded events the table also holds signals that are **not** in `n_flags`: `peer_ratio`
(time compared with other interviewers on the same questions), `peer_questions` and
`flag_peer`; and `gps_n`, `gps_mock`, `gps_network`, `gps_recorded`, `gps_by_source` and
`note_gps_mock`. `r(n_peer)`, `r(n_peer_assessed)`, `r(n_gps)`, `r(n_gps_mock)`,
`r(n_gps_network)` and `r(n_gps_recorded)` give the totals. The GPS counts are missing when
the export does not record the source. `flags, by(interviewer)` prints and returns the same totals.

```stata
use "C:/survey/output/events.dta", clear
suso paradata flags, fastsecs(3) gapmins(20) minactive(4)

* Reuse cached 3-second / 20-minute timing; change only flag thresholds.
suso paradata flags, minactive(6) burstrun(10) churn(0.30) top(20)

* Reload before changing the timing calculation itself.
use "C:/survey/output/events.dta", clear
suso paradata flags, fastsecs(2) gapmins(30)
```

### Compare interviewers

`flags, by(interviewer)` leaves one row per interviewer. Somebody with 1 flagged interview of
1 has a share of 100 percent, but says less than 12 flagged of 40. The table therefore
uses a 95 percent range, which is wide when there are few interviews.

```stata
use "C:/survey/output/events.dta", clear
suso paradata flags, by(interviewer) mininterviews(10)
```

| `flags` option | Meaning and default |
| --- | --- |
| `by(interview)` or `by(interviewer)` | One row per interview (default) or per interviewer |
| `mininterviews(#)` | Interviews that an interviewer needs for a rank and a test; default `10` |
| `rank(fair)` or `rank(share)` | Order by the lower end of the range (default), or by the plain share as before v1.8.0 |

| Column | Meaning |
| --- | --- |
| `rank`, `note` | Place in the list; interviewers with too few interviews come last without a rank |
| `n_interviews`, `n_flagged`, `flag_share` | Interviews, flagged interviews and their share |
| `share_low`, `share_high` | 95 percent range of the share (Wilson) |
| `rate_others` | Share of all other interviewers together |
| `p_higher`, `higher` | One-sided Fisher exact test against all others; `higher` = 1 when the share is higher than expected after the Benjamini-Hochberg correction at 5 percent for the number of interviewers |
| `too_few` | 1 when there are fewer than `mininterviews()` interviews |
| `w_*` | Workload: interviews checked and left out, working days, largest day, interviews inside another one, quick starts, with lists of the interviews |

`r(n_interviewers)`, `r(n_higher)` and `r(n_too_few)` give the numbers. *Higher than expected* is
a reason to read the interviews, not a finding: a difficult region or large firms can raise the share of a
careful interviewer. The [report page](Reports-and-Data-QC.md#compare-interviewers) shows the same comparison for all
its signals, so its numbers can differ from `flags`, which uses the six flags only.

## Questionnaire metadata with `qx`

```stata
suso paradata qx, file("C:/survey/questionnaire.html") ///
    saving("C:/survey/output/questionnaire_metadata.dta") replace
```

`file()` is required and must be a Survey Solutions questionnaire preview HTML.
`saving()` is optional; `replace` permits overwriting it. Parsing uses the Java
backend locally. Metadata includes variable names, section/subsection, question
text/type, inherited enabling conditions, validation metadata and complete option
values. `r(nq)` reports the parsed row count. `qx` replaces the data in memory;
reload events afterward. Passing `qx("...html")` to an analysis command handles
metadata loading internally; a prior standalone `qx` call is unnecessary.

## Removal history with `skips`

Every maximal consecutive same-actor run of `AnswerRemoved` events is a history,
including singletons, pairs, runs without a nearby answer and runs with missing
timing. A *compact* history is a prioritization subset: at least `cascade(3)`
removals, all timed within `window(60)` seconds, and a question-named preceding
or following `AnswerSet` within the window. Changing this threshold does not
erase histories outside the compact subset.

Questionnaire conditions can establish that a removed question depends on a
nearby answer variable. That is context, not proof that the answer caused the
removal. Later events distinguish reanswered, still-removed and unknown states.
`data()` plus `qx()` adds final-export checks: blank but enabled, expected blank,
answered, disabled but answered, or not evaluable. A past removal is not evidence
that the current answer is empty. Unsupported or ambiguous export shapes remain
not evaluable. The conditions of all groups and rosters around a question count; the
rules for unanswered questions are in [Missing values and questionnaire
logic](Reports-and-Data-QC.md#missing-values-and-questionnaire-logic). The texts never show a
GPS position.

When a condition cannot be evaluated, the exported cell can settle it. Survey Solutions
writes a missing code (`-999999999` or `##N/A##`) for a question that was asked and not
answered, and leaves the cell empty when it was not asked. suso uses an empty cell only
when the same question has a missing code somewhere in the file. `r(nsettledbycell)`
counts these cases; evaluated logic always comes first.

```stata
use "C:/survey/output/events.dta", clear
suso paradata skips, qx("C:/survey/questionnaire.html") ///
    data("C:/survey/main.dta") cascade(3) window(60) ///
    misscodes(-999999999 -9) full top(15) ///
    saving("C:/survey/output/removals.dta") ///
    messages("C:/survey/output/removal_review.txt") ///
    html("C:/survey/output/removal_review.html") replace
```

| `skips` option | Meaning and default |
| --- | --- |
| `cascade(3)`, `window(60)` | Compact threshold: integer at least 1; finite positive seconds |
| `top(15)` | Nonnegative printed interview-list limit; does not truncate the HTML inventory |
| `qx("file.html")` | Optional question wording and enabling-condition relationships |
| `data("main.dta")` | Optional final-export evidence and current/final status |
| `vars("patterns")` | Retain complete histories matching affected variables or bounded adjacent answer variables; applied after histories are constructed |
| `allroles` | Expand the default interviewer-role removal inventory |
| `saving("file.dta")` | Save the interview-level removal table |
| `detail("file.dta")` | Save one row per removal history, with `n_final_bycell` and `wl_final_bycell` for blanks settled by the exported cell |
| `messages("file.txt")`, `html("file.html")` | Write review text and an interactive removal page |
| `full` | Print up to `top()` detailed cases and write case-by-case detail to the message file; without it the file says that the detail is left out |
| `misscodes(numlist)` | Replace the default numeric missing list `-999999999`; see [missing-value policy](Reports-and-Data-QC.md#missing-values-and-questionnaire-logic) |
| `hqurl("https://server/workspace")` | Override the configured workspace root for browser review links |
| `replace` | Allow replacement of requested output files |

Distinguish raw removal events, histories, compact histories and affected
question-history units. For example, `r(nhistories)` and `r(nremovalevents)` cover
the focused inventory, while `r(ncascades)` and `r(nwiped)` remain compact-only.
Results ending in `_global` refer to the role scope before `vars()` focus.
The HTML separates cases needing verification from resolved history. Resolved
means the automated final-state rules are satisfied; it is not a human sign-off.

## Source, examples and checks

- [Command implementation](../suso.ado) and [installed help](../suso.sthlp).
- [Illustrative removal preview](../examples/preview/skips.html); it is a source-template example, not your survey's results.
- [Reports and Data QC](Reports-and-Data-QC.md) for the report-building commands and back-checks; [Troubleshooting](Troubleshooting.md) for load, schema and output errors.
