*===============================================================================
* suso_examples.do  —  copy a block, edit the <...> bits, run it.
* (Nothing here deletes anything. Destructive commands are shown but commented.)
*===============================================================================

*--- 1) CONNECT (once per session) --------------------------------------------
suso config , server("https://<your-server>") ///
              workspace(<workspace>) user(<api-user>) password("<password>")

* Set your questionnaire ONCE, then you never type the GUID again:
suso questionnaire list                         // <- read QuestionnaireId + Version
* suso config , guid(<GUID-from-the-list>) qver(<Version>)

suso ping                                       // "connection OK (HTTP 200)" = good
suso config , show

*--- 2) SEE DATA (loads into memory; preserve if you have data open) ----------
preserve
    suso interview list , status(Completed) all
    list InterviewId ResponsibleName Status in 1/10
restore

* suso assignment list , all
* suso interview list , all                       // uses your saved questionnaire
* suso interview stats   , id(<interview-uuid>)
* suso interview get     , id(<interview-uuid>)   // loads the answers
* suso interview history , id(<interview-uuid>)

*--- 3) REVIEW ----------------------------------------------------------------
* suso interview approve , id(<uuid>) comment("looks good")
* suso interview reject  , id(<uuid>) comment("please revisit the GPS point")
* suso interview commentbyvar , id(<uuid>) variable(sales) comment("confirm units")

*--- 4) EXPORT + DOWNLOAD (best for large pulls) ------------------------------
suso export start , type(STATA) istatus(ApprovedBySupervisor)   // guid/qver from saved default
local job = r(jobid)

* poll until it's ready, then download:
forvalues i = 1/60 {
    suso export status , id(`job')
    if "`r(exportstatus)'" == "Completed" continue, break
    sleep 5000
}
suso export download , id(`job') saving("survey_data.zip") replace
* ... or all of the above in one line:
* suso export get , type(STATA) saving("survey_data.zip") unzipw("pw") unzipto("data") replace
* ... or every version of the questionnaire, appended (survey_appended has the files and append__report.dta):
* suso export get , type(STATA) versions(all) saving("survey.zip") replace
* ... or archives that you already have, without a server:
* suso export append , files("survey_v1.zip" "survey_v2.zip") appendto("both") replace

*--- 5) PARADATA QC (timing + behaviour flags) --------------------------------
* suso paradata get , saving("paradata.zip")     // export -> download -> load events
* save para_events, replace                       // keep the raw events: most commands below replace them
* suso paradata report , saving("qc.html") replace // one-page QC report with figures
* use para_events, clear
* suso paradata report , saving("qc.html") backcheck("recheck.xlsx") replace  // and a list to check again
* suso paradata backcheck , file("recheck.xlsx")  // when the results are filled in
* use para_events, clear
* suso paradata skips , qx("qx.html") messages("review.txt") replace  // review text for supervisors
* use para_events, clear
* suso paradata flags , saving("para_flags.dta") replace
*                                                 // -> memory: 1 row/interview, f_* flags
* use para_events, clear
* suso paradata timing , by(question)             // slowest questions first
* use para_events, clear
* suso paradata timing , by(interviewer)          // per-interviewer speed/night/churn
* use para_events, clear
* suso paradata skips                             // answers removed after another answer changed

*--- 6) TEAM ------------------------------------------------------------------
* suso supervisor list , all
* suso supervisor interviewers , id(<supervisor-uuid>)
* suso interviewer actionslog , id(<interviewer-uuid>) start(2026-06-01) end(2026-06-17)

*--- 7) DANGER (commented on purpose; add , confirm to run) -------------------
* suso interview delete , id(<uuid>) confirm
* suso export cancel    , id(<jobid>) confirm
* suso workspace status , name(<ws>)
* suso workspace delete , name(<ws>) iknowthis(<ws>)
