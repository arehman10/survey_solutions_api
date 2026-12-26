version 14.2
set more off
* suso.ado switches Mata's optimizer off while Stata reads the file, because the optimizer
* takes most of the loading time. The settings of the user must be the same afterwards.
* The test also reads a copy of the file that writes down the setting before the last Mata
* block. Run from the package root in a fresh Stata session. No server, Java or real data.
adopath ++ "."
capture program drop _suso_first_load_smoke
program _suso_first_load_smoke
    version 14.2
    tempfile audit copy
    global SUSO_AUDIT `"`audit'"'

    * Every mix of the two settings is the same after suso has been read. A local macro of
    * the caller is not changed.
    local suso_mataopt "mine"
    foreach optimize in on off {
        foreach strict in on off {
            discard
            mata: mata set mataoptimize `optimize'
            mata: mata set matastrict `strict'
            quietly suso version
            assert r(version)!=""
            assert c(mataoptimize)=="`optimize'"
            assert c(matastrict)=="`strict'"
            assert "`suso_mataopt'"=="mine"
        }
    }
    mata: mata set mataoptimize on
    mata: mata set matastrict off

    * A wrong first command is still an error, and the settings are the same after it.
    discard
    capture suso nosuchcommand
    assert _rc==198
    assert c(mataoptimize)=="on"

    * Reading the file while suso is in memory stops with an error (110: a program is already
    * defined). The setting must not stay off after it.
    capture quietly run suso.ado
    assert _rc==110
    assert c(mataoptimize)=="on"

    * The optimizer is off for the last Mata block, which has the longest functions.
    discard
    mata: mata clear
    tempname text last row out
    mata: `text' = cat("suso.ado")
    mata: `last' = max(select(1::rows(`text'), `text':=="mata:"))
    mata: `text'[`last'] = "global SUSO_TEST_OPTIMIZE = c(mataoptimize)" + char(10) + `text'[`last']
    mata: `out' = fopen(st_local("copy"), "w")
    mata: for (`row'=1; `row'<=rows(`text'); `row'++) fput(`out', `text'[`row'])
    mata: fclose(`out')
    global SUSO_TEST_OPTIMIZE ""
    quietly run `"`copy'"'
    assert "$SUSO_TEST_OPTIMIZE"=="off"
    assert c(mataoptimize)=="on"
    quietly suso version
    assert r(version)!=""
end
local optimize = c(mataoptimize)
local strict = c(matastrict)
local audit : copy global SUSO_AUDIT
capture noisily _suso_first_load_smoke
local smoke_rc = _rc
mata: mata set mataoptimize `optimize'
mata: mata set matastrict `strict'
global SUSO_AUDIT `"`audit'"'
macro drop SUSO_TEST_OPTIMIZE
* The copy was read with -run-, so its programs and functions are still in memory.
program drop _all
mata: mata clear
if `smoke_rc' exit `smoke_rc'
di as result "PASS: Mata's optimizer is off while suso.ado is read, and the user's settings are restored."
