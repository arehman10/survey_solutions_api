* Offline example: timing, flags, reports and final-data checks on made-up interviews.
* Start Stata in the package folder (the one with suso.ado), then:  do examples/example.do
* No server, no password. Results go to examples/generated/.
version 14.2
* Not -clear all-: in Stata 19 the first one of a session starts Java, two to four seconds.
clear
clear results
clear programs
clear mata
set more off
capture confirm file "suso.ado"
if _rc {
    di as err "Change to the package folder first: suso.ado must be in the current folder."
    exit 601
}
adopath ++ "."
capture mkdir "examples/generated"
local in  "examples/synthetic"
local out "examples/generated"
capture log close suso_example
log using "`out'/example.log", text replace name(suso_example)

suso version
suso doctor

*--- 1) Load the paradata file and keep the events -----------------------------
suso paradata load , file("`in'/paradata.tab")
save "`out'/events.dta", replace

*--- 2) Timing: by interview, by question, by enumerator ------------------------
suso paradata timing , by(interview)
suso paradata flags , saving("`out'/flags.dta") replace
use "`out'/events.dta", clear
suso paradata timing , by(question)
use "`out'/events.dta", clear
suso paradata timing , by(interviewer)

*--- 3) Answers removed after a gate question changed ---------------------------
use "`out'/events.dta", clear
suso paradata skips , qx("`in'/questionnaire.html") html("`out'/skips.html") replace

*--- 4) Final data against the skip logic of the questionnaire -------------------
import delimited using "`in'/final-data.csv", clear
save "`out'/final-data.dta", replace
suso paradata check , qx("`in'/questionnaire.html") data("`out'/final-data.dta") ///
    misscodes(-9) html("`out'/check.html") replace

*--- 5) One report, and all pages together in one file --------------------------
use "`out'/events.dta", clear
suso paradata report , qx("`in'/questionnaire.html") saving("`out'/report.html") replace
use "`out'/events.dta", clear
suso paradata suite , qx("`in'/questionnaire.html") data("`out'/final-data.dta") ///
    saving("`out'/suite.html") title("Synthetic example") replace

di as res "SUSO_EXAMPLE_COMPLETE: open `out'/suite.html in a browser"
log close suso_example