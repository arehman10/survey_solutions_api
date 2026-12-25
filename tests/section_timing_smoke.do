version 14.2
set more off
* Run from this package root in a fresh licensed Stata session.
* Exercises the production allocator and Mata serializer; no API/Java required.
* Input intervals are hand-built to isolate attribution from event derivation.
adopath ++ "."
* Programs inside an autoloaded ado are private to it: load the file itself,
* unless the caller has already done so.
capture program list _suso_para_missing
if _rc quietly run suso.ado

capture program drop _suso_test_sections
program _suso_test_sections
    version 14.2
    preserve
    tempfile qmap events payload unmapped numeric
    clear
    set obs 2
    gen str80 para_var = cond(_n==1,"employees","sales")
    gen long section_id = cond(_n==1,1,3)
    save `"`qmap'"'
    clear
    * input/end cannot be nested in a program definition: end terminates it.
    set obs 12
    gen str8 interview__id = cond(_n==12,"i2","i1")
    gen str8 para_actor_key = cond(inlist(_n,10,11),"beta","alpha")
    gen long para_session = cond(inlist(_n,8,9),2,cond(inlist(_n,10,11),3,1))
    gen str80 para_var = ""
    replace para_var = "employees" if inlist(_n,2,9,12)
    replace para_var = "sales" if inlist(_n,3,5,11)
    replace para_var = "unknown" in 6
    gen str24 para_ev = "resumed"
    replace para_ev = "interviewrestarted" in 1
    replace para_ev = "answerset" if inlist(_n,2,5,9,12)
    replace para_ev = "answerdeclaredvalid" in 3
    replace para_ev = "answerremoved" in 6
    replace para_ev = "paused" in 7
    replace para_ev = "commentset" in 11
    gen double para_act = 0
    local intervals "0 60 5 15 120 30 5 10 40 7 20 0"
    forvalues i=1/12 {
        local seconds : word `i' of `intervals'
        replace para_act = `seconds' in `i'
    }
    gen byte para_firstpass = _n<=7 | _n==12
    gen byte para_clockback = _n==12
    gen str8 para_actor = para_actor_key
    gen long para_ord = _n
    gen long para_seq = _n
    gen byte para_ivw = 1
    gen byte para_time_missing = 0
    gen byte para_fieldans = para_ev=="answerset"
    gen byte para_fieldrem = para_ev=="answerremoved"
    save `"`events'"'
    _suso_para_sectionpayload, saving(`"`payload'"') qmap(`"`qmap'"')
    assert _N==12
    assert para_act[5]==120 & para_var[3]=="sales"
    cf _all using `"`events'"'
    use `"`payload'"', clear
    isid interview__id para_actor_key section_id
    assert st_first==80 & st_rework==40 if interview__id=="i1" & section_id==1
    assert st_first==120 & st_rework==0 if interview__id=="i1" & section_id==3 & para_actor_key=="alpha"
    assert st_first==35 & st_rework==10 if interview__id=="i1" & section_id==0 & para_actor_key=="alpha"
    assert st_first==0 & st_rework==7 if interview__id=="i1" & section_id==0 & para_actor_key=="beta"
    assert st_first==0 & st_rework==20 if interview__id=="i1" & section_id==3 & para_actor_key=="beta"
    assert st_first==0 & st_seen_first==1 & st_bad_first==1 if interview__id=="i2"
    summarize st_first, meanonly
    assert r(sum)==235
    summarize st_rework, meanonly
    assert r(sum)==77
    use `"`events'"', clear
    _suso_para_sectionpayload, saving(`"`unmapped'"')
    use `"`unmapped'"', clear
    assert section_id==0
    summarize st_first, meanonly
    assert r(sum)==235
    summarize st_rework, meanonly
    assert r(sum)==77

    * The serialized zero-based lookup and millisecond precision are preserved.
    clear
    set obs 51
    gen long st_actor_index = _n-1
    gen long section_id = 3
    gen double st_first = 1.125
    gen double st_rework = 2.250
    foreach v in st_seen_first st_seen_rework st_bad_first st_bad_rework {
        gen long `v' = 0
    }
    mata: _suso_section_json(st_local("numeric"))
    tempname fh
    file open `fh' using `"`numeric'"', read text
    file read `fh' line
    assert substr(`"`line'"',1,26)=="[0,3,1.125,2.250,0,0,0,0],"
    file read `fh' line
    assert `"`line'"'==",[50,3,1.125,2.250,0,0,0,0]"
    file read `fh' line
    assert r(eof)==1
    file close `fh'

    * An empty eligible stream must still produce a valid empty payload file.
    use `"`events'"', clear
    keep if 0
    tempfile empty
    _suso_para_sectionpayload, saving(`"`empty'"') qmap(`"`qmap'"')
    use `"`empty'"', clear
    assert _N==0
    restore
end
capture noisily _suso_test_sections
local rc = _rc
capture program drop _suso_test_sections
if `rc' exit `rc'
di as result "PASS: section allocation, boundaries, unmapped/rework conservation, data preservation and numeric serialization"
