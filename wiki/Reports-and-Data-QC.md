[Wiki home](Home.md) · [Paradata analysis](Paradata-Analysis.md) · [Command reference](Command-Reference.md)

# Reports and Data QC

Build reports from a full paradata export and, when available, the matching
questionnaire preview HTML and one-row-per-interview main `.dta` export. The HTML
contains derived QC information and runs offline. Its findings are review
priorities; confirm the interview, questionnaire version and final answers before
acting on a signal. The [methods note](../METHODS_v1.8.0.md) gives the exact rules, and the
[changelog](../CHANGELOG_LOCAL.md) says which results changed in v1.8.0. A report made
with an older version keeps the older rules: make it again.

Use `report` for interactive behaviour review, `check` for final-data checks, and
`suite` to place Behaviour, Skips & removals and Data QC in one file. `report` and `suite`
can also write a list of interviews to [check again by phone or visit](#back-checks). The standalone
`skips` command and the load/timing lifecycle are described in
[Paradata analysis](Paradata-Analysis.md).

## Review dates, question order and short interviews

The review list places **Date** after **Reason for review** and opens newest
first. Click Date for oldest first. The date is the first dated interviewing
activity in canonical event order during the first pass, using the same event's
local date when available and labeled UTC otherwise. It is not the last edit or
the captured answer to an interview-start question. Missing dates stay last.
Within a date, known UTC start times sort before unknown times, then by time and
stable interview ID. Legacy local timestamps without an offset do not claim a
UTC instant. Dates always describe the whole interview even under actor filters.

With the matching **`qx()`** preview HTML, **Question-order deviations** compares
first field answers to questionnaire positions. A first answer at an earlier
position than the highest position already reached produces a **Watch** signal
with the two variables and the responsible actor. The count is the number of
such first answers, not all possible reversed pairs.

The check counts each base variable once per interview across roster instances.
Later edits, removals/reanswers, repeated roster rows and work after the
interview left the tablet do not become new first answers. A question answered
before its first field answer (an API, HQ or interviewer preload, or a
supervisor answer) is not a newly reached question, so editing a preloaded
answer late is not a deviation. Work after a same-interviewer tablet restart is
first-pass work and is assessed. Skipping a question alone is not an error.
Legitimate branching may cause a later return, so review evidence in context.
This check does not evaluate a complete legal path through questionnaire logic.

Missing/duplicate questionnaire positions are unmapped. Equal event-order values
are treated as a group, with no inferred ordering within that group; a question
repeated inside one group (roster rows) has that group as its first position.
When any event of an interview carries an order, an answer without one cannot be
placed and is excluded (counted as ambiguous). Only interviews with no event
order at all use the file sequence, and only with corroborating, non-reversing
UTC timestamps; a row without a usable time does not split an equal-time group.
In the review list, Watch-level order evidence is listed after Verify-level
behaviour evidence, so the first reason shown matches the priority. The detail panel
discloses unavailable or partial coverage; no mapping is not a clean pass.
Exported coverage counts describe the whole interview, while deviations and
evidence follow the selected actor.

Use **Review checks** to select order deviations, short interviews, either
condition, or both conditions. **Short** uses first-pass active minutes strictly
below **Min first-pass active min**; equality is not short. Zero disables the
short check. Missing duration or incomplete mode evidence is not classified as
short; nor is a completed interview without any measured first-pass interval, a
completed CAWI or unknown-mode interview without answers, or an interview whose
interviewer events lack a valid time. Calculations retain numeric precision until
display, including values just below and above a threshold, and the evidence never
displays a below-threshold duration as the threshold itself. The review CSV
follows the same filter and date order as the list.

When an interviewer completes an interview and restarts it on the tablet before
any supervisor or headquarters action, the work after the restart is first-pass
work for every check above. The restart stays visible as a **Watch** note:
*Interviewer completed the interview, restarted it on the tablet N time(s) ...*,
which counts the edit events and distinct questions and separates changed
values, first-time answers, identical re-entries and removals, with a trace. The
review CSV carries the same counts (`restart_*` columns), and the
outside-cycle post-completion note carries the same breakdown
(`post_completion_field_*` columns).

Event history offers **Top** and **Back to review** controls. Returning preserves
the list's filters, page and interview selection. **No Responsible Actor** is
unchecked by default and can be selected to include events lacking an actor.

## Reading speed, worked backwards and GPS checks

Added in v1.7.43. All three work with any Survey Solutions questionnaire; where a
questionnaire or language cannot support a check, the report says "not
assessed" rather than guessing. Each appears in the evidence panel under its own
heading with a compact table and a collapsed **About this check**.

**Reading speed (signal R, pace domain)** needs `qx()`. For each question whose
type is read aloud (not GPS, picture, audio, barcode, area, a current-time stamp
or a calculated variable), suso counts its *readable words*: the question text
without the leading code (`Q1.`, `A.2.`, `b.`) and without runs of two or
more ALL-CAPS words, which Survey Solutions questionnaires use for interviewer
instructions such as `INTERVIEWER: READ OUT`. Questions with at least 8 readable
words get a minimum time of words / 3.5 seconds (210 words a minute, faster than
normal reading aloud). A first-pass, newly reached, timed CAPI answer is
*unread* when it is faster than that minimum **and** faster than the 5th
percentile of other interviewers' answers to the same question (at least 20
needed; otherwise not assessed). R is raised for an interviewer with at least 10
assessed answers, 25% or more of them unread. The evidence lists up to five of
the fastest examples (question, readable words, minimum time, answer time and
the peers' 5th percentile).

| Limit | Behaviour |
| --- | --- |
| Scripts written without spaces between words (Chinese, Japanese, Thai, Lao, Khmer, Myanmar, Tibetan) | Question not assessed |
| Scripts without letter case (Arabic, Hindi, Hebrew, ...) | Every word counts; the peer test still protects |
| Preview language differs from the language read in the field | Words of the preview are counted; the generous rate absorbs the difference |
| Instructions written in mixed case | Counted as words; the peer test still protects |
| Web (CAWI), mixed or unknown mode | Not assessed, as for the other timing signals |
| Large-survey mode | Counts kept; examples omitted |

**Worked backwards (order domain)** uses the same first answers as the
question-order check, with the same handling of restarts, preloads, ties and
missing event orders. A *part* starts where the interviewer jumped back to an
earlier question and ends at the next jump back or when the interviewer moves
past the furthest question already reached. Parts of fewer than 3 first answers
(usually a question enabled late) are ignored. Three or more parts in a row,
each started earlier in the questionnaire than the one before, raise the signal,
for example `D. HOUSING → C. INCOME → B. EDUCATION`.
Doing deferred sections in their normal order is not flagged. Parts are named by
sub-section, else section, so the check also works for questionnaires whose
chapters are sub-sections of one section, and for questionnaires without
sections. The interviewer may simply have returned to skipped questions; the signal
is a reason to look, not a finding. The enumerator table adds a **worked backwards**
column: interviews worked backwards, with the mean number of backward jumps per
primary interview.

**GPS checks** read GPS answers (`latitude,longitude[accuracy]altitude`) from the
event parameters, with or without `qx()`:

| Check | Rule | Priority |
| --- | --- | --- |
| Impossible travel | One interviewer's consecutive GPS captures in two interviews are at least 1 km apart after subtracting both reported accuracies, at more than 100 km/h | Location risk domain |
| Repeated location | The interview location point is within 20 m of another interview captured 12 or more hours apart | Watch only |
| Same-day close points | Within 20 m, under 12 hours apart (markets, buildings, compounds) | Context only |
| Close points, time unknown | Within 20 m, but one capture has no usable time (`gps_near_unknown`) | Context only |
| Low accuracy | Reported accuracy worse than 50 m | Information only |
| Mock position | The tablet says that a program, not its own receiver, gave the position | Watch only |
| Network position | The position came from the mobile network or wireless networks | Information only |

The location point is the last valid capture of `gpsvar()`, or of the only GPS
question asked outside a roster. With several such questions and no `gpsvar()`,
repeated location is not assessed and the console says so; a roster question
cannot be the location. The HTML carries distances, times, speeds and the other
interview's ID, never coordinates; where a location answer was changed it says "(location, not
shown)".

Servers from 26.09 record the source of a position; for older files the page says "not
recorded", which is not the same as none. An external GPS receiver is reported as mock too, so
ask first which device was used. The settings of the workspace decide whether mock
positions are accepted at all.

## Compare interviewers

The **Enumerators** view has one row per interviewer. New in v1.8.0:

- **95% range** beside the share of flagged interviews. It is wide when there are few interviews.
- **Order.** The table is sorted by the lower end of the range, so 1 flagged of 1 no longer stands above 12 of 40.
  Interviewers with fewer interviews than **Rank from (interviews)** (10, or `mininterviews()`) come last without a rank.
  **Order by: Flag share** gives the old order.
- **Higher than expected.** More interviews were flagged than chance explains, compared with all other
  interviewers together: a one-sided Fisher exact test, corrected for the number of interviewers
  (Benjamini-Hochberg, 5 percent). The heading says how many there are. Now and then chance alone marks somebody, and a difficult
  region is a good reason too. Look at the interviews before you talk to the person.
- **Workload.** *Largest day*: the most interviews completed on one day, marked when it is unusual in this survey (at least 10 working days are needed).
  *Inside another*: interviews answered completely while another one of the same person was in progress. *Quick start*: interviews begun within 2 minutes after the
  last answer of the one before. Two firms in one building can give the same picture. Browser interviews, wrong clocks and interviews with fewer than 20 answers are left out.
- **Approvals by supervisors** shows how many interviews were approved without being opened by a supervisor since the approval before. Work in
  Headquarters is not in the paradata, so a supervisor who reads interviews there appears here too.

Workload and approvals are information: they change no signal and no priority, and always cover the whole survey, not the current filters.

**Faster than peers (P)** compares the time of an interview with the usual time of the *other* interviewers on the same questions. Below 35 percent of it, the signal is raised.
A question counts when at least 2 others gave 10 or more timed answers to it, and an interview needs 10 such questions; otherwise the page says "not assessed". A survey needs at least three named
interviewers for this.

With one enumerator chosen, the tile *median active min* still covers whole interviews, including the work of colleagues in them. The table shows the time of this person alone.

`suso paradata flags, by(interviewer)` prints the comparison in Stata; see [Compare interviewers](Paradata-Analysis.md#compare-interviewers).

## Hover over a variable to read its question

Supply the matching questionnaire preview with `qx()` when generating a report
or suite. Hover over, or focus with the keyboard, a displayed variable name to
read its question text. Labels come from the supplied HTML questionnaire and
remain embedded in the offline report. The mapping covers the questionnaire,
including questions with no first-pass timing observation and roster instances.

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata report, qx("C:/survey/questionnaire.html") ///
    saving("C:/survey/behaviour.html") replace
```

Raw-history views use the same labels after you select a local paradata file.
When a variable is absent from the supplied questionnaire, the report displays
an explicit unavailable-label message. Use the questionnaire version that
matches the event data. Text is displayed as text, never executed as markup or
questionnaire logic. Existing report files must be regenerated to receive this
feature.

## Investigate pauses and interview time anomalies

The review queue now gives **Investigate** priority to explicit pause and
interview-clock evidence. Its evidence panel and CSV identify the observed
condition and actor, rather than asserting intent or misconduct. These checks
are distinct from the nine adjustable behaviour signals and the six standalone
Stata flags.

- A pause that the tablet recorded during active fieldwork is listed with its length.
  A normal terminal pause alongside completion is excluded. A pause lasting
  at least 60 seconds before completion is still listed for review.
- A pause that the *software added later*, because the interview was left without one, is never
  evidence. The page lists it as information, with the true length of the interruption.
- An interview end time earlier than its corresponding start time is listed
  explicitly.
- A change of at least 60 seconds to a recorded interview start or end is
  listed when the immediately preceding capture was by the same known actor.
  Identical captures and smaller adjustments are excluded.

A tablet that goes to sleep records a pause too. If short pauses fill the list, count long ones only. `pausemins(30)` makes
pauses of 30 minutes or more a **Watch** note, and shows shorter ones and those without a known length as information. Without the option every
recorded pause means Investigate. The rule in use stands above the list, and **Pause: Watch from min** under *Advanced
thresholds* changes it on the page.

```stata
suso paradata report, qx("C:/survey/questionnaire.html") pausemins(30) ///
    saving("C:/survey/behaviour.html") replace
```

For different questionnaires, explicitly choose the two variables on `report`
or `suite`:

```stata
suso paradata report, qx("C:/survey/questionnaire.html") ///
    startvar(start_time) endvar(end_time) ///
    saving("C:/survey/behaviour.html") replace
```

Use the variable names from your questionnaire. Supply both options together;
they must be distinct, single variable identifiers, with the same case as the
paradata. This explicit pair overrides automatic detection and also works
without `qx()`; the questionnaire remains necessary for hover wording. If a
selected variable has no observed capture, the report discloses that limit.

With neither option, the supplied questionnaire's question types and wording
help identify interview start and end fields. Ordinary business dates, such as a financial-year end or
a scheduled callback, are not treated as interview clocks. Missing timestamps
and incompatible time bases cannot establish a reversed interval. Timezone
offsets are handled explicitly; a local-time/UTC display difference alone is
not a signal. Without questionnaire metadata, automatic start/end comparison
requires a single recognized pair per interview. Choose the variables explicitly
when multiple clock pairs are present.

Check the event order and surrounding answers before deciding what happened.
A legitimate break or correction can still warrant a follow-up. Selecting any
interview in **What needs attention**, including an even-numbered row, highlights
all its cells and opens that interview's evidence.

## Build a local suite

Assume these files exist under `C:/survey`: full `paradata.tab`, matching
`questionnaire.html`, and `main.dta`. The main export needs `interview__id`;
report joins expect nonblank string IDs. Use the main export rather than a
multirow roster file. Standard `interview__status` and `assignment__id` enrich
status controls and assignment links. In this example, `region` and `sector`
are numeric fields in the main export; omit or replace them for your survey.

```stata
capture mkdir "C:/survey/output"
suso paradata load, file("C:/survey/paradata.tab")
suso paradata suite, qx("C:/survey/questionnaire.html") ///
    data("C:/survey/main.dta") filters(region sector) ///
    misscodes(-999999999 -9) ///
    saving("C:/survey/output/qc_suite.html") replace
```

Open the generated HTML in a browser, or use the clickable path printed by
Stata. `suite` restores the loaded event dataset after building its pages.
Without `data()` it builds Behaviour and Skips and shows an explanation in place
of Data QC. `qx()` is optional if `data()` is absent; supplying `data()` requires
`qx()` because the Data QC tab needs the questionnaire. Without `data()`, the options
that work on it (`if`, `status()`, `filters()` and `misscodes()`) are refused. `data()`
must hold one row per interview.

## `report`: Behaviour HTML and an interview QC table

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata report, qx("C:/survey/questionnaire.html") ///
    data("C:/survey/main.dta") filters(region sector) ///
    vars("employment* sales*") gapmins(30) fastsecs(2) ///
    saving("C:/survey/output/behaviour.html") ///
    title("Fieldwork review") replace
save "C:/survey/output/behaviour_qc.dta", replace
```

Unlike `suite`, `report` leaves a combined interview-level QC table in Stata.
It contains timing metrics, default `f_*` flags, removal counts and additional
workflow/actor fields. Browser threshold changes and filters operate inside the
HTML; they do not rewrite this Stata table or its stored results. Reload the
original events before another event-based analysis.

Before it starts, the command checks that the output files can be written; an old report
stays until the new one is finished. If only the last step fails, the finished page is
kept beside it as `<name>.new.html`. Rows of the same interview with different values of
`interview__status` or a filter variable stop the command with r(459). Data without any
interviewer answers stop with r(2000).

| Public `report` option | Meaning and default |
| --- | --- |
| `saving("file.html")` | Default `suso_paradata_qc.html` in Stata's working directory. Names that end like a data or office file (`.xlsx`, `.dta`) are refused, and so is the file in `qx()` or `data()` |
| `replace` | Permit replacement of the report |
| `title("text")` | Default `Paradata QC report`, with configured workspace appended when present |
| `qx("file.html")` | Full variable hover text, interview-clock identification, design order, section mapping and removal relationships |
| `startvar(name)`, `endvar(name)` | Explicit interview start/end pair; supply both together to override detection |
| `data("main.dta")` | Optional final answers, current status, assignment mapping and filter values |
| `filters(varlist)` | Numeric final-data variables for live variable/value controls; requires usable `data()` values |
| `vars("patterns")` | Space-separated question-name/wildcard focus for question and removal detail; does not restrict whole-interview risk |
| `gapmins(30)` | Positive finite timing gap limit, in minutes |
| `fastsecs(2)` | Answer-speed cutoff, `0.5`–`10` seconds in half-second steps |
| `allroles` | Broaden default interviewer-role scope |
| `cascade(3)`, `window(60)` | Compact-removal threshold: integer at least 1 and finite positive seconds |
| `litecap(15000)` | Nonnegative integer threshold controlling detailed hour/gap payloads |
| `hqurl("https://server/workspace")` | Override the configured workspace URL for review links |
| `misscodes(numlist)` | Numeric missing-value policy; default `-999999999` |
| `gpsvar(name)` | GPS question recording the interview location; needed only with several GPS questions outside rosters |
| `pausemins(#)` | Minutes (0 to 10080) from which a recorded pause is a Watch note; left out, every recorded pause means Investigate |
| `mininterviews(10)` | Interviews that an interviewer needs to be ranked and compared, 1 to 1000 |
| `backcheck("list.xlsx")` | Also write a list of interviews to check again, as `.xlsx` or `.csv`; see [Back-checks](#back-checks) |
| `top(10)`, `random(5)` | Percent of the interviews with the strongest signals, and percent of the others chosen at random; only with `backcheck()` |
| `seed(#)` | Repeats the same random choice, 0 to 2147483647; only with `backcheck()` |
| `skiphtml("file.html")` | Also write the page of removed answers, as `skips, html()` does |
| `skiptop(15)` | Printed-list limit for the removed answers |

There is no `if` qualifier on `report`. For an intentionally narrower event
population, prepare a complete event stream for the intended interviews before
building the report; do not drop intervening events to focus particular questions.
Use `vars()` for question focus and browser controls for the supported live scopes.

### Nine behaviour signals versus six Stata flags

The HTML exposes S (sustained speeding), B (fast-answer streak), T (short completed
duration), N (night work), C (answer churn), Z (robust duration outlier), P (faster
than peers on the same questions), O (the same actor answering different
interviews in the same minute) and R (reading speed). P, O and R extend the six
flags produced by the standalone `flags` command. Worked backwards and
impossible GPS travel are risk domains of their own; repeated GPS location is a
Watch note. The table left by `report` carries `read_assessed`, `read_unread`,
`flag_read`, `back_parts`, `back_jumps`, `flag_backwards`, `gps_*`,
`flag_gps_travel` and `note_gps_near` at the build-time rules; new are `timing_pauses_added`,
`gps_mock`, `gps_network`, `gps_recorded`, `gps_by_source`, `note_gps_mock`, `peer_ratio`,
`peer_questions`, `flag_peer` and `verr_detail` (open validation errors with question, roster row and
condition number as in Designer). Same-minute activity is a screening measure, not
proof of simultaneous interviewing.

The review queue also uses workflow and final-state evidence. It groups cases
into Investigate, Verify and Watch. Contributors are scored separately; an
interview inherits its strongest contributor or interview-level workflow priority.
Signals from different actors are not combined into a stronger accusation.
The evidence panel identifies the relevant actor, measures and comparison group.

Use Standard, Lenient or Strict presets or the HTML threshold panel to explore
sensitivity. Report/suite command options set timing and removal build settings;
they do not accept the standalone flags options such as `minactive()` or
`burstrun()` as report-building arguments. The browser provides those behaviour
threshold controls.

The normal queue shows review signals. Search can also find interviews with no
active signal, and the No active signals priority lists those records. Changing
the selected population can change the duration benchmark and clear a signal
without removing the interview from the data. The evidence panel's filter values
come from the `data()` snapshot used when the report was built.

### Question timing, section timing and CSV

With `qx()`, question timing follows the preview's questionnaire order among
observed questions. Roster instances share their base-variable position; questions
absent from the preview follow alphabetically. Without it, ordering uses the first
source-event position. Column headings allow diagnostic sorting; the order button
restores the design/default order without clearing filters.

Section timing offers first-pass work, later corrections or all activity. It sums
contributors within each interview before calculating section medians and P90;
only positive durations contribute to those quantiles. Unmapped time remains in
the totals. Section search does not change the overall scope denominator, and
`vars()` does not remove questionnaire sections from this page. Without `qx()`,
activity cannot be mapped to named sections.

Review CSV follows the displayed search, priority and data-filter scope across
all pages. Section CSV carries its displayed rows, selected period and filter
values. **Enumerators** and **Questions** have a CSV button too: all rows of the current
scope, in the order shown. Click a column heading, or press Enter on it, to sort; **Show
all** lists more than the first 30. Exporting a queue does not change the source data or
record a review decision.

CSV files keep Arabic, Urdu and accented names, and text that looks like a formula stays
text. Several signal codes in one cell are separated by `|`. `RESUBMIT_NO_CHANGE` means
that an interview was sent again without a change. The review CSV has seven new columns at the
end (peer questions, GPS source, added pauses, pause rule), and the enumerator CSV has 16.

The review search accepts an interview ID, key, name, status or assignment number;
`assignment:12` finds assignment 12 only. The case detail names the interview mode.
Threshold boxes refuse values outside their limits. The page prints with its thresholds
and scope and without the controls.

### Large-survey mode

When the number of interviews with qualifying field answers exceeds
`litecap(15000)`, detailed per-interview hour/gap vectors are omitted. Speed/share
and night-window controls then use build-time settings. Section timing retains
its supported filter detail. Fast streaks always retain their build-time cutoff,
even in full mode when the live speed/share control changes. `litecap(0)` requests
this lighter output for any nonempty qualifying population; raising the threshold
increases the potential HTML payload rather than making the calculations more
accurate.

## Local-file event history

The Behaviour page includes an event-history view. Select the matching extracted
`paradata.tab` there, let the browser build its local index, and enter an interview
ID or key (`12-34-56-78`). Part of a key gives suggestions. This reads the file locally; raw events are not embedded in the HTML and are
not uploaded. Sharing the HTML does not give its recipient the source event
file, which must be available separately to use this view.

The ID box also accepts `assignment: 12345` when `data()` supplied an assignment
mapping for report interviews. If it matches several interviews, select one;
their histories are not pooled. Actor, event-type and text filters narrow the
display. Choose the appropriate literal or quoted TSV format. Keeping the tab
open reuses the index; reloading requires selecting and indexing the file again.

Raw-history section timing includes all roles, including unnamed actors, and
calculates gaps before display filtering so hidden events do not create new
intervals. It offers all activity, the first pass and later work, using the same
first-pass boundary as Stata (through same-interviewer tablet restarts). This
can differ from the survey-wide fieldwork-role summary. Preloads, invalid
timestamps, long gaps and session/actor boundaries do not create work intervals.
Supply `qx()` at report generation for section mapping. The view explains the raw
parameters: GPS source and mode, failed validation conditions, interview mode and
device. The raw text stays visible.

Local times use each event's recorded offset. An event recorded with offset
`00:00:00` between events of the same responsible actor that share another offset
(seen on tablet `Restarted` events) keeps its UTC time; its local time uses the
shared offset, is marked `*` in every view, and does not open a new day/offset
rail. Its detail shows the recorded offset and a note. Events without an `order`
keep their file position between the nearest recorded orders, as in Stata.

## `check`: audit the final exported data

`check` reads the questionnaire and final data directly. It does not need loaded
paradata. Use it to assess current answers rather than infer them from historical
removal events.

```stata
* region is a field in main.dta, not necessarily in the loaded paradata.
suso paradata check if region==1, ///
    qx("C:/survey/questionnaire.html") data("C:/survey/main.dta") ///
    status(approved) misscodes(-999999999 -9) filters(sector) top(10) ///
    saving("C:/survey/output/question_checks.dta") ///
    html("C:/survey/output/data_qc.html") replace
```

| Public `check` option | Meaning and default |
| --- | --- |
| `if expression` | Optional restriction evaluated against the final `data()` before auditing |
| `qx("file.html")`, `data("main.dta")` | Both required |
| `status(approved)` or `status(numlist)` | Restrict the audit's input population; `approved` means codes `120 130`; absent means no command-level status restriction |
| `misscodes(numlist)` | Replace the default numeric list `-999999999` |
| `top(10)` | Nonnegative integer limit on printed question lists |
| `saving("file.dta")` | Optional question-level audit dataset |
| `html("file.html")` | Optional interactive Data QC dashboard; no HTML is written if omitted |
| `filters(varlist)` | Optional numeric final-data variables for embedded breakdowns |
| `replace` | Allow replacement of requested outputs |

The question-level result distinguishes answered disabled questions (`n_viol`),
answers while enablement is undetermined (`n_vund`), enabled but unanswered
questions (`n_imiss`), and single-select codes outside the full option list
(`n_bad`). It also distinguishes conditions evaluated, always-on questions,
unsupported conditions and questions not in the supplied file. A zero count among
evaluable questions does not certify unsupported or absent questions.

The result holds one row per entry of the questionnaire. `qstatus` is `evaluated`,
`always on`, `not evaluable`, `calculated` or `not in file`. *Calculated* marks calculated
variables, which are not questions and are in no count. A condition with a part that
cannot be translated is still used for the records where the other parts decide;
`n_noeval` counts the others, and these are in no other count. Multi-select, list and GPS
questions are read through their export columns (`n_cols`), such as `var__1`.

`n_exp_empty` and `n_exp_asked` compare the questionnaire logic with the marks that Survey
Solutions writes in the export: a missing code when a question was asked and not answered,
an empty cell when it was not asked. They are for information. Ignore them when missing
codes in `data()` were recoded after the export.

| Stored result | Meaning |
| --- | --- |
| `r(nhard)` | `r(nviol)` + `r(nvund)` + `r(nbadval)` |
| `r(nviol)`, `r(nvund)`, `r(nbadval)`, `r(nimiss)` | Answers on disabled questions; answers behind an unanswered gate; values outside the option list; enabled but unanswered |
| `r(nevaluated)`, `r(nnoteval)`, `r(npartial)`, `r(nalwayson)`, `r(nabsent)`, `r(ncalculated)`, `r(nquestions)` | Numbers of questions |
| `r(violvars)`, `r(vundvars)`, `r(badvars)`, `r(notevalvars)` | Question names |
| `r(N)`, `r(ninterviews)` | Records checked, and different interviews among them |

Use the main file with one row per interview. When an `interview__id` appears more than once, for
example in a roster file, a warning says that all counts are records, not interviews. The page shows only the name
of the data file, not its folder.

`check` stops with r(2000) when no record is selected, r(602) when an output exists and
`replace` is not given, and r(603) when the output folder does not exist or an existing file is
read-only. If the message says that `data()` has too many variables (r(900)), run `set maxvar` with a
larger number.

### Missing values and questionnaire logic

The default numeric missing code is `-999999999`. An explicit `misscodes()` list
replaces that list; include the default yourself if you still want it recognized.
The policy is applied on working copies, not written back to `main.dta`. Stata
numeric missing values remain missing. A text value such as `"-9"` remains text;
it is not made missing by `misscodes(-9)`. The canonical `##N/A##` string sentinel
is treated as missing after trimming and case normalization.

Questionnaire enablement combines the conditions of the section, of **every** group and roster around the
question, and of the question itself, using
true, false and unknown states. True OR unknown remains true; only an unresolved
final gate is unknown. Unsupported expressions are not guessed.

Unanswered questions follow the server (public source code, read on 24 December 2026):

| Part of a condition, with x or the multi-select m unanswered | Result |
| --- | --- |
| `x == 1`, `x.InList(1,2)`, `x.InRange(1,5)` | Not true |
| `x != 1` | True |
| `IsAnswered(x)` | False |
| `x > 3`, `x < 3`, and a text or date compared with `""` | Undetermined: shown for review |
| `m.Contains(1)` and also `!m.Contains(1)` | The server reports an error and switches the question off |
| `m.Yes.Contains(1)` of a yes/no question | False, without an error |
| `x.Value`, `x.Length`, or a text such as `7.5` read as a whole number | The server reports an error and switches the question off |

A part that suso cannot translate, or a question missing from `data()`, is unknown; only the records
that depend on it are left out. The complete rules are in [section 13 of the methods
note](../METHODS_v1.8.0.md#13-conditions-of-the-questionnaire). Use the
question wording and condition shown in the dashboard to review unresolved
logic, questionnaire-version changes, preloads or API writes. The audit evaluates
supported enablement and option-list checks; it is not a claim to execute every
Survey Solutions validation rule.

## `suite` options and population boundaries

`suite` accepts optional `if expression` and the following options:

| Option | Meaning and default |
| --- | --- |
| `saving("file.html")` | Default `suso_qc_suite.html`; names such as `results.xlsx`, and the file in `qx()` or `data()`, are refused |
| `title("text")` | Default `Survey QC Suite`, with configured workspace appended when present |
| `qx("file.html")`, `data("main.dta")` | Questionnaire optional unless `data()` is supplied; `data()` enables Data QC |
| `gapmins(30)`, `fastsecs(2)`, `allroles` | Same timing settings/ranges as `report` |
| `cascade(3)`, `window(60)` | Same compact-removal settings/ranges as `report` |
| `litecap(15000)` | Same large-survey threshold as `report` |
| `startvar(name)`, `endvar(name)`, `gpsvar(name)` | Same as for `report` |
| `pausemins(#)`, `mininterviews(10)` | Same rules for pauses and for the comparison of interviewers as `report` |
| `backcheck("list.xlsx", top(20) random(5) seed(1))` | Same list as `report`; the size of the list is written inside the option |
| `random(5)`, `seed(#)` | May also stand outside `backcheck()` |
| `top(15)` | Nonnegative printed-list limit forwarded to removal review and Data QC; no truncation of HTML case inventories. It is not the size of the back-check list |
| `misscodes(numlist)` | Shared numeric missing policy for final-removal checks and Data QC; default `-999999999` |
| `status(approved)` or `status(numlist)` | Command-level restriction of Data QC only |
| `filters(varlist)`, `vars("patterns")` | Live final-data breakdowns and question/removal detail focus, with the scopes below |
| `hqurl("https://server/workspace")`, `replace` | Workspace-link override and output replacement |

**A suite's Data QC population can differ from its Behaviour population.** For
example, this audits approved region-1 final records in Data QC while retaining
the loaded event population for Behaviour:

```stata
suso paradata load, file("C:/survey/paradata.tab")
suso paradata suite if region==1, ///
    qx("C:/survey/questionnaire.html") data("C:/survey/main.dta") ///
    status(approved) filters(region sector) vars("employment*") ///
    saving("C:/survey/output/region1_qc_suite.html") replace
```

| Scope control | Actual effect |
| --- | --- |
| Suite `if` and command `status()` | Restrict the final-data audit only; do not filter Behaviour events or final evidence supplied to removal review |
| `vars()` | Focus Behaviour question/removal detail and the Skip tab; preserve whole-interview lifecycle/risk and complete retained removal histories |
| Behaviour actor + current/final status | Intersect supported Behaviour scopes; actor and status synchronize with Skips |
| Behaviour variable/value control from `filters()` | Select a live final-data subgroup for supported Behaviour displays; does not automatically restrict the Skip tab |
| Data QC browser status or variable/value breakdown | Independent alternatives, not a joint status-by-variable cross-tabulation |

With `data()`, current/final status comes from `interview__status`; otherwise the
report uses the last recognized paradata workflow state. Empty actor/status
intersections remain empty. An actor with no first-pass answer events has an
empty question-timing view rather than survey-wide substitutes. The interface
states the supported scope where full intersections are unavailable.

`filters()` supports numeric fields with at most 20 distinct nonmissing values
per field and 40 in total. Missing, string or oversized fields are skipped with
messages. Data QC can skip an additional dimension if its complete count vectors
exceed the serializer budget. Missing values are unavailable, not zero.

Without a command-level status restriction, the Data QC HTML initially shows
fieldwork done: completed, rejected and approved records. Its browser selection
changes the displayed embedded counts; the Stata audit table still describes
the command-level population. Selecting a Data QC variable breakdown clears its
browser status breakdown, and vice versa. For a guaranteed intersection, restrict
the command population using `if`/`status()` before creating the dashboard.

## Back-checks

A back-check is a second look: somebody else calls or visits the respondent and compares the answers. suso chooses the
interviews and later counts what the checks found.

**1. Write the list.** Add `backcheck()` to `report` or `suite`:

```stata
use "C:/survey/output/events.dta", clear
suso paradata report, saving("C:/survey/output/behaviour.html") ///
    backcheck("C:/survey/output/backcheck.xlsx") ///
    top(10) random(5) seed(20261224) replace
```

Every interview that was completed at least once and not answered in a browser can be chosen. The column `sample` says why:

| `sample` | Interviews |
| --- | --- |
| `top` | The strongest signals: Investigate first, then Verify and Watch; 10 percent of all, or fewer when fewer have a signal |
| `random` | 5 percent of the others, by chance |
| `one per interviewer` | One more for each interviewer who has none on the list yet |

The same data and the same `seed()` give the same list. Without `seed()` suso takes one, prints it and returns it in `r(backcheck_seed)`.
`r(backcheck_n)`, `r(backcheck_top)`, `r(backcheck_random)`, `r(backcheck_each)` and `r(backcheck_eligible)` hold the numbers.
The list uses the settings of the command, such as `fastsecs()` and `pausemins()`; a limit that you change later in the browser has no effect on it.

**2. Make the checks.** Write `problem`, `ok` or `not reached` into the column `result`. Hide the columns `sample` and
`reasons` from the person who calls, so that nobody expects a certain result. The second sheet of the Excel file repeats this.
`replace` never replaces a list that already holds results: the command stops with r(602). Choose another name, or write
`backcheck("list.xlsx", overwrite)` if you really want to lose them.

**3. Read the results.** The data in memory stay as they are:

```stata
suso paradata backcheck, file("C:/survey/output/backcheck.xlsx")
```

| `backcheck` option | Meaning and default |
| --- | --- |
| `file("list.xlsx")` | The filled-in list, `.xlsx` or `.csv` |
| `problem(words)` | Your own words for a problem; default `problem` |
| `ok(words)` | Your own words for no problem; default `ok` |
| `unreached(words)` | Your own words for no contact; default `not reached` and `no contact` |

For each group the command shows how many interviews were checked and the share with a problem, with a 95 percent range:
`r(n)`, `r(n_checked)`, `r(top_share)`, `r(random_share)`, `r(each_share)` and others, and the matrix `r(results)`. An unknown word in `result` or an interview that is on the list
twice stops it with r(459).

Read the *random* group first: it tells how common problems are among interviews without a strong signal. When *top* is not clearly
higher than *random*, the signals do not find the problems of this survey. Do not add the groups up to one share, because they were
chosen in different ways.

## Headquarters links and sharing

`report`, removal HTML and the corresponding suite tabs can show Open interview
links using the configured server/workspace. `data()` with `assignment__id` adds
Open assignment links. Use `hqurl("https://server/workspace")` when generating
offline with an explicit workspace root. The target must be a plain HTTP(S)
workspace URL. Credentials and API tokens are not included in the HTML; links
use the browser's existing Headquarters session.

The report contains interview-level QC information, wording and any embedded
filter values. Share it under the same access rules as the underlying survey.
Its normal offline controls need no internet; following a Headquarters link is
a separate browser request to that server.

## Source, examples and checks

- [ADO report and audit implementation](../suso.ado) and [Stata help](../suso.sthlp).
- [Illustrative suite](../examples/preview/paradata-example.html), [section timing](../examples/preview/section-timing-example.html), [local-history timing](../examples/preview/history-timing-example.html) and [filter/search example](../examples/preview/filter-search-example.html). These previews use illustrative payloads, not Stata-calculated results for a real survey.
- [Section timing regression](../tests/section_timing_regression.js) and [Data QC regression](../tests/baseline/dataqc_engine_regression.js).
