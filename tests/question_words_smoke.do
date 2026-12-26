version 14.2
set more off
* Counts the readable words of question titles and compares them with counts made by hand.
* Every title is counted alone, in the whole list, and in the list turned around.
* Run from the package root in a fresh Stata session: do tests/question_words_smoke.do
* No server, no Java and no data files are needed.
adopath ++ "."
* Programs inside an autoloaded ado are private to it: load the file itself.
capture program list _suso_para_missing
if _rc quietly run suso.ado

capture mata: mata drop _suso_test_words()
mata:
void _suso_test_words()
{
    string colvector T, one
    real colvector W, m, back
    real scalar i, n
    string scalar q, nbsp, zwsp, mark
    q = char(34); nbsp = uchar(160); zwsp = uchar(8203); mark = uchar(1587) + uchar(1604)
    T = J(0,1,""); W = J(0,1,.)
    // nothing to read
    T = T \ "" \ "   " \ char(9)+char(10)+" " \ "?? -- ..." \ nbsp                  ; W = W \ 0 \ 0 \ 0 \ 0 \ 0
    // a question code in front is not read
    T = T \ "How many people work here?" \ "Q1. How many people work here?"         ; W = W \ 5 \ 5
    T = T \ "(a) How many" \ "Q1." \ "AB.C.5. VAT number?" \ "- b. How many"        ; W = W \ 2 \ 0 \ 2 \ 2
    // two or more words in capitals are for the interviewer; one is an acronym
    T = T \ "READ OUT Do you sell online?" \ "How MANY PEOPLE work here"            ; W = W \ 4 \ 3
    T = T \ "Do you sell online? READ OUT" \ "Do you pay VAT" \ "READ OUT"          ; W = W \ 4 \ 4 \ 0
    T = T \ "Q1. READ OUT Is VAT paid? DO NOT READ" \ "VAT"                         ; W = W \ 3 \ 1
    // tabs, line ends and no-break spaces separate words, a zero-width space does not
    T = T \ "How"+char(9)+"many"+char(13)+char(10)+"people" \ "How"+nbsp+" many"    ; W = W \ 3 \ 2
    T = T \ "How"+zwsp+"many people"                                                ; W = W \ 2
    // marks that Stata could read as a macro or as the end of a text
    T = T \ q+char(36)+"x"+q+" "+char(96)+"y"+char(39)+" said" \ char(96)+q+" it"   ; W = W \ 3 \ 1
    // letters without capitals are words; scripts without spaces are not counted
    T = T \ mark+" "+mark+" "+mark \ uchar(20320)+uchar(22909)+" how many"          ; W = W \ 3 \ -1
    T = T \ "how many "+uchar(3626) \ 4000*"word "                                  ; W = W \ -1 \ 4000
    n = rows(T)
    assert(n==rows(W))
    for (i=1; i<=n; i++) {
        if (_suso_rd_words(T[i])!=W[i]) {
            printf("title %g: %g words, expected %g\n", i, _suso_rd_words(T[i]), W[i])
            exit(9)
        }
    }
    // the map of a questionnaire: the same counts in any order of the questions
    for (i=1; i<=2; i++) {
        stata("quietly drop _all")
        st_addobs(n)
        one = (i==1 ? T : T[n::1])
        back = (i==1 ? W : W[n::1])
        st_sstore(., st_addvar("strL","qx_text"), one)
        st_sstore(., st_addvar("str20","qx_type"), J(n,1,""))
        (void) st_addvar(("double","byte"), ("rd_words","rd_ok"))
        _suso_rd_map(3)
        m = st_data(., "rd_words")
        assert(m==back)
        assert(st_data(., "rd_ok")==(back:>=3))
    }
}
_suso_test_words()
end
mata: mata drop _suso_test_words()

* A question that is not read aloud is never assessed, however long its title is.
clear
set obs 6
gen strL qx_text = "How many people work here?"
gen str20 qx_type = ""
replace qx_type = "Text" in 2
replace qx_type = "GPS" in 3
replace qx_type = "static text" in 4
replace qx_type = "Barcode/QR" in 5
replace qx_type = "Multi-Select" in 6
gen double rd_words = .
gen byte rd_ok = 0
mata: _suso_rd_map(5)
assert rd_words==5
assert rd_ok==inlist(_n,1,2,6)
mata: _suso_rd_map(6)
assert !rd_ok
* One question and no question.
keep in 1
mata: _suso_rd_map(5)
assert rd_words==5 & rd_ok==1
drop in 1
mata: _suso_rd_map(5)
clear
di as result "PASS: readable words of question titles, alone, together and in any order."
