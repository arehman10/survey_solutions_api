version 14.2
set more off
* suso must stay in memory when other Stata commands run between two suso commands.
* Stata forgets ado-files that need more memory than c(adosize), so suso raises that
* limit for the session. A higher value of the user, the data and errors stay as they are.
* Run from the package root in a fresh Stata session. No server, Java or real data is used.
adopath ++ "."
capture program drop _suso_keep_loaded_smoke
program _suso_keep_loaded_smoke
    version 14.2
    preserve
    tempfile audit
    global SUSO_AUDIT `"`audit'"'

    * Start like a new Stata session: suso is not in memory and the limit is 1000 KB.
    discard
    set adosize 1000
    clear
    quietly set obs 20
    generate long id = _n
    generate double x = mod(_n, 4)
    datasignature set
    quietly suso version
    assert r(version)!=""
    capture program list suso
    assert _rc==0

    * These commands load other ado-files. suso must still be in memory after each of them.
    foreach command in "isid id" "duplicates report x" "egen m = mean(x)" "tabstat x" "codebook x" {
        capture drop m
        quietly `command'
        capture program list suso
        if _rc {
            di as err `"suso was dropped from memory by: `command'"'
            exit 9
        }
    }
    capture drop m
    datasignature confirm

    * Another program sets the limit back: the next suso command raises it again.
    set adosize 1000
    quietly suso version
    quietly isid id
    capture program list suso
    assert _rc==0

    * A higher limit is not lowered, also when suso has to be read again.
    set adosize 9000
    quietly suso version
    assert c(adosize)==9000
    discard
    quietly suso version
    assert c(adosize)==9000

    * A wrong first command is still an error.
    discard
    set adosize 1000
    capture suso nosuchcommand
    assert _rc==198
    restore
end
local limit = c(adosize)
local audit : copy global SUSO_AUDIT
capture noisily _suso_keep_loaded_smoke
local smoke_rc = _rc
set adosize `limit'
global SUSO_AUDIT `"`audit'"'
capture program drop _suso_keep_loaded_smoke
if `smoke_rc' exit `smoke_rc'
di as result "PASS: suso stays in memory between commands; higher limits, data and errors are kept."
