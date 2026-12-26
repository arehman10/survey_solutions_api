version 14.2
set more off
* Which answer does each run of removed answers belong to?  Run from the package root:
*     do tests/removal_runs_smoke.do
* Checks suso paradata skips on a small made-up file with known results, and on random
* events against a plain search, one event at a time.  Nothing here is survey data, and
* no server, questionnaire or Java is needed.
adopath ++ "."
* Room for the whole of suso.ado, so that it is read once and not at every step.
local __adosize = c(adosize)
set adosize 5000
capture mata: mata drop _suso_test_state()
capture mata: mata drop _suso_test_runs()
mata:
// Row of the last answer or removal of the same question before row i, or 0.
// With only = 1 removals are passed over.
real scalar _suso_test_state(string colvector id, string colvector q, real colvector a,
    real colvector r, real scalar i, real scalar only)
{
    real scalar j
    if (i==0) return(0)
    for (j=i-1; j>=1; j--) {
        if (id[j]!=id[i]) return(0)
        if (q[j]==q[i] & (a[j] | (r[j] & !only))) return(j)
    }
    return(0)
}
// Marks the first event of each removal run and stores what a reader of the event
// list would write next to it: length, answer before, answer after, earlier value.
void _suso_test_runs()
{
    string colvector id, q, v, who
    real colvector a, r, o, t
    real scalar i, j, n, p, x, k, e
    id = st_sdata(., "interview__id"); q = st_sdata(., "para_qkey"); v = st_sdata(., "para_val")
    who = st_sdata(., "responsible")
    a = st_data(., "para_ans"); r = st_data(., "para_rem"); o = st_data(., "para_ord"); t = st_data(., "para_tsu")
    n = rows(id)
    for (i=1; i<=n; i++) {
        if (!r[i]) continue
        if (i>1) {
            if (id[i-1]==id[i] & r[i-1] & who[i-1]==who[i]) continue
        }
        for (j=i; j<n; j++) {
            if (id[j+1]!=id[i] | !r[j+1] | who[j+1]!=who[i]) break
        }
        for (p=i-1; p>=1; p--) {
            if (id[p]!=id[i]) p = 0
            if (p==0) break
            if (a[p]) break
        }
        for (x=j+1; x<=n; x++) {
            if (id[x]!=id[i]) x = n+1
            if (x>n) break
            if (a[x]) break
        }
        if (x>n) x = 0
        // the nearer answer explains the run; the earlier one when both are as near
        k = p
        if (p==0) k = x
        else if (x>0) k = (t[i]-t[p]<=t[x]-t[j] ? p : x)
        st_store(i, "x_len", j-i+1)
        if (p>0) {
            st_store(i, "x_pord", o[p]); st_sstore(i, "x_pqkey", q[p]); st_sstore(i, "x_pval", v[p])
        }
        if (x>0) {
            st_store(i, "x_aord", o[x]); st_sstore(i, "x_aqkey", q[x]); st_sstore(i, "x_aval", v[x])
        }
        if (k>0) {
            st_store(i, "x_tord", o[k]); st_sstore(i, "x_tval", v[k])
            e = _suso_test_state(id, q, a, r, k, 0)
            if (e>0) st_sstore(i, "x_prev", (a[e] ? "answerset" : "answerremoved"))
            e = _suso_test_state(id, q, a, r, k, 1)
            if (e>0) st_sstore(i, "x_old", v[e])
        }
    }
}
end

* Writes the events in memory as an export file, runs load and skips on it, and leaves
* one row per removal run with the results of suso and of the plain search.
capture program drop _suso_removal_runs_check
program _suso_removal_runs_check
    version 14.2
    args tab det
    tempfile events expected totals table
    quietly gen str23 timestamp_utc = string(ts,"%tcCCYY-NN-DD")+"T"+string(ts,"%tcHH:MM:SS.sss")
    quietly gen str8 tz_offset = "00:00:00"
    order interview__id order event responsible role timestamp_utc tz_offset parameters
    quietly export delimited interview__id-parameters using `"`tab'"', delimiter(tab) replace
    quietly suso paradata load, file(`"`tab'"')
    quietly save `"`events'"'

    sort interview__id para_ord para_seq
    foreach x in x_len x_pord x_aord x_tord {
        quietly gen double `x' = .
    }
    foreach x in x_pqkey x_pval x_aqkey x_aval x_tval x_prev x_old {
        quietly gen strL `x' = ""
    }
    mata: _suso_test_runs()
    quietly keep if x_len<.
    quietly by interview__id: gen double sk_run = _n
    keep interview__id sk_run x_*
    quietly save `"`expected'"'

    use `"`events'"', clear
    collapse (sum) x_ans=para_ans x_rem=para_rem, by(interview__id) fast
    quietly save `"`totals'"'

    use `"`events'"', clear
    quietly suso paradata skips, window(100000) detail(`"`det'"') replace
    quietly merge 1:1 interview__id using `"`totals'"', assert(match) nogenerate
    assert n_answers==x_ans & n_removed==x_rem & n_removed_allroles==x_rem

    use `"`det'"', clear
    quietly merge 1:1 interview__id sk_run using `"`expected'"', assert(match) nogenerate
    assert nrem==x_len
    assert pord==x_pord & pqkey==x_pqkey & pval==x_pval
    assert aord==x_aord & aqkey==x_aqkey & aval==x_aval
    assert trigger_ord==x_tord & trigval==x_tval
    assert prev_event==x_prev & oldval==x_old
    sort interview__id sk_run
end

capture program drop _suso_removal_runs_smoke
program _suso_removal_runs_smoke
    version 14.2
    args tab det
    * Two interviews whose ids differ only in upper and lower case; the first ends and
    * the second starts with a removal; a long answer; two people one after the other.
    clear
    quietly set obs 14
    gen str2 interview__id = cond(_n<=8,"A1",cond(_n<=13,"a1","b2"))
    gen int order = cond(_n<=8,_n,cond(_n<=13,_n-8,1))
    gen str13 event = "AnswerSet"
    quietly replace event = "AnswerRemoved" if inlist(_n,4,5,7,8,9,11,12,14)
    gen str5 responsible = cond(inlist(_n,12),"int_b","int_a")
    gen str1 role = "1"
    gen double ts = clock("2026-03-02 08:00:00","YMDhms") + 10000*_n
    quietly replace ts = ts[3] if inlist(_n,4,5)
    gen strL parameters = ""
    quietly replace parameters = "gate||1||" in 1
    quietly replace parameters = "size||5||" in 2
    quietly replace parameters = "gate||2||" in 3
    quietly replace parameters = "size||" in 4
    quietly replace parameters = "item||1" in 5
    quietly replace parameters = "item||" + 500*"long " + uchar(1575) + "||1" in 6
    quietly replace parameters = "gate||" in 7
    quietly replace parameters = "item||1" in 8
    quietly replace parameters = "size||" in 9
    quietly replace parameters = "size||9||" in 10
    quietly replace parameters = "gate||" in 11
    quietly replace parameters = "size||" in 12
    quietly replace parameters = "gate||3||" in 13
    quietly replace parameters = "size||" in 14
    _suso_removal_runs_check `"`tab'"' `"`det'"'
    assert _N==6
    assert interview__id=="A1" & trigger=="gate" & trigval=="2" & oldval=="1" & nrem==2 in 1
    assert trigger=="item" & trigger_roster=="1" & strlen(trigval)==2502 & prev_event=="answerremoved" in 2
    assert avar=="" & missing(aord) in 2
    assert interview__id=="a1" & pvar=="" & missing(pord) & avar=="size" & trigval=="9" in 3
    assert nrem==1 & actor=="int_a" & trigger=="size" in 4
    assert nrem==1 & actor=="int_b" & trigger=="gate" & trigval=="3" in 5
    assert interview__id=="b2" & trigger=="" & pvar=="" & avar=="" in 6

    * A question key longer than 244 bytes, which only a change by hand can make.
    quietly suso paradata load, file(`"`tab'"')
    quietly recast str300 para_qkey
    quietly replace para_qkey = para_qkey + 245*"z" if para_qkey!=""
    quietly suso paradata skips, cascade(1) detail(`"`det'"') replace
    quietly use `"`det'"', clear
    assert trigger=="gate" & trigval=="2" & prev_event=="answerset" & oldval=="1" in 1

    * Random events: 60 interviews in pairs of ids that differ only in case.
    clear
    set seed 9200
    quietly set obs 1800
    gen int __i = ceil(_n/30)
    gen str4 interview__id = cond(mod(__i,2),"iv","IV") + string(ceil(__i/2),"%02.0f")
    quietly bysort __i: gen int order = _n
    gen double __u = runiform()
    gen str13 event = cond(__u<.45,"AnswerSet",cond(__u<.87,"AnswerRemoved",cond(__u<.93,"VariableSet","KeyAssigned")))
    gen str5 responsible = cond(runiform()<.85,"int_a","int_b")
    gen str1 role = "1"
    quietly replace role = "0" if event=="KeyAssigned"
    quietly replace responsible = "" if event=="KeyAssigned"
    quietly by __i: gen double ts = clock("2026-03-02 08:00:00","YMDhms") + sum(1000*floor(4*runiform()))
    gen str2 __q = "q" + string(ceil(5*runiform()))
    gen str1 __r = cond(__q=="q5",string(ceil(2*runiform())),"")
    gen strL parameters = __q + "||" + __r
    quietly replace parameters = __q + "||" + string(ceil(4*runiform())) + "||" + __r if inlist(event,"AnswerSet","VariableSet")
    quietly replace parameters = "10-20-30-40" if event=="KeyAssigned"
    drop __*
    _suso_removal_runs_check `"`tab'"' `"`det'"'
    assert _N>300
end

local __audit : copy global SUSO_AUDIT
tempfile __scratch
global SUSO_AUDIT `"`__scratch'.log"'
preserve
capture noisily _suso_removal_runs_smoke `"`__scratch'.tab"' `"`__scratch'.dta"'
local smoke_rc = _rc
restore
global SUSO_AUDIT : copy local __audit
set adosize `__adosize'
foreach x in log tab dta {
    capture erase `"`__scratch'.`x'"'
}
capture program drop _suso_removal_runs_smoke
capture program drop _suso_removal_runs_check
capture mata: mata drop _suso_test_state()
capture mata: mata drop _suso_test_runs()
if `smoke_rc' exit `smoke_rc'
di as result "PASS: every removal run is tied to the right answer, its earlier value and its interview totals."
