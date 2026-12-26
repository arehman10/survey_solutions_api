version 14.2
set more off
* Run from this package root: do tests/nested_calculations_smoke.do
* Calculated variables can use each other. suso must name every variable behind a condition,
* and must not follow the same calculated variable once for every way that leads to it.
* The questionnaire is synthetic; no server and no API account.
adopath ++ "."
capture program drop _suso_nested_calc
program _suso_nested_calc
    version 14.2
    preserve
    tempfile page audit
    tempname f
    global SUSO_AUDIT `"`audit'"'
    global SUSO_JAR `"`c(pwd)'/suso.jar"'
    file open `f' using `"`page'"', write text
    file write `f' `"<html><body><section class="section"><div class="section_header"><h2>Section</h2></div>"' _n
    * c1 to c40: each uses the six before it and one question
    forvalues i = 1/40 {
        local x "q`i'"
        forvalues k = `=max(1,`i'-6)'/`=`i'-1' {
            local x "`x' + c`k'"
        }
        file write `f' `"<div class="question-container"><div class="variable_name">c`i'</div><div class="type">Calculated variable: long</div><div class="variable-expression">`x'</div></div>"' _n
    }
    * r1 and r2 use each other; s1 uses itself
    file write `f' `"<div class="question-container"><div class="variable_name">r1</div><div class="type">Calculated variable: long</div><div class="variable-expression">r2 + a1</div></div>"' _n
    file write `f' `"<div class="question-container"><div class="variable_name">r2</div><div class="type">Calculated variable: long</div><div class="variable-expression">r1 + a2</div></div>"' _n
    file write `f' `"<div class="question-container"><div class="variable_name">s1</div><div class="type">Calculated variable: long</div><div class="variable-expression">s1 + a3</div></div>"' _n
    local v 0
    foreach x in "c40 > 5" "r1 == 1 || s1 == 1" "c3 == 1" {
        local ++v
        file write `f' `"<div class="question-container"><div class="variable_name">t`v'</div><div class="type">numeric: integer</div><div class="condition"><span>E</span>`x'</div></div>"' _n
    }
    file write `f' "</section></body></html>" _n
    file close `f'
    timer clear 91
    timer on 91
    quietly suso paradata qx, file(`"`page'"')
    timer off 91
    quietly timer list 91
    local seconds = r(t91)
    assert _N==46
    * t1: all 40 calculated variables and all 40 questions, each once
    mata: st_local("got", st_sdata(selectindex(st_sdata(., "qx_var"):=="t1"), "qx_enable_deps"))
    assert `: word count `got''==80
    local once : list uniq got
    assert "`once'"=="`got'"
    assert substr("`got'", 1, 11)=="c40 q40 c34"
    * t2: circles end, and every name behind them is there
    assert qx_enable_deps=="r1 r2 a2 a1 s1 a3" if qx_var=="t2"
    * t3: in the order in which the expressions are read
    assert qx_enable_deps=="c3 q3 c1 q1 c2 q2" if qx_var=="t3"
    * Following every way takes minutes here; following each variable once takes no time.
    if `seconds'>=20 {
        di as err "reading 46 questions took `seconds' seconds"
        exit 9
    }
    restore
end

local oldaudit : copy global SUSO_AUDIT
local oldjar : copy global SUSO_JAR
capture noisily _suso_nested_calc
local rc = _rc
global SUSO_AUDIT `"`macval(oldaudit)'"'
global SUSO_JAR `"`macval(oldjar)'"'
capture program drop _suso_nested_calc
if `rc' exit `rc'
display as result "PASS: calculated variables that use each other are followed once"