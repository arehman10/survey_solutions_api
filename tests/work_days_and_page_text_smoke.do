version 14.2
set more off
* Checks the work days in the timing table and the texts of the removal review page.
* The small event files below are made up: a clock that goes back, a day that starts at
* midnight on the tablet, an interview without times, and files with only one event.
* Run from the package root in a fresh Stata session: do tests/work_days_and_page_text_smoke.do
adopath ++ "."
* Programs inside an autoloaded ado are private to it: load the file itself.
capture program list _suso_para_missing
if _rc quietly run suso.ado

* ---- every byte of a text becomes the right JSON text ----
capture mata: mata drop _suso_test_escape()
mata:
void _suso_test_escape()
{
    string colvector T, W
    string scalar b, two
    real scalar i, k
    real rowvector code
    string rowvector letter
    b = char(92)
    two = "0123456789ABCDEF"
    T = W = J(255,1,"")
    code  = (8, 9, 10, 12, 13, 92)
    letter = ("b", "t", "n", "f", "r", b)
    for (i=1; i<=255; i++) {
        T[i] = "x" + char(i) + char(i) + "y"
        W[i] = char(i)
        if (i<32 | anyof((34,36,38,39,60,62,96), i)) W[i] = b + "u00" + substr(two,floor(i/16)+1,1) + substr(two,mod(i,16)+1,1)
        for (k=1; k<=6; k++) if (code[k]==i) W[i] = b + letter[k]
        W[i] = "x" + W[i] + W[i] + "y"
    }
    st_addobs(255)
    st_sstore(., st_addvar("strL","from"), T)
    (void) st_addvar("strL","to")
    suso_jsonesc_var("from", "to")
    assert(st_sdata(., "to")==W)
    // each text also alone, so that no other text of the column has a special character
    stata("quietly keep in 1/2")
    for (i=1; i<=255; i++) {
        st_sstore(., "from", ("plain" \ T[i]))
        suso_jsonesc_var("from", "to")
        assert(st_sdata(., "to")==("plain" \ W[i]))
    }
}
end
clear
mata: _suso_test_escape()
mata: mata drop _suso_test_escape()

capture program drop _suso_test_days
program _suso_test_days
    version 14.2
    args events one page
    tempname f
    local t = char(9)
    local head "interview__id`t'order`t'event`t'responsible`t'role`t'timestamp_utc`t'tz_offset`t'parameters"
    quietly file open `f' using `"`events'"', write text replace
    file write `f' "`head'" _n
    * a1: two days, the clock goes back to the first day, then a correction on a third day
    file write `f' "a1`t'1`t'Resumed`t'alpha`t'1`t'2026-03-02T08:00:00.000`t'03:00:00`t'" _n
    file write `f' "a1`t'2`t'AnswerSet`t'alpha`t'1`t'2026-03-02T08:01:00.000`t'03:00:00`t'q1||1||" _n
    file write `f' "a1`t'3`t'AnswerSet`t'alpha`t'1`t'2026-03-03T08:01:00.000`t'03:00:00`t'q2||1||" _n
    file write `f' "a1`t'4`t'AnswerSet`t'alpha`t'1`t'2026-03-02T08:05:00.000`t'03:00:00`t'q3||1||" _n
    file write `f' "a1`t'5`t'AnswerSet`t'alpha`t'1`t'2026-03-03T08:06:00.000`t'03:00:00`t'q4||1||" _n
    file write `f' "a1`t'6`t'AnswerRemoved`t'alpha`t'1`t'2026-03-03T08:06:01.000`t'03:00:00`t'q1||" _n
    file write `f' "a1`t'7`t'AnswerRemoved`t'alpha`t'1`t'2026-03-03T08:06:01.000`t'03:00:00`t'q2||" _n
    file write `f' "a1`t'8`t'AnswerRemoved`t'alpha`t'1`t'2026-03-03T08:06:01.000`t'03:00:00`t'q3||" _n
    file write `f' "a1`t'9`t'Completed`t'alpha`t'1`t'2026-03-03T08:07:00.000`t'03:00:00`t'" _n
    file write `f' "a1`t'10`t'RejectedBySupervisor`t'sup`t'2`t'2026-03-04T08:00:00.000`t'03:00:00`t'" _n
    file write `f' "a1`t'11`t'Resumed`t'alpha`t'1`t'2026-03-05T08:00:00.000`t'03:00:00`t'" _n
    file write `f' "a1`t'12`t'AnswerSet`t'alpha`t'1`t'2026-03-05T08:01:00.000`t'03:00:00`t'q1||2||" _n
    * a2 starts on the day on which a1 ends
    file write `f' "a2`t'1`t'Resumed`t'beta`t'1`t'2026-03-05T09:00:00.000`t'03:00:00`t'" _n
    file write `f' "a2`t'2`t'AnswerSet`t'beta`t'1`t'2026-03-05T09:01:00.000`t'03:00:00`t'q1||1||" _n
    * a3: one day in UTC, two days on the tablet
    file write `f' "a3`t'1`t'Resumed`t'beta`t'1`t'2026-03-06T20:50:00.000`t'03:00:00`t'" _n
    file write `f' "a3`t'2`t'AnswerSet`t'beta`t'1`t'2026-03-06T20:55:00.000`t'03:00:00`t'q1||1||" _n
    file write `f' "a3`t'3`t'AnswerSet`t'beta`t'1`t'2026-03-06T21:05:00.000`t'03:00:00`t'q2||1||" _n
    * a4 has no times
    file write `f' "a4`t'1`t'Resumed`t'beta`t'1`t'`t'`t'" _n
    file write `f' "a4`t'2`t'AnswerSet`t'beta`t'1`t'`t'`t'q1||1||" _n
    file close `f'

    clear
    quietly suso paradata load, file(`"`events'"')
    preserve
    quietly suso paradata timing
    assert _N==4
    sort interview__id
    assert work_days[1]==3 & work_days[2]==1 & work_days[3]==2 & work_days[4]==0
    * the day of the correction is not part of the first pass
    assert overnight_precompletion[1]==1 & overnight_precompletion[2]==0 & overnight_precompletion[3]==1
    assert work_days_first[1]==2 & work_days_first[2]==1 & work_days_first[3]==2 & work_days_first[4]==0
    restore

    * the review page lists the removal history of a1 and leaves one row per interview in memory
    quietly suso paradata skips, html(`"`page'"') replace
    assert r(nhistories)==1 & r(nremovalevents)==3
    assert _N==4
    local cases 0
    quietly file open `f' using `"`page'"', read text
    file read `f' line
    while r(eof)==0 {
        if substr(`"`macval(line)'"',1,6)==`"{"ak":"' local ++cases
        file read `f' line
    }
    file close `f'
    assert `cases'==1

    * a file with one event: created by a supervisor, and an answer without a time
    foreach e in "SupervisorAssigned`t'sup`t'2`t'2026-03-02T08:00:00.000`t'03:00:00`t'alpha" "AnswerSet`t'alpha`t'1`t'`t'`t'q1||1||" {
        quietly file open `f' using `"`one'"', write text replace
        file write `f' "`head'" _n "b1`t'1`t'`e'" _n
        file close `f'
        clear
        quietly suso paradata load, file(`"`one'"')
        quietly suso paradata timing
        assert _N==1 & work_days==0 & work_days_first==0
    }
    * an interview__id emptied by hand after loading gets no work day
    quietly file open `f' using `"`one'"', write text replace
    file write `f' "`head'" _n "b1`t'1`t'AnswerSet`t'alpha`t'1`t'2026-03-02T08:00:00.000`t'03:00:00`t'q1||1||" _n
    file close `f'
    clear
    quietly suso paradata load, file(`"`one'"')
    quietly replace interview__id = ""
    quietly suso paradata timing
    assert _N==1 & work_days==0 & work_days_first==0
    clear
end
* The audit log of this test is a temporary file; the user's own setting comes back at the end.
local audit_before `"$SUSO_AUDIT"'
tempfile audit work
global SUSO_AUDIT `"`audit'"'
capture noisily _suso_test_days "`work'_1.tab" "`work'_2.tab" "`work'_3.html"
local smoke_rc = _rc
foreach e in 1.tab 2.tab 3.html {
    capture erase "`work'_`e'"
}
global SUSO_AUDIT `"`audit_before'"'
capture program drop _suso_test_days
if `smoke_rc' exit `smoke_rc'
di as result "PASS: work days per interview, one-event files and texts of the review page."
