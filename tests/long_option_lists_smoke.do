version 14.2
set more off
* Run from this package root: do tests/long_option_lists_smoke.do
* suso compares option texts of long lists (50 options or more) in a faster way than those of short lists.
* Two versions of a small export have the same difficult options in a short list and in a long list.
* Both lists must give the same labels and the same report, and these must be the right ones.
* Synthetic data in temporary folders; no server, no Java and no API account.
adopath ++ "."
capture program drop _suso_long_lists
capture program drop _suso_long_lists_export
capture program drop _suso_long_lists_check

* One export: every option with a text has one record, code 8 has three in version 1,
* and codes 4 and 9 have none in version 2.
program _suso_long_lists_export
    version 14.2
    args options folder v
    use `"`options'"', clear
    capture label drop few
    capture label drop many
    quietly keep if t`v'!=""
    mata: st_vlmodify("few",  st_data(., "code"), st_sdata(., "t`v'"))
    mata: st_vlmodify("many", st_data(., "code"), st_sdata(., "t`v'"))
    mata: st_vlmodify("many", 101::200, "Village " :+ strofreal(101::200))
    quietly expand 3 if code==8 & `v'==1
    quietly drop if inlist(code, 4, 9) & `v'==2
    quietly gen int few = code
    quietly gen int many = code
    local n = _N
    quietly set obs `=`n'+100'
    quietly replace many = 100 + _n - `n' if _n>`n'
    label values few few
    label values many many
    gen str32 interview__id = string(`v', "%04.0f") + string(_n, "%028.0f")
    gen double sssys_irnd = 1
    keep interview__id few many sssys_irnd
    capture mkdir `"`folder'"'
    quietly save `"`folder'/hh.dta"', replace
end

* The labels and the report of one append.
program _suso_long_lists_check
    version 14.2
    args out
    use `"`out'/hh.dta"', clear
    local f : value label few
    local m : value label many
    assert "`f'"!="" & "`m'"!=""
    foreach c in -5 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 .a {
        local a : label `f' `c'
        local b : label `m' `c'
        if `"`macval(a)'"'!=`"`macval(b)'"' {
            di as err `"code `c': [`macval(a)'] in the short list, [`macval(b)'] in the long list"'
            exit 9
        }
    }
    * The same meaning: the text of the newest version.
    foreach c in 1 2 3 4 5 6 10 15 16 {
        local b : label `m' `c'
        assert strpos(`"`macval(b)'"', "[v")==0
    }
    local b : label `m' 1
    assert "`b'"=="cash."
    * No record in version 2: the text of version 1.
    local b : label `m' 4
    assert "`b'"=="6-10"
    * Another meaning: each text with its version.
    local b : label `m' 7
    assert "`b'"=="? [v2] / ... [v1]"
    local b : label `m' 8
    assert "`b'"=="Shop [v2] / Bank [v1]"
    local b : label `m' 11
    assert "`b'"=="Other text [v2] / Same text [v1]"
    * No record in version 2: the text of version 1. The answer has moved to code 8.
    local b : label `m' 9
    assert "`b'"=="Shop [v1]"
    local b : label `m' 150
    assert "`b'"=="Village 150"

    use `"`out'/append__report.dta"', clear
    foreach x in few many {
        * Codes 7, 8, 11 and 12: 2 + 4 + 2 + 2 records
        quietly count if variable=="`x'" & kind=="answer codes" & level=="check" & records==10
        assert r(N)==1
        * "Same text" moved from 11 to 12, "Shop" from 9 to 8; the unchanged code 10 is not named.
        quietly count if variable=="`x'" & kind=="same answer, other code" & level=="check" & records==4 & strpos(detail, "11 in v1, 12 in v2") & !strpos(detail, "10 in v")
        assert r(N)==1
        quietly count if variable=="`x'" & kind=="answer options" & strpos(detail, "13 ") & strpos(detail, "14 ")
        assert r(N)==1
    }
    tempfile short
    quietly keep if inlist(variable, "few", "many")
    sort variable kind detail
    preserve
    quietly keep if variable=="few"
    drop variable
    quietly save `"`short'"'
    restore
    quietly keep if variable=="many"
    drop variable
    cf _all using `"`short'"'
end

program _suso_long_lists
    version 14.2
    preserve
    tempfile options base
    quietly {
        clear
        set obs 18
        gen int code = _n
        replace code = -5 in 17
        replace code = .a in 18
        gen str40 t1 = ""
        gen str40 t2 = ""
        * Texts that mean the same
        replace t1 = "Cash" in 1
        replace t2 = "cash." in 1
        replace t1 = "Do  not know" in 2
        replace t2 = " Do not know ?!" in 2
        replace t1 = "Don" + char(96) + "t" in 3
        replace t2 = "Don't" in 3
        replace t1 = "6-10" in 4
        replace t2 = "6" + uchar(8211) + "10" in 4
        replace t1 = uchar(201) + "cole" in 5
        replace t2 = uchar(233) + "cole..." in 5
        replace t1 = "Yes" + char(9) + "please" in 6
        replace t2 = "Yes please" in 6
        * Marks alone stay as they are
        replace t1 = "..." in 7
        replace t2 = "?" in 7
        * Two answers that changed places
        replace t1 = "Bank" in 8
        replace t2 = "Shop" in 8
        replace t1 = "Shop" in 9
        replace t2 = "Bank" in 9
        * One text under two codes of the same version: 10 is unchanged, 11 has moved to 12
        replace t1 = "Same text" in 10/11
        replace t2 = "Same text" in 10
        replace t2 = "Other text" in 11
        replace t1 = "Third text" in 12
        replace t2 = "Same text" in 12
        * Only in one version
        replace t1 = "Only first" in 13
        replace t2 = "Only second" in 14
        * A byte that is not UTF-8, as in files from before Stata 14
        replace t1 = "Caf" + char(233) in 15
        replace t2 = "Caf" + char(233) + "." in 15
        replace t1 = "INDIA" in 16
        replace t2 = "INDIA." in 16
        replace t1 = "Refused" in 17
        replace t2 = "Refused" in 17
        replace t1 = "Missing" in 18
        replace t2 = "Missing" in 18
        save `"`options'"'
    }
    _suso_long_lists_export `"`options'"' `"`base'_v1"' 1
    _suso_long_lists_export `"`options'"' `"`base'_v2"' 2
    global SUSO_AUDIT `"`base'_audit.log"'
    quietly suso export append, files(`"`base'_v1"' `"`base'_v2"') versions(1 2) appendto(`"`base'_all"') replace
    _suso_long_lists_check `"`base'_all"'
    * Turkish has another small letter for the capital I, in short and in long lists.
    set locale_functions tur
    quietly suso export append, files(`"`base'_v1"' `"`base'_v2"') versions(1 2) appendto(`"`base'_all"') replace
    _suso_long_lists_check `"`base'_all"'
    restore
end

local oldaudit : copy global SUSO_AUDIT
local oldlocale = c(locale_functions)
capture noisily _suso_long_lists
local rc = _rc
set locale_functions `oldlocale'
global SUSO_AUDIT `"`macval(oldaudit)'"'
capture program drop _suso_long_lists
capture program drop _suso_long_lists_export
capture program drop _suso_long_lists_check
if `rc' exit `rc'
display as result "PASS: option texts of long lists are compared like those of short lists"
