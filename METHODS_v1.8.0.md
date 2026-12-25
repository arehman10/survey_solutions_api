# Methods of suso v1.8.0

This note gives the exact rule behind every calculation that is new or changed in v1.8.0, and the unchanged
rules that they depend on. Program names are those in `suso.ado`, so a rule can be found and checked in the
code. The changelog says what the changes do to results: [CHANGELOG_LOCAL.md](CHANGELOG_LOCAL.md).

**How to read the results.** Paradata show when something happened on a tablet, not why. Each signal below has
ordinary explanations: a short interview can be a small firm, a fast answer can be a question answered earlier in
the conversation, a night interview can be an appointment. A signal says which interviews to look at first. It is not
proof that an interview or an interviewer did something wrong.

**Where the cut-offs come from.** Rules that follow how Survey Solutions works (for example which removals are
made by the software) are marked *server rule*. They were read in the public source code of the server and tested
on made-up files. Cut-offs marked *convention* were chosen for this package. They are not a published standard, and nobody has measured
how often they mark honest work. Section 15 lists all of them.

Contents: 1 Reading the event file · 2 Clock and time · 3 Who did what · 4 First pass · 5 Working time ·
6 Timing table · 7 Flags · 8 Report signals · 9 Priority in the review list · 10 Interviewers, workload and supervisors ·
11 Back-check list · 12 Removed answers · 13 Conditions of the questionnaire · 14 Data check, and server lists ·
15 Conventions and sources

## 1. Reading the event file

Programs: `_suso_para_load`, `_suso_para_source`, `_suso_para_prep`, `_suso_para_parse`, `_suso_para_rejoin`,
`_suso_para_upgrade`.

- **Which file.** `load` accepts `.tab`, `.zip` or a folder. When several `.tab` files are found and none is named
  `paradata.tab`, it stops with r(459) and names them. An event file with a header and no events gives r(2000); the
  data in memory stay. A row without `interview__id` gives r(459).
- **What the export says about itself.** `export__readme.txt` tells whether all events or only the reduced set
  were exported; `export__info.json` tells the server version. Messages appear for a reduced export, times in whole
  seconds (servers before 23.09), event orders that do not run 1, 2, 3, `timestamp` instead of `timestamp_utc`
  (before 20.09), Completed events without an interviewer role (before 21.01) and interviews without
  InterviewCreated (before 21.09). None of these stops the command.
- **Missing event order.** An empty order is placed between its neighbours in the file.
- **Layout of `parameters`** (*server rule*). Answers: `variable||value||roster address`. Removed answers:
  `variable||roster address`. Comments: `variable||comment||roster address`. Failed validation:
  `variable||roster address||numbers of the failed conditions, from 0` (servers from 23.09). GPS answers from servers
  26.09 carry two more parts, the source and the mode of the reading, which are not part of the value; either can be empty. A value may contain
  `||`; the roster address is the text after the last `||`, and only when it is a list of codes.
- **Data saved with an older suso.** Event files saved with v1.7.43 are read again from their text columns, also when they were
  appended to newly loaded events, and suso asks to save them again. Files without the columns that say whether a time is usable are refused
  with r(459).

## 2. Clock and time

Programs: `_suso_para_prep`, `_suso_para_localfix`, `_suso_para_derive`.

- **UTC and local time.** Durations use UTC. Night work, dates and work days use the local clock of the device,
  UTC plus the recorded offset. An offset must lie between -14 and +14 hours.
- **Offset 00:00:00 between other offsets.** When an event has offset zero and the nearest events of the same
  person before and after it share one other offset, the local time uses that offset (`para_off_inferred`). UTC is
  not changed. (Since v1.7.42.)
- **Browser answers** (*server rule*). The text of Resumed names the device: Tablet or Web. Events made in a browser
  carry the time zone of the server, so their local hour is unknown. From a Resumed with Web until the next Resumed,
  answers are left out of night work, the hour chart and the time-zone check (`para_device` = 1).
- **Night.** A local hour of 22, 23 or 0 to 5 (*convention*; the window can be changed on the report page).
- **Backward clock step** (`para_clockback`). An event of the same person with an earlier UTC time than the event
  before it. A change of person is not a clock step, because two tablets may have different clocks. A pause that the software added
  (section 3) is not one either, because its time is made up.
- **What a step spoils** (`para_clockgap`). Two gaps: the negative one, and the later gap in which the clock passes
  its highest earlier reading again. Neither is an answer time. The second gap counts as working time only from the
  highest earlier reading on, so no stretch of clock time is counted twice. All other gaps stay usable. This rule
  covers both a clock that was set back and a single event with a time that is too early.
- **Is the timing usable?** `timing_ok` is 1 when no interviewer event lacks a time, the interview mode is known,
  and there are at least 10 timed answers for each backward step (*convention*). The same rule applies to the main
  interviewer (`primary_timing_ok`) and, in the report, to each interviewer (`pa_timing_ok`). Before v1.8.0 one step
  made the timing of the whole interview unusable.

## 3. Who did what

Program: `_suso_para_derive`.

- **Interviewer events.** Role `Interviewer` or 1. Files with role codes that suso does not know use the most common
  role on Completed. Without a role column all events are used and a message says so. `allroles` skips this step.
- **Names** of interviewers are compared without regard to capital letters and outer spaces.
- **Preloaded answers.** Answers with exactly the time of InterviewCreated and before the first Resumed or
  Restarted. They are not interviewer answers.
- **Removals made by the software** (`para_autorem`, *server rule*). An answer that switches other questions off
  removes their answers in the same action. A removal counts as made by the software when it has exactly the
  same time as the interviewer's answer or removal before it, or as the next interviewer answer after it. When an
  interviewer clears one answer and others go with it, the first removal counts as the interviewer's. In files with whole
  seconds an interviewer's own removal in the same second as another answer is also counted as automatic, so churn can be
  slightly too low there.
- **Pauses added by the software** (`para_pauseadd`, *server rule*). When a tablet recorded no Paused, the server
  adds one at the next Resumed. It carries the time of the previous Resumed plus 15 minutes, or the time of the next
  Resumed. A Paused followed directly by Resumed with one of these times is an added pause. The second form is used
  only in files with milliseconds, because in whole-second files a real pause can share the second of the next Resumed.
- **Interview mode** (*server rule*). The text before the first `||` of InterviewModeChanged. `CAPI` and `CAWI` are
  known; anything else is unknown (missing), not CAPI. A comment after `||` is ignored.
- **Main interviewer** (`para_primary`). The person with the most different questions answered in the first pass; ties
  are settled by the number of answers, active time, the earliest answer and the name. The number of timed answers, their
  median and the share of fast answers in an interview's row are those of this person, in `flags` and in `report`; without a timed answer the median and
  the share are missing.
- **Events loaded twice.** Two rows with the same interview, order, event, time and text stop `timing`, `flags` and
  `report` with r(459). The message names the command that removes the copies.

## 4. First pass

Program: `_suso_para_derive`; the event history on the page uses the same rule in JavaScript (`firstPassLimit`).

The first pass is the original interview, without later corrections. It ends at the first Completed by an interviewer,
unless the next decisive event is a Restarted by the same person; then it goes on. Decisive events are answers,
removals, comments, validation failures, Completed, Restarted, and every event that shows that the interview has left the
interviewer: approve, reject, unapprove, received, opened or closed by a supervisor, assigned, deleted, restored, or any
event with role supervisor, headquarters, administrator or API. An interview that is restarted and never completed again
ends its first pass before the first such event.

**Changed in v1.8.0:** events with role 0, which the software writes itself (calculated variables, validity, interview
keys), no longer end the first pass.

## 5. Working time

Program: `_suso_para_derive`. Options: `gapmins(30)`, `fastsecs(2)` (0.5 to 10 in steps of 0.5; both *conventions*).

- **Work session.** Starts at Resumed, Restarted or ReceivedByInterviewer, after Paused or Completed, at a change of
  person, or after a gap above `gapmins()`. It counts only when it holds an answer, a removal, a comment, a validation
  failure or a first-pass Completed. Its time starts at the first Resumed, Restarted or one of these events, so the time from Resumed to the
  first answer counts. Events before that point add no time (new in v1.8.0).
- **Active time.** The sum of the gaps inside sessions. Not counted: the gap that opens a session, gaps above
  `gapmins()` (left out whole, not cut to the limit), the gap that ends in an added pause, and the parts described under backward clock steps.
- **Answer time.** The gap before an answer, inside a session. Not counted: the gaps around a clock step, and an
  answer that directly follows another answer to the same question in the same roster row, such as the second tick of a multi-select
  question. When other questions were answered in between, the time counts.
- **Fast answer.** Answer time below `fastsecs()`. **Fast run**: fast answers in a row within one session; a new
  question without an answer time ends the run.

## 6. Timing table

Program: `_suso_para_timing`. One row per interview, question, interviewer, assignment or language.

| Column | Definition |
|---|---|
| `active_min`, `active_first_min` | active time in minutes, all work and first pass. The first-pass value is missing when an interview was completed but no gap could be measured |
| `ans_med_s`, `ans_p90_s` | median and 90th percentile of answer times in the first pass |
| `fast_share` | fast answers divided by timed answers |
| `night_share` | first-pass answers at night divided by first-pass answers; browser answers are never counted as night |
| `churn` | (removals by the interviewer − removals made by the software) ÷ answers, at least 1 in the denominator |
| `n_invalid` | failed validations; missing when the readme says that the export holds the reduced set of events |
| `tzodd` | first-pass answers without an offset, with more than one offset, or (main interviewer) with an offset other than the most common one in the file; browser answers are not considered |
| `n_removed_auto` | removals made by the software |
| `n_pause_added`, `pause_added_min` | pauses added by the software, and the minutes left out because of them |
| `n_clock_excluded`, `n_clock_excluded_total` | gaps left out because of clock steps, first pass and all work |
| `clock_back_max_s` | the largest backward step in seconds |
| `n_web_answers`, `n_web_first` | answers given in a browser, all and first pass |
| `assignment_id` | from the text of InterviewCreated (servers from 26.07) |
| `language_last`, `n_language_switches` | the language chosen last and the number of changes |
| `assigned_to_last` | the person the interview was assigned to last |

`by(assignment)` stops with r(2000) when the export does not name assignments. `by(language)` puts interviews in which the
language was never changed under "(not switched)". `vars()` works with `by(question)` only.

The 90th percentile in the section table of the report is the nearest rank; elsewhere it is Stata's default definition, the mean of two
values when 0.9 × n is a whole number. The two can differ slightly on the same data.

## 7. Flags

Program: `_suso_para_flags`. All cut-offs are options and *conventions*. For Z the value 3.5 has a source (section 15).

S, B and N describe the main interviewer in the first pass. C describes all work of this person, also corrections after a rejection.
T and Z describe the whole first pass.

| Flag | Raised when |
|---|---|
| **S** `f_speed` | CAPI, timing usable, at least 10 timed answers, median answer time < `fastsecs(2)` |
| **B** `f_burst` | CAPI, timing usable, at least 10 timed answers, longest fast run ≥ `burstrun(8)` |
| **T** `f_short` | CAPI, timing of the interview usable, completed, `active_first_min` < `minactive(5)` |
| **N** `f_night` | CAPI, local time usable, offset not odd, at least 10 timed answers, `night_share` > `nightshare(.25)` |
| **C** `f_churn` | not web or mixed mode, at least 10 answers, `churn` > `churn(.20)` |
| **Z** `f_outlier` | completed, CAPI, timing usable, at least 10 such interviews, absolute robust z above `zcut(3.5)` |

The robust z is 0.6745 × (ln t − median) ÷ MAD, where t is `active_first_min` and MAD the median absolute deviation of
ln t. No interview is flagged when the MAD is zero, that is, when more than half of the interviews last equally long. Before v1.8.0 a
rounding error made it a tiny number instead of zero in this case, and all other interviews were flagged.

**Changed in v1.8.0:** the clock rule of section 2, churn without removals by the software, no C for web interviews, and
Z only for completed interviews and calculated among them. `z_active` is missing for the others.

**Beside the six flags** (`_suso_para_addsignals`). With loaded events, the table also holds the peer speed (`peer_ratio`,
`peer_questions`, `flag_peer`) and the GPS counts (`gps_n`, `gps_mock`, `gps_network`, `gps_recorded`, `gps_by_source`,
`note_gps_mock`) of section 8. They are not part of `n_flags`, so that `n_flags` keeps its meaning. `by(interviewer)` prints and returns
the same totals as `by(interview)`.

## 8. Report signals

Program: `_suso_para_report`. `data()` with several rows per interview that disagree on `interview__status` or a filter
variable stops with r(459).

- **Faster than peers, P** (`_suso_para_peers`, `_suso_peer_medians`; changed in v1.8.0). Answers used: first pass, CAPI, with an answer time and a named
  interviewer. For question q and interviewer a, the usual time is the median answer time of all *other* interviewers on q. It is used only
  when these are at least 10 answers from at least 2 people. The ratio is the sum of a's answer times in the interview divided by the sum of the usual times, over the
  same answers, rounded to 12 decimals so that exactly 35 percent is not "below". It needs at least 10 different questions (roster rows of one question count as one question); otherwise the interview is "not
  assessed". P is raised when the ratio is below 0.35, for CAPI interviews with usable timing and at least 10 timed answers. A survey
  therefore needs at least three named interviewers. *Conventions.* Limit: somebody who gave most of the answers still sets the usual time for
  the others, who then look slow; only fast work is flagged, so this raises nothing. Before v1.8.0 the person's own answers were part of the usual time.
- **Reading speed, R** (`_suso_para_readspeed`; needs `qx()`; since v1.7.43). A question is looked at when its text has at
  least 8 readable words, without codes and without instructions in capital letters. The floor is words ÷ 3.5 seconds. An
  answer is unread when it is faster than the floor **and** faster than the 5th percentile of the other interviewers,
  with at least 20 answers from others. Raised for CAPI interviews with usable timing, at least 10 assessed
  answers and at least 25% unread. *Conventions;* the speed is compared with published values in section 15.
- **Same minute, O.** The same person answered questions of different interviews within the same UTC minute, in at least 3 minutes (*convention*).
- **Worked backwards** (`_suso_para_orderchecks`, `_suso_bw_scan`; since v1.7.43). First answers are taken in the order in
  which they were given. A part is a stretch of them that moves forward through the questionnaire; a jump back starts a new
  part, and parts with fewer than 3 first answers are ignored (*convention*). Raised for three or more parts in a row: after
  the first one, each was reached by jumping back, and each jump back lands earlier in the questionnaire than the one
  before. In v1.8.0 only the wording changed.
- **Question order** (`_suso_qo_scan`; since v1.7.42). First answers to questions that come earlier in the questionnaire than
  a question already answered. Edits of preloaded answers and answers whose order in time is uncertain are left out.
- **GPS** (`_suso_para_gps`, `_suso_gps_scan`; since v1.7.43). *Impossible travel* uses every GPS capture with a usable
  time: two captures in a row of the same interviewer, in different interviews, at least 1 km apart, after both accuracies are taken off, and faster
  than 100 km/h or at the same time. *Repeated location* uses one point per interview, from `gpsvar()` or the only GPS
  question outside rosters: other interviews within 20 m. They are counted in `gps_near` when at least 12 hours apart, in
  `gps_near_sameday` when closer in time,
  and, new in v1.8.0, in `gps_near_unknown` when the time of one capture is unknown (before, these counted as the
  same day). Accuracy above 50 m is marked low. Coordinates are never written to the page or to the results.
- **Source and mode of a GPS capture** (`_suso_para_gpsmodes`, `_suso_gps_modes`; new, *server rule*). Servers from 26.09 write the source (gps, network,
  fused) and the mode (device, mock). `gps_mock` and `gps_network` count such captures, `gps_recorded` counts the captures that say anything about source or
  mode, and `gps_by_source` lists the sources. A mock capture makes the interview Watch: the position came from another program or from an external receiver, and
  the workspace settings decide whether such captures are accepted at all. Network captures are information. In older files both counts are missing, not 0. Only captures that can be read as a position are counted.
- **Pauses** (`_suso_para_timechecks`, `_suso_tm_scan`, `_suso_para_pauseopt`). A Paused by an interviewer after work has begun and before the next piece of work. A pause
  that is followed directly by completion in less than 60 seconds is left out. The length is the time of the next piece of work or Resumed minus the time of the pause.
  Without `pausemins()` every recorded pause means Investigate. With `pausemins(#)` (0 to 10,080 minutes) pauses of at least # minutes are Watch evidence;
  shorter ones and those without a known length are information; `pausemins(0)` makes every recorded pause Watch.
- **Pauses added by the software** (new). They are information in every case. The true length of the break is the time of the next
  Resumed minus the time of the last interviewer event before it. `timing_pauses` counts recorded pauses, `timing_pauses_added` the others.
- **Interview clock** (`_suso_para_timechecks`; `startvar()` and `endvar()`, or found from the questionnaire). An end before the start; a start or end
  answer that the same person changed by a minute or more.
- **Open validation errors** (`_suso_para_openerrors`, `_suso_conditions`). The last validity event of a question decides whether an error is open. The page names up
  to five questions, with the roster row and the numbers of the failed conditions counted from 1, as in Designer (in the export and in `para_failed_conditions` they count from 0).
- **Missing values** are shown as "—". The review CSV separates several codes in `actor_flag_evidence` with `|`.

## 9. Priority in the review list

Page: `P.tierFor`; Stata: `_suso_para_score`. Each contributor to an interview is judged alone, and the interview takes the strongest result.
Signals of different people are never added up. The rules are those of v1.7.43 except for pauses, mock GPS and the peer rule. All are *conventions*.

A **risk domain** is one of: pace (S, B, P, R), duration (T, Z), night (N), churn (C), same minute (O), worked backwards, impossible travel.

| Priority | At least one of |
|---|---|
| **Investigate** | a recorded pause (without `pausemins()`), an end before the start, or a changed start or end time; an interview that was rejected and sent again without any change; three risk domains |
| **Verify** | two risk domains; two pace signals; both duration signals; O; an interview that was rejected and completed again in less than 10 minutes with one or two questions changed, or with changes that are not known; removed answers that are still open; a status that differs between paradata and data |
| **Watch** | any other signal; a question-order deviation; a repeated location; a mock GPS capture; with `pausemins(#)`, a pause of at least # minutes; a first pass over several days; answers changed after completion or after a restart |

## 10. Interviewers, workload and supervisors

### Comparison of interviewers

Programs: `_suso_para_ivtable`, `_suso_team_rank`, `_suso_wilson`; page: `SusoTeam`. New in v1.8.0. Used by `suso paradata flags` and by the
Enumerators view of the report.

For interviewer i, n is the number of interviews and k the number with at least one signal. In `flags` these are the six flags of the main interviewer; on
the page they are all signals of every contributor in the current filters. The two tables can therefore show different counts.

- **Range.** The 95 percent interval of Wilson for k ÷ n.
- **Order.** By the lower end of the range, highest first. Interviewers with n < `mininterviews(10)` (*convention*) come last without a rank ("too few to rank").
  An interview without a recorded name is a row of its own; when no interview has a name, `by(interviewer)` stops with r(2000).
  `rank(share)`, or *Order by: Flag share* on the page, sorts by k ÷ n, as before v1.8.0.
- **Higher than expected.** One-sided Fisher exact test. All other interviewers together have N interviews, K of them flagged. The p-value is the
  probability that k or more of the k + K flagged interviews fall among the n interviews of this person when all n + N interviews are equally likely
  to be flagged. It is calculated only when this person and the others together each have at least `mininterviews()` interviews.
- **Several interviewers.** The Benjamini-Hochberg procedure at 5 percent over all interviewers that were tested: with the p-values sorted, all up to the largest
  p(j) ≤ 0.05 × j ÷ m are marked. m is the number of tests. The number is `r(n_higher)`.
- **Why Fisher.** The rate of the others is itself an estimate, and Fisher's test takes that into account. In 6,000 simulated surveys with 12 honest interviewers and
  flag rates of 5, 10 and 20 percent, somebody was marked in 2.2, 2.3 and 2.6 percent of the surveys, against 6.1, 5.0 and 5.2 percent with a binomial test that treats the rate as known; with three interviewers of 20
  interviews each it was 2.2 against 14.8 percent. One interviewer with 45 percent flagged among 20 interviews was found in 83 against 87 percent.
- **Small teams.** The caution has a price when there are few interviewers. With three interviewers of 20 interviews each, one of them with 45 percent flagged,
  the person was found in 75 percent of the simulated surveys when the others had 10 percent (binomial test: 91), and in 35 percent when the others had 20 percent (binomial test: 58).
  In small teams look at the share and its range, not only at the mark.
- **Limit.** The test assumes that honest interviewers would have the same rate. They do not when they work in different regions or with different firms. In a simulation
  with real differences between honest interviewers (correlation 0.05 within interviewers) somebody was marked in 33 percent of the surveys. "Higher than expected" is a reason to look, not a finding.

### Workload

Programs: `_suso_para_workload`, `_suso_workload`. New in v1.8.0. Information only: it changes no flag, rank or priority. It always covers all interviews of the report, not the filters.

- **Used:** first-pass answers of one person in one interview, when they are at least 20 (*convention*). Left out: browser answers or unknown mode; missing times, or a clock
  that was set back by a minute or more. Interviews without a reliable local time are left out of the day counts.
- **Largest day.** The most completed interviews on one local day. An interview counts once, for its main interviewer, on the day with most of the answers.
  "Many" means at least the median of all working days plus 3 × max(1.4826 × MAD, 1), and more than on 95 percent of them, with at least 10 working days (*conventions*).
- **Inside another.** All answers of one interview lie inside one sitting of another interview of the same person. A sitting is at least 20 answers of one interview without
  a break above `gapmins()`. The inner interview must be one sitting as well.
- **Quick start.** The first answer comes 0 to 2 minutes (*convention*) after the last answer of the same person's previous interview.

Two firms in one building, or an interview that was interrupted for another one, can give the same picture honestly.

### Approvals by supervisors

Function: `_suso_supervisors`. New in v1.8.0. Information only. For every ApproveBySupervisor, suso looks back to the approval before it. "Without opening" means that no
opened-by-supervisor event lies between the two. An opening without a closing counts until the approval, for at most 15 minutes. The share and the median
time need at least 20 approvals (*convention*). Review in Headquarters leaves no trace in paradata, so a supervisor who reads interviews there also appears as not having opened them.

## 11. Back-check list

Programs: `_suso_para_score`, `_suso_para_bclist`, `_suso_para_backcheck`. New in v1.8.0. `report` and `suite` with `backcheck(filename)`.

- **Who can be on the list.** Interviews that were completed at least once and not answered in a browser: n interviews.
- **Top part.** Ordered by priority (Investigate, Verify, Watch; section 9), then by the number of signals, then at random. The first ⌈`top(10)`% × n⌉ are taken, but only
  interviews with a priority.
- **Random part.** ⌈`random(5)`% of the remaining interviews⌉, drawn at random.
- **One for each interviewer.** Every named interviewer without an interview so far gets one, drawn at random.
- **Limits.** The list uses `fastsecs()` and `pausemins()` of the command and otherwise the standard limits. A limit that is changed later in the browser has no effect on
  the list. Mock GPS captures count as Watch, as on the page.
- **Repeatable.** `seed()` fixes the draw; without it the seed is taken from the current random numbers, shown and returned. The random numbers of the user's session
  are not disturbed.
- **Reading the results.** `suso paradata backcheck` counts `problem`, `ok` and `not reached` in each part. The share of problems is problem ÷ (problem + ok), with Wilson's 95 percent range.
  Only the random part describes the whole survey; the top part was chosen because of its signals. Comparing the two shows whether the signals find problems in this survey.
- 10 and 5 percent are *conventions*. Hide the columns `sample` and `reasons` from the person who makes the calls.

## 12. Removed answers (`skips`)

Programs: `_suso_para_skips`, `_suso_para_casefinal`, `_suso_para_triggerfinal`, `_suso_cell_state`.

**Runs.** A run is a series of removals in a row by one person; every run is listed, also a single removal. A run is *compact* when it has
at least `cascade(3)` removals, lasts at most `window(60)` seconds and lies at most `window()` seconds before or after an answer (*conventions*). The
nearby answer is named as the likely reason when the questionnaire links it to the removed questions, otherwise as the
nearest answer. `n_triggers` counts the answers that are named (before v1.8.0: the nearest answers).

**Final state of a removed answer** (needs `data()`, with one row per interview).

| Code | Meaning |
|---|---|
| 1 | answered in the final data, question enabled or enablement unknown |
| 2 | blank, and the question is switched off, as expected |
| 3 | blank although the question is switched on |
| 4 | blank, and it is not known whether the question is switched on |
| 5 | the interview or the variable is not in `data()` |
| 6 | the question is in a roster; not assessed |
| 7 | answered although the question is switched off |

Whether a question is switched on follows section 13; the strictest of its conditions decides (`off` before `unknown` before `on`).

**The exported cell settles unknown cases** (`_suso_cell_state`, new, *server rule*). Survey Solutions writes a missing
code (-999999999, or `##N/A##` in text) into the cell of a question that was switched on and not answered, and leaves the
cell empty when the question was switched off. For state 4 only: a missing code gives state 3. An empty cell gives state 2, but
only when the same question holds a missing code in at least one other interview, which shows that the export
carries these codes. Otherwise the state stays 4. The number of settled cases is in `r(nsettledbycell)`, and the column
`final_bycell` marks them. Values listed in `misscodes()` and Stata's extended missing values count as missing codes. If a team
recoded real answers such as "don't know" to `.a`, empty cells of that question are read as switched off.

**Comparing the nearby answer with the final data.** Answers to ordered, yes/no, combo-box, linked and list questions are
compared in the format of the event log. GPS and decimal answers are equal when the values stored in `data()` are the
same numbers in its storage type. Answers to questions linked to a roster are compared only when they are plain codes. A GPS answer
is never printed; the text says "(location, not shown)".

## 13. Conditions of the questionnaire

Translator: `src/org/worldbank/suso/Qx.java` (class `TriParser`), then `_suso_qx_fit`, `_suso_qx_unknown`, `_suso_fam_answered`, `_suso_fam_decimals`. The same rules are used by
`skips`, `check` and `report`.

**Which conditions count.** The conditions of the section, of every group and roster around the question, and of the question itself. All must be true
(joined with `&&`). `suso paradata qx` shows the joined text in `qx_group_enable`. Before v1.8.0 only the last group header before a question was used, sometimes that of a group that had
already ended. Conditions that the preview shortens are read in full from its appendix.

**Four answers.** For each record a condition is on, off, undetermined (it reads an unanswered question), or unknown (a part cannot be translated). `&&` is off as soon as one part is off, `||` is on
as soon as one part is on, so a known part decides wherever it can. `&&`, `||`, `&` and `|` are combined in the order used by C#.

**Unanswered questions.** The rules follow the public source code of the server (master branch, read on 24 December 2026). `InterviewStateForExpressions.GetAnswer` returns null for a question
without an answer. `InterviewTreeUpdater.RunConditionExpression` returns false when a condition stops with an error, so the question is switched off. Conditions
are compiled against .NET Standard 2.0, in which `Contains` of an empty (null) list is such an error.

| Part of a condition, with x or m unanswered | On the server | suso |
|---|---|---|
| `IsAnswered(x)` | false | off |
| `x == 1`, `x.InList(1,2)`, `x.InRange(1,5)` | false | off |
| `x != 1` | true | on |
| `x > 3`, `x <= 3` and so on | false for a null number | **undetermined**: suso does not rely on it (see below) |
| `x == ""`, `x != ""` for a text or a date | null is not `""` | **undetermined** |
| `m.Contains(1)`, `!m.Contains(1)` for a multi-select | error | off, also below "not" |
| `m.Yes.Contains(1)` for a yes/no question | empty lists, no error | off; below "not" on |
| `x.Value`, `x.Length` | error | off |
| `Int32.Parse(x)` of a text that is not a whole number, such as `7.5` | error | off |

- **An error switches the whole condition off**, whatever its other parts say. An error in a part that C# does not reach has no effect: `&&` and `||` stop
  at the first part that decides. The conditions of section, groups and question are separate conditions, so an error in one does not hide another.
- **Greater and smaller.** For `x > 3` with x unanswered the server gives false. suso leaves the part undetermined, because these cases usually need a look: an answer behind an unanswered
  question. This is a decision, not a server rule, and it may change.
- **Unknown parts.** A part that suso cannot translate, or that reads a question missing from `data()`, is unknown, and only that part. Conditions with `? :` or `^` outside all brackets and very long conditions are unknown as a whole.
- **Multi-select questions** are read through their columns: `name__1`, with `n` for a minus sign (`name__n98` for code -98). `Contains()` on combo-box and linked multi-select questions compares codes, not column
  positions. When the layout of the export is ambiguous the result is unknown.
- **Decimals.** A decimal stored as float is replaced, for the conditions only, by the shortest decimal that gives the same float, so `d == 0.1` is true for an entered 0.1. The user's file is not changed.
- **Known limit.** A few conditions with an error beside an undetermined part stay undetermined although trying every possible value would decide them (6 of 8,400 values in the test). They never get a wrong value.

## 14. Data check, and server lists

### Final data against the questionnaire (`check`)

Program: `_suso_para_check` with the `_suso_ck_*` functions. One row per questionnaire item; no paradata are used.

| Status of a question | Meaning |
|---|---|
| evaluated | the condition was calculated for the records |
| always on | no condition on the question, its groups or its section |
| not evaluable | a part of the condition cannot be translated and it decides the result for every record |
| calculated | a calculated variable; listed, not checked (before v1.8.0 it was counted as a question) |
| not in file | the question is not in `data()` |

A condition with a part that cannot be translated is still used for the records where the other parts decide. Example: in
`a == 1 && <unknown part>` a record with a = 2 is switched off whatever the unknown part says. `n_noeval` counts the
records in which the unknown part would decide; these get no result.

| Column | Records in which |
|---|---|
| `n_on` / `n_off` | the question is switched on / off |
| `n_und` | the condition has no result, usually because it reads an unanswered question |
| `n_viol` | switched off, and holds an answer |
| `n_vund` | no result, and holds an answer |
| `n_imiss` | switched on, and unanswered |
| `n_bad` | a single-select answer is not in the list of options |
| `n_exp_empty` | switched on, but the cell is empty, which the server writes for a question that was switched off |
| `n_exp_asked` | switched off, but the cell holds the code for asked and not answered |

`r(nhard)` is the sum of `n_viol`, `n_vund` and `n_bad`. The last two rows of the table compare suso's reading of the logic with
the server's. They are for information, need an export with missing codes, and are in no total.

**Questions with several columns.** Multi-select, yes/no, ordered, list and GPS questions are stored as `name__1`, `name__2`
and so on. The question is answered when at least one of its columns holds an answer; in conditions its columns are read
together. A name in a condition must match a variable exactly; `q1` no longer finds `q10`.

**Records.** `if`, `status()` and `filters()` choose records. `status(approved)` means codes 120 and 130. `r(N)` is the number of records and `r(ninterviews)` the number of
different `interview__id` values among them. When an ID repeats, for example in a roster file, a warning says that every count is a number of records. A file without records
gives r(2000) and no page. `status()` without `interview__status` in the data gives r(111).

### Server lists

Programs: `_suso_getall`, `_suso_todate`, `_suso_gqlall`, `_suso_maps_fetch`.

- Without `all` or `limit(#)` a list is one page, and a message says so. `limit(#)` reads as many pages as it needs. `all` reads
  everything up to `maxrows()` (100,000 unless changed). `r(incomplete)` is 1 when rows were left out.
- A page that repeats the page before it stops the command with r(459), and the data in memory stay.
- When the list changes on the server while it is read, a row can come twice and another can be missed. suso keeps the row once, says so, and sets `r(incomplete)` to 1.
- A column becomes a date (%tc, UTC) only when every value on every page is a date or empty. Otherwise it stays text.
- `suso graphql, all node()` reads all pages when the query asks for `totalCount`, also when the server sends fewer rows per page than requested. `r(complete)` is 0 when rows are missing.
- `suso maps list` sorts by file name and keeps each map once. If the list changes on the server while it is read, it is read
  a second time; if it changes again, `r(complete)` is 0. `suso maps deleteall` deletes nothing in that case.
- A login in `responsible()` or `supervisor()` is looked up first. An unknown login gives r(111).

## 15. Conventions and sources

**Conventions of this package.** They were chosen because they looked reasonable, not measured. How many honest interviews they mark differs between surveys. Change them when your survey
is different, and check a random sample of unmarked interviews as well (section 11).

| Rule | Value | Change it with |
|---|---|---|
| Gap that is not work | 30 minutes | `gapmins()` |
| Fast answer; run of fast answers | 2 seconds; 8 in a row | `fastsecs()`, `burstrun()`, page |
| Short interview | 5 active minutes | `minactive()`, page |
| Night work | 22:00 to 05:59, more than 25% of the answers | `nightshare()`, page |
| Churn | more than 20% | `churn()`, page |
| Timed answers needed for a flag; for each clock step | 10; 10 | page for the first; fixed |
| Faster than peers | below 35% of the usual time | page |
| Answers, people and questions for the usual time | 10, 2 and 10 | fixed |
| Unread answers | 25% of at least 10, against 20 answers of others | fixed |
| Same minute | 3 minutes | page |
| Worked backwards | 3 parts, each with 3 first answers | fixed |
| GPS | 1 km and 100 km/h; 20 m and 12 hours; 50 m | fixed |
| Pause that counts | every recorded pause; not when completed in less than 60 seconds | `pausemins()`, page |
| Changed start or end time | 1 minute | fixed |
| Compact run of removals | 3 within 60 seconds | `cascade()`, `window()` |
| Interviews needed for a rank | 10 | `mininterviews()`, page |
| Workload | 20 answers; 2 minutes; median + 3 × spread and the 95th percentile, from 10 working days | fixed |
| Approvals needed for a share | 20 | fixed |
| Back-check list | 10% top, 5% random | `backcheck()`, `top()`, `random()` |

**With a source.**

- Robust z above 3.5: B. Iglewicz and D. Hoaglin (1993), *How to Detect and Handle Outliers*. Using it on the logarithm of active time is a choice of this package.
- Reading speed: 3.5 words a second is 286 milliseconds a word. Published limits for reading questions *silently* in web surveys are 300 milliseconds a word (C. Zhang and F. Conrad, 2014, *Survey Research Methods* 8(2)) and
  350 milliseconds (F. Conrad, R. Tourangeau, M. Couper and C. Zhang, 2017, *Survey Research Methods* 11(1)). Reading aloud is slower, so the rule of suso marks fewer answers than a limit for reading aloud would.
- 95 percent range: E. Wilson (1927), *Journal of the American Statistical Association* 22. Exact test: R. Fisher (1935), *The Design of Experiments*. Several tests: Y. Benjamini and Y. Hochberg (1995), *Journal of the Royal Statistical
  Society B* 57. The levels 95 and 5 percent are the usual ones.

**Server rules** were read in the public source code of Survey Solutions (<https://github.com/surveysolutions/surveysolutions>).

## What was not tested

The *server rules* above rest on the public source code of Survey Solutions and on made-up files. They still have to be compared
once with a real export.
