version 14.2
set more off

* Run from this package root in a fresh Stata session:  do tests/java_calls_smoke.do
* After the first Java call, suso calls Java under version 15, so that Stata no longer
* searches the ado-path. This test checks which file runs, when the short way is not allowed, and
* that the version setting is put back. Needs Java, but no server: Java refuses the
* request (a deletion that was not confirmed) before anything is sent.
adopath ++ "."
quietly run suso.ado
tempfile audit
global SUSO_AUDIT `"`audit'"'

* After a request that Java refused, _suso_call runs the first of these programs and
* _suso_gql the second. Here they only note which version is in force at that moment.
program drop _suso_clearbridge _suso_gqlhint
program _suso_clearbridge
    global SUSO_TEST_VERSION = c(version)
end
program _suso_gqlhint
    global SUSO_TEST_VERSION = c(version)
end
capture program drop _suso_test_call
program _suso_test_call
    capture noisily _suso_call , method(DELETE) path(/none) destructive
    assert _rc==459
    assert "$SUSO_RC"=="909"
    assert $SUSO_TEST_VERSION==`1'
end

* Three files: the package's own, an exact copy, and a copy with one byte more.
tempfile stem
local copy  = subinstr(`"`stem'_copy"',  "\", "/", .)
local other = subinstr(`"`stem'_other"', "\", "/", .)
mkdir `"`copy'"'
mkdir `"`other'"'
copy suso.jar `"`copy'/suso.jar"'
copy suso.jar `"`other'/suso.jar"'
tempname fh
file open `fh' using `"`other'/suso.jar"', write append binary
file write `fh' %1bu (0)
file close `fh'
local own = subinstr("`c(pwd)'/suso.jar", "\", "/", .)
local server server("https://127.0.0.1") workspace(w) user(u) password(p)
* Stata 14 has no short way.
local fast = c(stata_version)>=15

* The first call allows the short way; the version is 14.2 again after every call.
quietly suso config , `server' jar(`"`own'"')
_suso_test_call 14.2
assert `"$SUSO_JARFAST"'==cond(`fast', `"`own'"', "")
_suso_test_call 14.2

* A suso.jar that appears earlier on the ado-path is not picked up unasked.
adopath ++ `"`copy'"'
discard
_suso_test_call 14.2
quietly suso doctor
if `fast' assert lower(`"`r(jar_loaded)'"')==lower(`"`own'"')
adopath - `"`copy'"'

* Another file in jar(): the short way for the old file must not stay.
quietly suso config , jar(`"`other'/suso.jar"')
_suso_test_call 14.2
assert `"$SUSO_JARFAST"'==""
quietly suso config , jar(`"`copy'/suso.jar"')
_suso_test_call 14.2
assert `"$SUSO_JARFAST"'==cond(`fast', `"`copy'/suso.jar"', "")

* GraphQL without a token: Java refuses this as well.
global SUSO_AUTHTYPE bearer
global SUSO_TEST_VERSION
capture noisily _suso_gql
assert _rc==459
assert "$SUSO_RC"=="910"
assert $SUSO_TEST_VERSION==14.2

quietly suso config , clear
assert `"$SUSO_JARFAST"'==""

* Java holds a file it has opened until -discard-.
discard
foreach d in copy other {
    capture erase `"``d''/suso.jar"'
    capture rmdir `"``d''"'
}
program drop _suso_clearbridge _suso_gqlhint _suso_test_call
macro drop SUSO_TEST_VERSION
display as result "PASS: Java calls use the right suso.jar without a new search, and the version is put back"
