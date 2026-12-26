version 14.2
set more off

* examples/example.do must also work in a session that was already used.
* The example starts with -clear-, -clear results-, -clear programs- and -clear mata-.
* This test fills the session with old data, an old program named suso and old results,
* runs the example, and checks its files. No server; Java and Stata are needed.
* Run it from the package root:   do tests/example_smoke.do
local old_audit : copy global SUSO_AUDIT
tempfile audit
global SUSO_AUDIT `"`audit'"'

* What earlier work can leave behind: unsaved data, a stale program, results, Mata objects.
clear
set obs 3
gen str4 interview__id = "old"
gen order = _n
label define old_labels 1 "old"
quietly summarize order
capture program drop suso
program suso
    display as error "The old program suso ran: the example did not clear the programs."
    exit 9
end
mata: old_matrix = J(2,2,1)
foreach f in events.dta flags.dta final-data.dta skips.html check.html report.html suite.html {
    capture erase "examples/generated/`f'"
}

capture noisily do examples/example.do
local example_rc = _rc
capture log close suso_example
if `example_rc' {
    display as error "examples/example.do stopped with r(`example_rc')."
    exit `example_rc'
}

* The clears themselves: nothing of the earlier work is left.
capture mata: old_matrix
assert _rc
capture label list old_labels
assert _rc

* The files: events of the made-up interviews, and every page complete.
use "examples/generated/events.dta", clear
assert _N>100
assert interview__id!="old"
local events = _N
quietly import delimited using "examples/synthetic/paradata.tab", delimiters(tab) varnames(1) clear
assert _N>=`events'
use "examples/generated/flags.dta", clear
assert _N>0
foreach page in skips check report suite {
    mata: st_local("whole", strofreal(strpos(strlower(cat("examples/generated/`page'.html")[rows(cat("examples/generated/`page'.html"))]), "</html>")>0))
    assert `whole'
}
clear
global SUSO_AUDIT "`old_audit'"
display as result "PASS: the example runs in a used session and writes its data and four complete pages"
