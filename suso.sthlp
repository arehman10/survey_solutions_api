{smcl}
{vieweralsosee "[D] import" "help import"}{...}
{vieweralsosee "[D] unzipfile" "help zipfile"}{...}
{viewerjumpto "Quick start" "suso##quickstart"}{...}
{viewerjumpto "Syntax" "suso##syntax"}{...}
{viewerjumpto "List of all commands" "suso##commands"}{...}
{viewerjumpto "Connection and settings" "suso##setup"}{...}
{viewerjumpto "Options of many commands" "suso##common"}{...}
{viewerjumpto "Long lists" "suso##pagination"}{...}
{viewerjumpto "Exports" "suso##export"}{...}
{viewerjumpto "Backup" "suso##backup"}{...}
{viewerjumpto "Paradata: start here" "suso##paradata"}{...}
{viewerjumpto "Behaviour report" "suso##report"}{...}
{viewerjumpto "Combined QC suite" "suso##suite"}{...}
{viewerjumpto "Back-checks" "suso##backcheck"}{...}
{viewerjumpto "Paradata options" "suso##options"}{...}
{viewerjumpto "Timing" "suso##timing"}{...}
{viewerjumpto "Flags" "suso##flags"}{...}
{viewerjumpto "Removed answers" "suso##skips"}{...}
{viewerjumpto "Final-data checks" "suso##check"}{...}
{viewerjumpto "Questionnaire metadata" "suso##qx"}{...}
{viewerjumpto "Where the cut-offs come from" "suso##evidence"}{...}
{viewerjumpto "Assignments" "suso##assignment"}{...}
{viewerjumpto "Interviews" "suso##interview"}{...}
{viewerjumpto "Search filters" "suso##filters"}{...}
{viewerjumpto "Questionnaires" "suso##questionnaire"}{...}
{viewerjumpto "Maps" "suso##maps"}{...}
{viewerjumpto "Users and teams" "suso##users"}{...}
{viewerjumpto "Workspaces" "suso##workspace"}{...}
{viewerjumpto "Notice and statistics" "suso##settings"}{...}
{viewerjumpto "Any other request" "suso##other"}{...}
{viewerjumpto "Confirmation and audit log" "suso##destructive"}{...}
{viewerjumpto "Stored results" "suso##results"}{...}
{viewerjumpto "Longer examples" "suso##examples"}{...}
{viewerjumpto "Troubleshooting" "suso##troubleshooting"}{...}
{viewerjumpto "Requirements" "suso##requirements"}{...}
{viewerjumpto "Author" "suso##author"}{...}

{marker description}{...}
{title:suso - Survey Solutions from Stata}

{pstd}
{cmd:suso} downloads Survey Solutions data into Stata, manages assignments,
interviews, users and maps on the server, backs up a workspace, and checks the
quality of the fieldwork with paradata.{p_end}

{pstd}
For server work you need the address of the server, the short name of the
workspace, an API account, and the GUID and version of the questionnaire. The
paradata checks also work without a server, on files that you already have.{p_end}

{pstd}
{bf:Save your data first.} Commands that load a list or a result table replace
the data in memory. A command that fails leaves the data in memory as they
were.{p_end}

{pstd}
{help suso##quickstart:Download data} | {help suso##commands:All commands} |
{help suso##export:Exports} | {help suso##paradata:Paradata} |
{help suso##troubleshooting:Troubleshooting}{p_end}

{marker quickstart}{...}
{title:Quick start: download your survey data}

{pstd}
Put the commands into a do-file and replace the example server, account,
questionnaire and folders with your own. The {cmd:///} at the end of a line
continues the command on the next line; it works in do-files only.{p_end}

{dlgtab:1. Connect to your Survey Solutions server}

{p 12 12 2}{cmd:suso config, server("https://survey.example.invalid") ///}{p_end}
{p 16 16 2}{cmd:workspace("primary") user("API_USER")}{p_end}
{p 12 12 2}{cmd:suso login}{p_end}
{p 12 12 2}{cmd:suso ping}{p_end}

{pstd}
{cmd:login} opens a window for the user name and password. {cmd:ping} checks that
Stata reaches the server. The settings last until you close Stata.{p_end}

{dlgtab:2. Choose the questionnaire}

{p 12 12 2}{cmd:suso questionnaire list, all}{p_end}
{p 12 12 2}{cmd:list QuestionnaireId Version Title}{p_end}

{pstd}
Copy the GUID and the version that you need, and store them for the session. Later
commands then use them without being told:{p_end}

{p 12 12 2}{cmd:suso config, ///}{p_end}
{p 16 16 2}{cmd:guid("0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0") qver(2)}{p_end}

{dlgtab:3. Download and unpack the Stata files}

{p 12 12 2}{cmd:suso export get, type(STATA) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/data.zip") ///}{p_end}
{p 16 16 2}{cmd:unzipto("C:/survey/export") replace}{p_end}
{p 12 12 2}{cmd:return list}{p_end}

{pstd}
The command starts the export, waits until it is ready, downloads the ZIP file and
unpacks it. All interviews are included; add
{cmd:istatus(ApprovedBySupervisor)} for one status. If the server encrypts its
exports, add {cmd:unzipw("archive_password")}. See
{help suso##export:Exports}.{p_end}

{pstd}
When the questionnaire has several versions, leave out {opt unzipto()} and add
{cmd:versions(all)}. suso then appends them; see
{help suso##export_versions:several versions}.{p_end}

{dlgtab:4. Open the data}

{pstd}
Unpacking does not load anything. Open the main file yourself; rosters are separate
files that you can merge later:{p_end}

{p 12 12 2}{cmd:dir "C:/survey/export"}{p_end}

{marker syntax}{...}
{title:Syntax}

{p 8 12 2}
{cmd:suso} {it:command} [{it:action}] [{cmd:,} {it:options}]{p_end}

{pstd}
For example, in {cmd:suso interview list, status(Completed) all} the command is
{cmd:interview} and the action is {cmd:list}. Options follow one comma. Square
brackets show what may be left out; do not type them. Put quotes around file names
and texts with spaces.{p_end}

{pstd}
The underlined part of an option is its shortest spelling. Write the full name in
do-files. Plural names such as {cmd:suso interviews list} work too, and
{cmd:para}, {cmd:map} and {cmd:stats} stand for {cmd:paradata}, {cmd:maps} and
{cmd:statistics}.{p_end}

{marker commands}{...}
{title:List of all commands}

{pstd}
Click a command for its options, stored results and an example.{p_end}

{synoptset 34}{...}
{synopthdr:command}
{synoptline}
{synopt:{bf:Connection and settings}}{p_end}
{synopt:{help suso##cmd_config:config}}server, account, questionnaire and other settings{p_end}
{synopt:{help suso##cmd_login:login}}ask for user name and password{p_end}
{synopt:{help suso##cmd_ping:ping}}check the connection{p_end}
{synopt:{help suso##cmd_whoami:whoami}}your account, role and workspaces{p_end}
{synopt:{help suso##cmd_doctor:doctor}}check Stata, Java and the installed files{p_end}
{synopt:{help suso##cmd_about:about}}version and author{p_end}
{synopt:{help suso##cmd_examples:examples}}print commands to copy{p_end}
{synopt:{help suso##cmd_endpoints:endpoints}}print the names of all commands{p_end}

{synopt:{bf:Exports and backup}}{p_end}
{synopt:{help suso##export_get:export get}}start, wait, download and unpack in one step{p_end}
{synopt:{help suso##export_versions:export get, versions()}}the same for several versions, appended{p_end}
{synopt:{help suso##export_append:export append}}append versions that are on your disk{p_end}
{synopt:{help suso##export_start:export start}}start an export{p_end}
{synopt:{help suso##export_status:export status}}see how far an export is{p_end}
{synopt:{help suso##export_download:export download}}download a finished export{p_end}
{synopt:{help suso##export_extract:export extract}}unpack a ZIP file on your disk{p_end}
{synopt:{help suso##export_list:export list}}exports on the server{p_end}
{synopt:{help suso##export_cancel:export cancel}}cancel and delete an export{p_end}
{synopt:{help suso##cmd_backup:backup}}save a whole workspace{p_end}

{synopt:{bf:Paradata and quality checks}}{p_end}
{synopt:{help suso##paradata_get:paradata get}}export, download and load the events{p_end}
{synopt:{help suso##paradata_load:paradata load}}load events from a file on your disk{p_end}
{synopt:{help suso##report:paradata report}}interactive page on interviewer behaviour{p_end}
{synopt:{help suso##suite:paradata suite}}all quality pages in one file{p_end}
{synopt:{help suso##backcheck:paradata backcheck}}what the back-checks of a list found{p_end}
{synopt:{help suso##timing:paradata timing}}tables of durations and answer times{p_end}
{synopt:{help suso##flags:paradata flags}}signals by interview, or interviewers compared{p_end}
{synopt:{help suso##skips:paradata skips}}answers that were removed{p_end}
{synopt:{help suso##check:paradata check}}final data against the skip logic{p_end}
{synopt:{help suso##qx:paradata qx}}question texts, types and conditions as data{p_end}

{synopt:{bf:Assignments}}{p_end}
{synopt:{help suso##assignment_list:assignment list}}assignments as data{p_end}
{synopt:{help suso##assignment_get:assignment get}}one assignment{p_end}
{synopt:{help suso##assignment_history:assignment history}}what happened to an assignment{p_end}
{synopt:{help suso##assignment_quantitysettings:assignment quantitysettings}}whether the quantity can be changed{p_end}
{synopt:{help suso##assignment_create:assignment create}}create an assignment{p_end}
{synopt:{help suso##assignment_assign:assignment assign}}give an assignment to another person{p_end}
{synopt:{help suso##assignment_quantity:assignment quantity}}change the number of interviews{p_end}
{synopt:{help suso##assignment_downsize:assignment downsize}}set the quantity to what is collected{p_end}
{synopt:{help suso##assignment_downsize:assignment close}}the older form of {cmd:downsize}{p_end}
{synopt:{help suso##assignment_setstatus:assignment setstatus}}mark as Open or Closed{p_end}
{synopt:{help suso##assignment_setstatus:assignment changestatus}}the same as {cmd:setstatus}{p_end}
{synopt:{help suso##assignment_archive:assignment archive}}archive an assignment{p_end}
{synopt:{help suso##assignment_archive:assignment unarchive}}bring it back{p_end}
{synopt:{help suso##assignment_audio:assignment audio}}audio recording on or off{p_end}
{synopt:{help suso##assignment_targetarea:assignment targetarea}}set the target area{p_end}

{synopt:{bf:Interviews and appointments}}{p_end}
{synopt:{help suso##interview_list:interview list}}interviews as data{p_end}
{synopt:{help suso##interview_search:interview search}}find interviews by status, person, date, cover page{p_end}
{synopt:{help suso##interview_count:interview count}}number of interviews by status{p_end}
{synopt:{help suso##interview_gps:interview gps}}coordinates of a GPS question{p_end}
{synopt:{help suso##calendar_list:calendar list}}appointments, and which are overdue{p_end}
{synopt:{help suso##interview_get:interview get}}answers of one interview{p_end}
{synopt:{help suso##interview_stats:interview stats}}counts for one interview{p_end}
{synopt:{help suso##interview_history:interview history}}what happened to one interview{p_end}
{synopt:{help suso##interview_pdf:interview pdf}}save one interview as PDF{p_end}
{synopt:{help suso##interview_approve:interview approve}}approve as supervisor{p_end}
{synopt:{help suso##interview_approve:interview hqapprove}}approve as headquarters{p_end}
{synopt:{help suso##interview_approve:interview hqunapprove}}take back a headquarters approval{p_end}
{synopt:{help suso##interview_reject:interview reject}}reject as supervisor{p_end}
{synopt:{help suso##interview_reject:interview hqreject}}reject as headquarters{p_end}
{synopt:{help suso##interview_assign:interview assign}}give to another interviewer{p_end}
{synopt:{help suso##interview_assign:interview assignsupervisor}}give to another supervisor{p_end}
{synopt:{help suso##interview_comment:interview comment}}comment on a question, by its identifier{p_end}
{synopt:{help suso##interview_commentbyvar:interview commentbyvar}}comment on a question, by its variable name{p_end}
{synopt:{help suso##interview_delete:interview delete}}delete an interview{p_end}

{synopt:{bf:Questionnaires and maps}}{p_end}
{synopt:{help suso##questionnaire_list:questionnaire list}}questionnaires on the server{p_end}
{synopt:{help suso##questionnaire_get:questionnaire get}}versions of one questionnaire{p_end}
{synopt:{help suso##questionnaire_document:questionnaire document}}save the definition as JSON{p_end}
{synopt:{help suso##questionnaire_items:questionnaire items}}questions, types and answer options as data{p_end}
{synopt:{help suso##questionnaire_interviews:questionnaire interviews}}interviews of one questionnaire{p_end}
{synopt:{help suso##questionnaire_audio:questionnaire audio}}audio recording on or off{p_end}
{synopt:{help suso##questionnaire_criticality:questionnaire criticality}}what happens with critical errors{p_end}
{synopt:{help suso##maps_list:maps list}}maps of the workspace, and who has them{p_end}
{synopt:{help suso##maps_upload:maps upload}}upload maps{p_end}
{synopt:{help suso##maps_assign:maps assign}}give a map to an interviewer{p_end}
{synopt:{help suso##maps_assign:maps unassign}}take it back{p_end}
{synopt:{help suso##maps_delete:maps delete}}delete one map{p_end}
{synopt:{help suso##maps_deleteall:maps deleteall}}delete every map of a workspace{p_end}

{synopt:{bf:People and workspaces}}{p_end}
{synopt:{help suso##user_get:user get}}one user{p_end}
{synopt:{help suso##user_create:user create}}create a user{p_end}
{synopt:{help suso##user_archive:user archive}}archive a user{p_end}
{synopt:{help suso##user_archive:user unarchive}}bring a user back{p_end}
{synopt:{help suso##supervisor_list:supervisor list}}supervisors{p_end}
{synopt:{help suso##supervisor_get:supervisor get}}one supervisor{p_end}
{synopt:{help suso##supervisor_interviewers:supervisor interviewers}}the team of a supervisor{p_end}
{synopt:{help suso##interviewer_get:interviewer get}}one interviewer{p_end}
{synopt:{help suso##interviewer_actionslog:interviewer actionslog}}what an interviewer did on the tablet{p_end}
{synopt:{help suso##workspace_list:workspace list}}workspaces{p_end}
{synopt:{help suso##workspace_get:workspace get}}one workspace{p_end}
{synopt:{help suso##workspace_status:workspace status}}whether a workspace can be deleted{p_end}
{synopt:{help suso##workspace_create:workspace create}}create a workspace{p_end}
{synopt:{help suso##workspace_create:workspace update}}change its display name{p_end}
{synopt:{help suso##workspace_enable:workspace enable}}enable a workspace{p_end}
{synopt:{help suso##workspace_enable:workspace disable}}disable a workspace{p_end}
{synopt:{help suso##workspace_delete:workspace delete}}delete a workspace{p_end}
{synopt:{help suso##workspace_assign:workspace assign}}give users access to workspaces{p_end}

{synopt:{bf:Notice, statistics, other requests}}{p_end}
{synopt:{help suso##settings_get:settings globalnotice get}}show the notice of the workspace{p_end}
{synopt:{help suso##settings_set:settings globalnotice set}}change it{p_end}
{synopt:{help suso##settings_clear:settings globalnotice clear}}remove it{p_end}
{synopt:{help suso##statistics_questionnaires:statistics questionnaires}}questionnaires with data{p_end}
{synopt:{help suso##statistics_questions:statistics questions}}questions that can be tabulated{p_end}
{synopt:{help suso##statistics_report:statistics report}}table of answers by team or interviewer{p_end}
{synopt:{help suso##cmd_raw:raw}}any other request to the REST service{p_end}
{synopt:{help suso##cmd_graphql:graphql}}any other request to the GraphQL service{p_end}
{synoptline}

{marker setup}{...}
{title:Connection and settings}

{pstd}
Set the server once in each Stata session. Use an API account of the workspace;
{cmd:suso whoami} tells you what an account may see. Settings are kept only until
Stata is closed.{p_end}

{pstd}
If the user name or password is missing, the first request opens the window of
{cmd:suso login}. Do not keep passwords in do-files that you share.{p_end}

{pstd}
{bf:Batch runs} have no window. A request without a user name or password stops there
with return code 198 and says what is missing. Give the user with
{cmd:suso config, user()}, and put the password into the environment variable
{cmd:SUSO_PASSWORD} before Stata starts; suso reads it by itself.{p_end}

{marker cmd_config}{...}
{p 4 8 2}{cmd:suso config} [{cmd:,} {opt server(url)} {opt w:orkspace(name)}
{opt u:ser(name)} {opt p:assword(text)} {opt auth(basic|bearer)} {opt token(text)}
{opt guid(id)} {opt qver(#)} {opt exportp:w(text)}
{opt proxyh:ost(name)} {opt proxyport(#)} {opt proxyu:ser(name)}
{opt proxypass(text)} {opt noproxy} {opt insecure} {opt noinsecure}
{opt connt:imeout(ms)} {opt readt:imeout(ms)} {opt max:rows(#)}
{opt audit:file(file)} {opt jar(file)} {opt show} {opt clear}]{p_end}

{pmore}
Stores settings for this session. Without options it shows them. You can call it as
often as you like; only the settings that you name change.{p_end}

{phang2}{opt server(url)} is the address of the server, for example
{cmd:https://demo.mysurvey.solutions}, without the workspace. An address that holds a user
name or password is refused, and no setting changes.{p_end}
{phang2}{opt workspace(name)} is the short name of the workspace, as in the address of
its web pages, for example {cmd:primary}.{p_end}
{phang2}{opt user(name)} and {opt password(text)} belong to the API account.{p_end}
{phang2}{opt auth(basic|bearer)} is the way to sign in; the default is
{cmd:auth(basic)}. {opt token(text)} gives a bearer token; without a user and password
it also selects {cmd:auth(bearer)}.{p_end}
{phang2}{opt guid(id)} and {opt qver(#)} name the questionnaire that later commands use
when you do not give one.{p_end}
{phang2}{opt exportpw(text)} is the password of encrypted exports. It is used whenever a
command unpacks a file and you give no password there.{p_end}
{phang2}{opt proxyhost(name)}, {opt proxyport(#)}, {opt proxyuser(name)} and
{opt proxypass(text)} describe a proxy. It is used only once a port (1 to 65535) is
given. {opt noproxy} removes these settings.{p_end}
{phang2}{opt insecure} skips the check of the server's security certificate, and
{opt noinsecure} restores it. Use it only as a last resort; downloads are refused while
it is on.{p_end}
{phang2}{opt conntimeout(ms)} is the longest time to connect, and {opt readtimeout(ms)} the
longest time to wait for an answer, both in {bf:milliseconds}. For the first the default is
{cmd:conntimeout(30000)}, 30 seconds; for the second the default is
{cmd:readtimeout(300000)}, 5 minutes.{p_end}
{phang2}{opt maxrows(#)} is the largest number of rows that one list may load; the default
is {cmd:maxrows(100000)}. It does not limit exports or paradata.{p_end}
{phang2}{opt auditfile(file)} is the log of changes made on the server; see
{help suso##destructive:Confirmation and audit log}.{p_end}
{phang2}{opt jar(file)} is the full path of {cmd:suso.jar}, needed only when it is not
beside {cmd:suso.ado}.{p_end}
{phang2}{opt show} shows the settings; passwords stay hidden. {opt clear} removes all
settings; other options on the same line are applied afterwards.{p_end}

{p 12 12 2}{cmd:suso config, server("https://survey.example.invalid") ///}{p_end}
{p 16 16 2}{cmd:workspace(primary) user(API_USER)}{p_end}
{p 12 12 2}{cmd:suso config, show}{p_end}

{marker cmd_login}{...}
{p 4 8 2}{cmd:suso login}{p_end}

{pmore}
Opens a window that asks for the user name and password and stores them for this
session. The password is not shown. It needs a screen: in a batch run the command stops
with return code 198.{p_end}

{marker cmd_ping}{...}
{p 4 8 2}{cmd:suso ping} [{cmd:,} {opt verbose}]{p_end}

{pmore}
Sends one small request and says whether the server answered. The account needs the
right to see exports.{p_end}

{pmore}
Stored results: {cmd:r(http)}, which is 200 when all is well.{p_end}

{p 12 12 2}{cmd:suso ping}{p_end}

{marker cmd_whoami}{...}
{p 4 8 2}{cmd:suso whoami} [{cmd:,} {opt verbose}]{p_end}

{pmore}
Shows the user, the role and the workspaces of the account, and warns when the
workspace of this session is not among them. The data in memory stay.{p_end}

{pmore}
Stored results: {cmd:r(user)}, {cmd:r(user_id)}, {cmd:r(role)}, {cmd:r(workspaces)} and
{cmd:r(in_workspace)} (1 when the workspace of the session is among them).{p_end}

{p 12 12 2}{cmd:suso whoami}{p_end}

{marker cmd_doctor}{...}
{p 4 8 2}{cmd:suso doctor} [{cmd:,} {opt strict}]{p_end}

{pmore}
Checks Stata, Java and {cmd:suso.jar}, and shows the settings. Run it first when
something does not work. Stata holds on to a {cmd:suso.jar} that it has used: before an update,
type {cmd:discard}. If {cmd:net install} then still says that {cmd:suso.jar} already exists, close
Stata, open it and install before you use suso.{p_end}

{phang2}{opt strict} stops with return code 459 when a check fails. Without it the
result is only shown.{p_end}

{pmore}
Stored results: {cmd:r(ok)} (1 or 0), {cmd:r(ado_build)}, {cmd:r(backend_build)},
{cmd:r(java_version)}, {cmd:r(jar_asked)} (the file that suso wants) and
{cmd:r(jar_loaded)} (the file that Stata is running).{p_end}

{p 12 12 2}{cmd:suso doctor}{p_end}

{marker cmd_about}{...}
{p 4 8 2}{cmd:suso about}{p_end}

{pmore}
Shows the version and the author. {cmd:suso version} is the same.{p_end}

{pmore}
Stored results: {cmd:r(version)}, {cmd:r(build)} and {cmd:r(expected_backend)}.{p_end}

{p 12 12 2}{cmd:suso about}{p_end}

{marker cmd_examples}{...}
{p 4 8 2}{cmd:suso examples}{p_end}

{pmore}
Prints short commands to copy.{p_end}

{p 12 12 2}{cmd:suso examples}{p_end}

{marker cmd_endpoints}{...}
{p 4 8 2}{cmd:suso endpoints}{p_end}

{pmore}
Prints the names of all commands on one screen.{p_end}

{p 12 12 2}{cmd:suso endpoints}{p_end}

{marker common}{...}
{title:Options of many commands}

{pstd}
These options mean the same wherever a syntax line shows them. They are not repeated
below each command.{p_end}

{phang}{opt guid(id)} and {opt qver(#)} name the questionnaire by its GUID and version. Left
out, the values of {cmd:suso config} are used.{p_end}

{phang}{opt anyquestionnaire} ignores the questionnaire stored with {cmd:suso config}
and lists all of them. Without it a line on the screen says that only that questionnaire
is listed.{p_end}

{phang}{opt all} loads every row; see {help suso##pagination:Long lists}.{p_end}

{phang}{opt limit(#)} loads at most # rows. The default is no limit other than
{cmd:suso config, maxrows()}.{p_end}

{phang}{opt offset(#)} loads one page only, by its number, starting with 1.{p_end}

{phang}{opt pagesize(#)} is the number of rows in one request. You rarely need it: by
default suso asks for as many as the server allows. For commands that use GraphQL
(search, count, gps, calendar, maps and {cmd:graphql}) the default is
{cmd:pagesize(100)}, which is also the most.{p_end}

{phang}{opt saving(file)} names the file to write. A file name without a folder goes to
Stata's current folder; type {cmd:pwd} to see it.{p_end}

{phang}{opt replace} allows an existing file to be replaced.{p_end}

{phang}{opt confirm} says that you really want to change or delete something. Without it
the command only tells you what it would do and stops with return code 1.{p_end}

{phang}{opt workspace(name)}, for maps and {cmd:graphql}, uses another workspace than
the one of the session.{p_end}

{phang}{opt usews} sends a workspace command through the workspace of the session
instead of the root of the server. For {cmd:list}, {cmd:get}, {cmd:update} and
{cmd:assign} suso tries this by itself when the server refuses the first request.{p_end}

{phang}{opt verbose} shows each request, its address and the status of the answer. Add
it first when a command behaves in an unexpected way.{p_end}

{pstd}
{bf:Persons.} Where a syntax line says {it:login}, give the login name. The UserId (a
GUID) works too, except in the {help suso##filters:search filters}, {cmd:maps assign},
{cmd:maps unassign} and {cmd:user create}. When the server does not know the name, the
command stops with return code 111 or 459 and nothing is changed. Administrator accounts
cannot be looked up.{p_end}

{marker pagination}{...}
{title:Long lists}

{pstd}
The server sends long lists in pages. The commands with the option {cmd:all} load
{bf:one page} when you give neither {cmd:all} nor {cmd:limit()}, and a line on the
screen gives the total on the server. Add {cmd:all} for every row, or {cmd:limit(200)}
for the first 200; suso then reads as many pages as needed. {cmd:interview search},
{cmd:calendar list} and {cmd:maps list} always load everything.{p_end}

{pstd}
After every list {cmd:r(nobs)} is the number of rows loaded, {cmd:r(totalcount)} the
number on the server if it says so, and {cmd:r(incomplete)} is 1 when rows are missing
that you asked for. Compare {cmd:r(nobs)} with {cmd:r(totalcount)} before you use a list
as complete. The most rows that one list loads is {cmd:suso config, maxrows()}. If the
server sends the same page twice, the command stops with return code 459 and leaves your
data alone.{p_end}

{pstd}
A column becomes a Stata date only when every value in it is a date or empty. Otherwise it
stays text.{p_end}

{marker export}{...}
{title:Exports}

{pstd}
{cmd:suso export get} does everything in one step and is the right choice for most
work. The other commands do the same steps one at a time. An export prepares files on
the server and downloads them as one ZIP file; nothing is loaded into Stata.{p_end}

{pstd}
{opt type(type)} is one of these, in any mix of capital and small letters:{p_end}

{synoptset 22 tabbed}{...}
{synopt:{cmd:STATA}, {cmd:SPSS}, {cmd:Tabular}}the answers, as Stata, SPSS or tab-delimited files{p_end}
{synopt:{cmd:Paradata}}the events of all interviews; see {help suso##paradata:Paradata}{p_end}
{synopt:{cmd:Binary}}pictures and audio answers{p_end}
{synopt:{cmd:AudioAudit}}recordings made in the background during the interview{p_end}
{synopt:{cmd:DDI}}a description of the variables in DDI format{p_end}

{pstd}
{opt istatus(status)} is the status of the interviews to include: {cmd:All},
{cmd:SupervisorAssigned}, {cmd:InterviewerAssigned}, {cmd:Completed},
{cmd:RejectedBySupervisor}, {cmd:ApprovedBySupervisor}, {cmd:RejectedByHeadquarters} or
{cmd:ApprovedByHeadquarters}. The default is {cmd:istatus(All)}. Misspelt types and
statuses stop with return code 198 before anything is sent.{p_end}

{pstd}
{opt from(date)} and {opt to(date)} keep interviews by the date of their {it:last change}, not by
the date of the interview. Dates are in UTC, written {cmd:2026-12-01} or
{cmd:2026-12-01T14:30:00}.{p_end}

{pstd}
Two settings of the server change the files. Geography answers (areas and lines) are
exported as WKT text by default since 26.04; the format is a setting of the workspace
and cannot be chosen here. From 26.09 the server writes the character {cmd:|} in
exported text with an escape in front. Letting the server send an export to cloud
storage is not supported: download the file and copy it.{p_end}

{marker export_get}{...}
{p 4 8 2}{cmd:suso export get,} {opt type(type)} {opt saving(file.zip)}
[{opt guid(id)} {opt qver(#)} {opt istatus(status)} {opt from(date)} {opt to(date)}
{opt meta} {opt nometa} {opt paradatar:educed} {opt translation(id)}
{opt unzip} {opt unzipto(folder)} {opt unzipw(password)}
{opt polls:ecs(#)} {opt jobt:imeout(#)} {opt replace} {opt verbose}]{p_end}

{pmore}
Starts an export, waits until it is ready, downloads the ZIP file and, if you ask for
it, unpacks it. A missing folder for the ZIP file is created. If no interview matches,
nothing is downloaded and {cmd:r(status)} is {cmd:NoFile}.{p_end}

{phang2}{opt nometa} leaves the questionnaire files out of the ZIP file. They are included
otherwise, so {opt meta} is not needed here.{p_end}
{phang2}{opt paradatareduced} asks for the short form of a paradata export. It leaves out
events that the quality checks use; prefer the full form.{p_end}
{phang2}{opt translation(id)} exports the texts in this translation of the
questionnaire; the identifier (UUID) is shown in Headquarters.{p_end}
{phang2}{opt unzip} unpacks into a folder with the name of the ZIP file, beside it. {opt unzipto(folder)}
unpacks into this folder instead, also when it exists already. {opt unzipw(password)}
gives the password of an encrypted file and unpacks it. The last
two need no {opt unzip}.{p_end}
{phang2}{opt pollsecs(#)} is the number of seconds between two looks at the progress;
the default is {cmd:pollsecs(10)}. Up to three looks in a row may fail.{p_end}
{phang2}{opt jobtimeout(#)} is the longest time in seconds to wait for the server to
prepare the files; the default is {cmd:jobtimeout(3600)}, one hour.{p_end}

{pmore}
Stored results: {cmd:r(status)} ({cmd:Completed} or {cmd:NoFile}), {cmd:r(jobid)}, the
{help suso##export_files:results of the download} and {cmd:r(prepare_seconds)}, the
seconds that the server needed.{p_end}

{p 12 12 2}{cmd:suso export get, type(STATA) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/approved.zip") ///}{p_end}
{p 16 16 2}{cmd:istatus(ApprovedBySupervisor) unzip replace}{p_end}

{marker export_versions}{...}
{p 4 8 2}{cmd:suso export get,} {opt type(STATA)} {opt ver:sions(all|numlist)} {opt saving(file.zip)}
[{opt append:to(folder)} {opt clear} {opt guid(id)} {opt istatus(status)}
{opt from(date)} {opt to(date)} {opt meta} {opt nometa} {opt translation(id)}
{opt unzipw(password)} {opt polls:ecs(#)} {opt jobt:imeout(#)} {opt replace}
{opt verbose}]{p_end}

{pmore}
Exports several versions of one questionnaire and {bf:appends} them: one Stata file with the
interviews of all versions, one file for each roster, and the variable
{cmd:questionnaire__version} in each file. {opt versions(all)} takes every version that the
server has; {cmd:versions(2 4)} or {cmd:versions(2/5)} names them. The versions are
exported one after the other, because the server prepares one version at a time.{p_end}

{phang2}{opt saving(hh.zip)} gives the names: {cmd:hh_v1.zip} and the folder {cmd:hh_v1} for
version 1, and so on, and {cmd:hh_appended} for the appended files.{p_end}
{phang2}{opt appendto(folder)} puts the appended files into another folder.{p_end}
{phang2}{opt clear} opens the appended main file. Without it the data in memory stay.{p_end}
{phang2}{opt replace} replaces the ZIP files and the appended files of an earlier run. When a
version has no interviews this time, its old ZIP file stays, and the command names it.{p_end}
{phang2}The other options are those of {help suso##export_get:export get}. Leave out
{cmd:qver()} and {cmd:unzipto()}. {cmd:unzip} is not needed: every archive is unpacked.{p_end}

{pmore}
A version without interviews for your {opt istatus()} and dates is left out and named in
{cmd:r(nofile)}. When one version fails, nothing is appended. The ZIP files that are already
on your disk stay, and {help suso##export_append:export append} can use them later.{p_end}

{pmore}
Stored results: those of {help suso##export_append:export append},
{cmd:r(status)} ({cmd:Completed} or {cmd:NoFile}), {cmd:r(archives)} and {cmd:r(nofile)}.{p_end}

{p 12 12 2}{cmd:suso export get, type(STATA) versions(all) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/hh.zip") clear}{p_end}
{p 12 12 2}{cmd:tabulate questionnaire__version}{p_end}

{pmore}
See {help suso##append_rules:what happens when versions differ}.{p_end}

{marker zip_password}{...}
{pstd}
{bf:Passwords with special characters.} Stata replaces macros in what you type before
suso sees it. Write a backslash before each dollar sign and before an opening
backtick: the password {cmd:qa$QA_LITERAL} is entered as
{cmd:unzipw("qa\$QA_LITERAL")}, and {cmd:qa`QA_LITERAL'pw} as
{cmd:unzipw("qa\`QA_LITERAL'pw")}. A backslash before a star stays as it is: {cmd:qa\*pw}
is entered as {cmd:unzipw("qa\*pw")}. The same holds for
{cmd:suso config, exportpw()}.{p_end}

{marker export_files}{...}
{pstd}
{bf:Files, copies and results.} Downloads need a checked HTTPS connection. A download
that fails never replaces your old file; one that succeeds with {cmd:replace} keeps a
copy of the old file. Files are checked while they are unpacked; other files in the
folder stay, and replaced files are kept below {cmd:.suso-backups} in that folder. If
unpacking is interrupted, the next attempt tells you what to do with the files that were
left. These results are stored:{p_end}

{synoptset 26 tabbed}{...}
{synopt:{cmd:r(saved)}, {cmd:r(bytes)}}file written, and its size{p_end}
{synopt:{cmd:r(sha256)}}fingerprint of the file{p_end}
{synopt:{cmd:r(backup)}}copy of the file that was replaced, if any{p_end}
{synopt:{cmd:r(attempts)}}number of attempts to download{p_end}
{synopt:{cmd:r(elapsed_seconds)}}seconds that the download took; {cmd:r(download_seconds)} is
the same number{p_end}
{synopt:{cmd:r(unzipdir)}, {cmd:r(unzipped)}}folder with the unpacked files, and how many{p_end}
{synopt:{cmd:r(unzip_bytes)}, {cmd:r(unzip_seconds)}}their size, and the time needed{p_end}
{synopt:{cmd:r(manifest)}}list of the unpacked files with their fingerprints{p_end}
{synopt:{cmd:r(unzip_backup)}}folder with files that were replaced, if any{p_end}

{marker export_start}{...}
{p 4 8 2}{cmd:suso export start,} {opt type(type)}
[{opt istatus(status)} {opt guid(id)} {opt qver(#)} {opt from(date)} {opt to(date)}
{opt meta} {opt nometa} {opt paradatar:educed} {opt translation(id)}
{opt verbose}]{p_end}

{pmore}
Starts an export and returns at once. The options are those of
{help suso##export_get:export get}.{p_end}

{phang2}{opt meta} asks for the questionnaire files to be included, and {opt nometa} for them to
be left out. Without either the server decides.{p_end}
{phang2}{opt paradatareduced} and {opt translation(id)}: see
{help suso##export_get:export get}.{p_end}

{pmore}
Stored results: {cmd:r(jobid)}, the number of the export, and every other {it:field} of the
server's answer as {cmd:r(}{it:field}{cmd:)}. Keep the number in a local before the next command
replaces {cmd:r()}.{p_end}

{p 12 12 2}{cmd:suso export start, type(STATA)}{p_end}
{p 12 12 2}{cmd:local job "`r(jobid)'"}{p_end}

{marker export_status}{...}
{p 4 8 2}{cmd:suso export status,} {opt id(#)} [{opt verbose}]{p_end}

{pmore}
Shows how far an export is. {opt id(#)} is the number from {cmd:export start} or
{cmd:export list}. If the export failed, the reason that the server gives is shown. The
percentage can start again between two stages, and it is not the progress of a
download.{p_end}

{pmore}
Stored results: {cmd:r(exportstatus)} ({cmd:Created}, {cmd:Running}, {cmd:Completed},
{cmd:Fail} or {cmd:Canceled}), {cmd:r(hasexportfile)}, {cmd:r(progress)},
{cmd:r(eta)} (while it runs), {cmd:r(error)} (when it failed),
{cmd:r(preparation_state)}, and every {it:field} of the server's answer as
{cmd:r(}{it:field}{cmd:)}.{p_end}

{p 12 12 2}{cmd:suso export status, id(`job')}{p_end}

{marker export_download}{...}
{p 4 8 2}{cmd:suso export download,} {opt id(#)} {opt saving(file.zip)}
[{opt unzip} {opt unzipto(folder)} {opt unzipw(password)} {opt replace}
{opt verbose}]{p_end}

{pmore}
Downloads an export that is {cmd:Completed} and has a file. {opt id(#)} is its number. If
a download fails, repeat this command with the same number; a new export is not
needed.{p_end}

{phang2}{opt unzip}, {opt unzipto(folder)} and {opt unzipw(password)}: see
{help suso##export_get:export get}.{p_end}

{pmore}
Stored results: the {help suso##export_files:results of the download}.{p_end}

{p 12 12 2}{cmd:suso export download, id(`job') ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/data.zip") replace unzip}{p_end}

{marker export_extract}{...}
{p 4 8 2}{cmd:suso export extract,} {opt file(file.zip)}
[{opt unzip:to(folder)} {opt unzipw(password)}]{p_end}

{pmore}
Unpacks a ZIP file that is already on your disk. No server is contacted, and the data in
memory stay.{p_end}

{phang2}{opt file(file.zip)} is the file. {opt unzipto(folder)} and
{opt unzipw(password)}: see {help suso##export_get:export get}. Without
{opt unzipto(folder)} the files go to a folder with the name of the ZIP file.{p_end}

{pmore}
Stored results: {cmd:r(archive)}, {cmd:r(nfiles)}, {cmd:r(unzipdir)},
{cmd:r(unzipped)}, {cmd:r(manifest)}, {cmd:r(unzip_backup)}, {cmd:r(unzip_bytes)} and
{cmd:r(unzip_seconds)}.{p_end}

{p 12 12 2}{cmd:suso export extract, file("C:/survey/data.zip") ///}{p_end}
{p 16 16 2}{cmd:unzipto("C:/survey/export")}{p_end}

{marker export_append}{...}
{p 4 8 2}{cmd:suso export append,} {opt file:s(names)} {opt append:to(folder)}
[{opt ver:sions(numlist)} {opt unzipw(password)} {opt replace} {opt clear}
{opt verbose}]{p_end}

{pmore}
Appends exports of several versions that are already on your disk. No server is
contacted. Use it for archives that you downloaded by hand, one version at a time.{p_end}

{phang2}{opt files(names)} are the STATA exports, one for each version: ZIP files, or folders
with the unpacked files. Put each name in quotes. A ZIP file is unpacked into the folder with
its name, beside it. Files there with the same names are replaced, and a copy is kept below
{cmd:.suso-backups}. If you corrected files in that folder, give the folder and not the ZIP
file. When suso extracted several archives into one folder, only the files of the last one are
used, and the others are named.{p_end}
{phang2}{opt appendto(folder)} is the folder for the appended files. The ZIP files stay as
they are.{p_end}
{phang2}{opt versions(numlist)} gives the version of each file, in the order of
{opt files()}. It is needed only when an export does not say its version, in
{cmd:export__info.json} or in a name such as {cmd:hh_2_STATA_All.zip} or {cmd:hh_v2.zip}.{p_end}
{phang2}{opt unzipw(password)} is the password of encrypted files, {opt replace} allows
appended files of an earlier run to be replaced, and {opt clear} opens the appended main
file.{p_end}

{pmore}
Stored results: {cmd:r(main)}, the appended main file; {cmd:r(dir)}, its folder;
{cmd:r(files)}, the names of all appended files; {cmd:r(report)}, the list of differences;
{cmd:r(versions)}; {cmd:r(empty)}, versions without interviews; {cmd:r(n_versions)},
{cmd:r(n_files)}, {cmd:r(n_interviews)}; {cmd:r(n_conflicts)}, the differences that need a
decision; and {cmd:r(n_notes)}, the others.{p_end}

{p 12 12 2}{cmd:suso export append, ///}{p_end}
{p 16 16 2}{cmd:files("C:/survey/hh_1.zip" "C:/survey/hh_2.zip") ///}{p_end}
{p 16 16 2}{cmd:versions(1 2) appendto("C:/survey/both") clear}{p_end}

{marker append_rules}{...}
{pstd}
{bf:What happens when versions differ.} No answer is changed without a line in the
report, and no answer code is ever recoded.{p_end}

{phang2}o {bf:New and removed questions.} Every variable of every version that has rows in the
file is kept. It is missing, or empty text, for the interviews of a version without it. The
order, the variable labels and the formats are those of the newest version with rows. A variable
that only versions without rows have is left out, and the report names it.{p_end}
{phang2}o {bf:An answer code with a new meaning.} The code stays. When interviews of both
versions use it, the value label shows both meanings, for example
{cmd:Mobile money [v2] / Other [v1]}. Plain {helpb append} would show the meaning of one version
for all. A number that has no option text in its own version never gets the text of another
version.{p_end}
{phang2}o {bf:The same answer under another code.} When interviews of both versions have the
answer, the label says which code belongs to which version, for example {cmd:No [v2]} and
{cmd:No [v1]}.{p_end}
{phang2}o {bf:Number in one version, text in another.} The variable is text in all versions;
answer codes become the option texts. When only one of the versions has answers, its
type is kept.{p_end}
{phang2}o {bf:Multi-select questions.} When the option behind a column changed and both versions
have answers in it, its variable label ends with {cmd:[differs by version]}. When only one version
has answers, the label shows the option of that version.{p_end}
{phang2}o {bf:Renamed or moved.} A question that moved to another roster, and a roster with a new
name, stay in both files. The report names them.{p_end}
{phang2}o {bf:The same interview in two versions} stops the command with return code
459. Usually one export was given twice.{p_end}

{pstd}
{cmd:append__report.dta} in the folder of the appended files lists every difference. Rows with
{cmd:level} {cmd:check} need your decision before analysis; {cmd:note} is for
information.{p_end}

{pstd}
Two things cannot be seen in an export. The first is a question that means something else but has
the same name, type and text. The second is a change after the first 80 characters of a question
text. For a multi-select column these 80 characters hold the question text and the option
together, so behind a long question text the whole option can be hidden. The note {cmd:cut labels}
in the report names the questions where this can happen.{p_end}

{p 12 12 2}{cmd:use "C:/survey/both/append__report.dta", clear}{p_end}
{p 12 12 2}{cmd:list file variable kind detail if level=="check"}{p_end}

{marker export_list}{...}
{p 4 8 2}{cmd:suso export list} [{cmd:,} {opt type(type)} {opt istatus(status)}
{opt guid(id)} {opt qver(#)} {opt estatus(status)} {opt has:file}
{opt any:questionnaire} {opt all} {opt limit(#)} {opt offset(#)} {opt pages:ize(#)}
{opt verbose}]{p_end}

{pmore}
Loads the exports on the server, one row for each.{p_end}

{phang2}{opt type(type)} and {opt istatus(status)} keep one type and one interview
status. Here all are listed when you leave them out.{p_end}
{phang2}{opt estatus(status)} keeps one export status: {cmd:Created}, {cmd:Running},
{cmd:Completed}, {cmd:Fail} or {cmd:Canceled}.{p_end}
{phang2}{opt hasfile} keeps exports that still have a file to download.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso export list, type(STATA) hasfile all}{p_end}

{marker export_cancel}{...}
{p 4 8 2}{cmd:suso export cancel,} {opt id(#)} [{opt confirm} {opt verbose}]{p_end}

{pmore}
Cancels a running export, or deletes a finished one from the server. {opt id(#)} is its
number. It needs {opt confirm} and is written to the
{help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso export cancel, id(7) confirm}{p_end}

{marker backup}{...}
{title:Backup of a workspace}

{marker cmd_backup}{...}
{p 4 8 2}{cmd:suso backup,} {opt dir(folder)} [{opt type:s(list)}
{opt istatus(status)} {opt nometa} {opt arch:ived} {opt interv:iewers}
{opt noe:xports} {opt noq:uestionnaires} {opt now:orkspace}
{opt polls:ecs(#)} {opt jobt:imeout(#)} {opt verbose}]{p_end}

{pmore}
Saves a whole workspace: every questionnaire version as JSON, one export of each version
for every type, and the lists of assignments and supervisors as Stata files. If one
export fails, the backup goes on and counts the failure. The data in memory stay.{p_end}

{pmore}
Each run makes a new folder inside {opt dir(folder)}, so older backups are never
touched. It holds {cmd:questionnaires}, {cmd:exports}, {cmd:workspace} and the file
{cmd:backup_status.txt}, which begins with COMPLETE, PARTIAL (something failed) or
INCOMPLETE (the run was stopped). A line with LIMITED says that a list was cut
short.{p_end}

{phang2}{opt types(list)} are the types of export, separated by blanks or commas; see
{help suso##export:Exports}. The default is {cmd:types(STATA)}.{p_end}
{phang2}{opt istatus(status)} keeps interviews of one status; the default is
{cmd:istatus(All)}.{p_end}
{phang2}{opt nometa} leaves the questionnaire files out of the exports.{p_end}
{phang2}{opt archived} adds the archived assignments, and {opt interviewers} adds all
interviewers with their supervisors (at least one request for each supervisor).{p_end}
{phang2}{opt noexports}, {opt noquestionnaires} and {opt noworkspace} leave out that part. {opt noworkspace}
cannot be combined with {opt archived} or
{opt interviewers}.{p_end}
{phang2}{opt pollsecs(#)} and {opt jobtimeout(#)} are as for
{help suso##export_get:export get}, for each export; default {cmd:pollsecs(10)} and
default {cmd:jobtimeout(3600)}.{p_end}

{pmore}
Stored results: {cmd:r(ok)} exports saved, {cmd:r(skipped)} exports without data,
{cmd:r(failed)} failures, {cmd:r(complete)} (1 when nothing failed), {cmd:r(scope)} (lists
that {cmd:suso config, maxrows()} cut short; empty when none), {cmd:r(dir)} the folder of
this run and {cmd:r(root)} the folder that you gave.{p_end}

{p 12 12 2}{cmd:suso backup, dir("C:/survey/backup") types(STATA Paradata) ///}{p_end}
{p 16 16 2}{cmd:archived interviewers}{p_end}

{marker paradata}{...}
{title:Paradata: start here}

{pstd}
Paradata are the events that the tablet records during an interview: each answer, each
removed answer, each pause, with the time and the person. suso turns them into timing
tables, signals and web pages. {bf:A signal is a reason to look at an interview, never}
{bf:proof of misconduct.}{p_end}

{phang}{bf:One page to look at first.} {help suso##report:paradata report} makes a web page
with the interviews to review. {help suso##suite:paradata suite} adds the removed answers
and the checks of the final data in the same file.{p_end}

{phang}{bf:A second look by phone or visit.} Both pages can write a list of interviews to
check again, and {help suso##backcheck:paradata backcheck} counts what the checks
found.{p_end}

{phang}{bf:Tables for your own work.} {help suso##timing:paradata timing} gives durations,
{help suso##flags:paradata flags} six yes/no signals for each interview or a comparison of
the interviewers, and {help suso##skips:paradata skips} the answers that were
removed.{p_end}

{phang}{bf:The final data.} {help suso##check:paradata check} compares the exported answers
with the skip logic of the questionnaire. It needs no paradata.{p_end}

{pstd}
Work in this order: load the events once, save them, and open the saved file again before
each command, because most commands replace the events by their result.{p_end}

{p 12 12 2}{cmd:suso paradata load, file("C:/survey/paradata.tab")}{p_end}
{p 12 12 2}{cmd:save "C:/survey/events.dta", replace}{p_end}

{synoptset 26 tabbed}{...}
{synopthdr:command}
{synoptline}
{synopt:{cmd:get}, {cmd:load}}leave the events in memory, one row for each event{p_end}
{synopt:{cmd:suite}}puts back the events that were in memory{p_end}
{synopt:{cmd:backcheck}}does not touch the data in memory{p_end}
{synopt:{cmd:report}, {cmd:flags}, {cmd:skips}}leave one row for each interview; {cmd:flags} can
also leave one row for each interviewer{p_end}
{synopt:{cmd:timing}}one row for each interview, question, interviewer, assignment or
language{p_end}
{synopt:{cmd:check}, {cmd:qx}}leave one row for each question{p_end}
{synoptline}

{marker paradata_get}{...}
{p 4 8 2}{cmd:suso paradata get} [{cmd:,} {opt sav:ing(file.zip)} {opt dir(folder)}
{opt guid(id)} {opt qver(#)} {opt istatus(status)} {opt from(date)} {opt to(date)}
{opt reduced} {opt unzipw(password)} {opt pwd(password)}
{opt polls:ecs(#)} {opt jobt:imeout(#)} {opt replace} {opt verbose}]{p_end}

{pmore}
Exports the paradata of a questionnaire, downloads and unpacks the file, and loads the
events. The ZIP file stays on your disk; load it again at any time with
{cmd:paradata load}. Other names: {cmd:fetch}, {cmd:download}.{p_end}

{phang2}{opt saving(file.zip)} names the ZIP file. Left out, it is
{cmd:suso_paradata_} with the date and time, in the current folder.{p_end}
{phang2}{opt dir(folder)} is the folder to unpack into; left out, a folder with the name
of the ZIP file.{p_end}
{phang2}{opt istatus(status)}, {opt from(date)} and {opt to(date)} choose interviews as in
{help suso##export:Exports}; default {cmd:istatus(All)}.{p_end}
{phang2}{opt reduced} asks for the short form of the export. It is smaller but leaves out
events that some checks use. Prefer the full form.{p_end}
{phang2}{opt unzipw(password)} is the password of an encrypted export; {opt pwd(password)}
is another name for it. Left out, the password from {cmd:suso config, exportpw()} is
used.{p_end}
{phang2}{opt pollsecs(#)} and {opt jobtimeout(#)} are as for
{help suso##export_get:export get}; default {cmd:pollsecs(10)} and
default {cmd:jobtimeout(3600)}.{p_end}

{pmore}
Stored results: those of {help suso##paradata_load:paradata load}, {cmd:r(status)}
({cmd:Completed}, or {cmd:NoFile} when there is nothing to load), {cmd:r(jobid)},
{cmd:r(prepare_seconds)} and the
{help suso##export_files:results of the download}.{p_end}

{p 12 12 2}{cmd:suso paradata get, saving("C:/survey/paradata.zip") replace}{p_end}

{marker paradata_load}{...}
{p 4 8 2}{cmd:suso paradata load} [{cmd:,} {opt file(file)} {opt dir(folder)}
{opt unzipw(password)} {opt pwd(password)}]{p_end}

{pmore}
Loads paradata from your disk. No server is needed. Give {opt file(file)},
{opt dir(folder)} or both. Other names: {cmd:import}, {cmd:read}.{p_end}

{phang2}{opt file(file)} is the ZIP file of a paradata export, or the file
{cmd:paradata.tab} ({cmd:.tab}, {cmd:.tsv} or {cmd:.txt}).{p_end}
{phang2}{opt dir(folder)} alone is a folder that holds {cmd:paradata.tab}, or one single
{cmd:.tab} file. Together with a ZIP file it is the folder to unpack into.{p_end}
{phang2}{opt unzipw(password)} or {opt pwd(password)} is the password of an encrypted ZIP
file.{p_end}

{pmore}
Keep {cmd:export__readme.txt} and {cmd:export__info.json} beside the file: they tell suso
whether the export is reduced and which server made it. A line on the screen warns you
about a reduced export, times without fractions of a second (servers before 23.09), event
numbers with gaps, and layouts of old servers, because these limit what can be
checked.{p_end}

{pmore}
The columns of the file stay as they are, and columns that begin with {cmd:para_} are
added: {cmd:para_ev} (event), {cmd:para_tsu} and {cmd:para_tsl} (time in UTC and on the
tablet), {cmd:para_var}, {cmd:para_roster} and {cmd:para_val} (question, roster row and
answer), {cmd:para_gps_source} and {cmd:para_gps_mode} (how the position was taken, and
whether it was real or mocked; empty before 26.09), and {cmd:para_failed_conditions}
(which validation conditions failed; 0 is the first one in Designer).{p_end}

{pmore}
Events that are twice in the data are refused by later commands with return code 459. If
you appended the same export twice, run{p_end}

{p 12 12 2}{cmd:duplicates drop interview__id para_ord para_ev para_tsu, force}{p_end}

{pmore}
Events that an older suso saved can be used, and appended to new ones, as long as the column
{cmd:parameters} is still there. suso then reads the answers again and prints a note; save the
events to keep the result.{p_end}

{pmore}
Stored results: {cmd:r(nevents)}, {cmd:r(nints)} (interviews), {cmd:r(tabfile)},
{cmd:r(reduced)} (1, 0, or missing when unknown), {cmd:r(hqversion)} (version of the
server), {cmd:r(whole_seconds)} (1 when no time has a fraction),
{cmd:r(n_order_broken)} (interviews whose event numbers do not run 1, 2, 3 and so on), and
after a ZIP file {cmd:r(unzipdir)}, {cmd:r(unzipped)}, {cmd:r(manifest)},
{cmd:r(unzip_bytes)} and {cmd:r(unzip_backup)}.{p_end}

{p 12 12 2}{cmd:suso paradata load, file("C:/survey/paradata.zip")}{p_end}

{marker report}{...}
{title:Behaviour report}

{p 4 8 2}{cmd:suso paradata report} [{cmd:,} {opt sav:ing(file.html)} {opt replace}
{opt tit:le(text)} {opt qx(file.html)} {opt data(main.dta)}
{opt startvar(name)} {opt endvar(name)} {opt gpsvar(name)}
{opt pausem:ins(#)} {opt minint:erviews(#)} {opt back:check(file)} {opt top(#)}
{opt ran:dom(#)} {opt seed(#)}
{opt filters(varlist)} {opt vars(patterns)} {opt gapm:ins(#)} {opt fast:secs(#)}
{opt allr:oles} {opt casc:ade(#)} {opt win:dow(#)} {opt lite:cap(#)}
{opt miss:codes(numlist)} {opt hqurl(url)} {opt skiphtml(file.html)}
{opt skiptop(#)}]{p_end}

{pmore}
Writes a web page with the interviews to review, the interviewers, the questions and the
answers that were removed. It opens in a browser without internet. Run it with the
events in memory. Afterwards the data in memory have one row for each interview; save the
events first if you need them again. Other names: {cmd:html}, {cmd:dashboard},
{cmd:qc}.{p_end}

{phang2}{opt saving(file.html)} names the page; the default is
{cmd:saving(suso_paradata_qc.html)}. {opt title(text)} is its title.{p_end}
{phang2}{opt backcheck(file)} also writes a list of interviews to check again by phone or
visit. {opt top(#)} is the percentage of interviews with the strongest signals on that list;
here the default is {cmd:top(10)}. {opt random(#)} and {opt seed(#)} choose further interviews
at random. See {help suso##backcheck:Back-checks}.{p_end}
{phang2}{opt skiphtml(file.html)} also writes the page of
{help suso##skips:removed answers} on its own, and {opt skiptop(#)} is the number of rows
in the lists on the screen; the default is {cmd:skiptop(15)}.{p_end}
{phang2}The other options are explained below, under
{help suso##options:Paradata options}. {opt qx(file.html)} is the most useful one: without
it there are no question texts, no reading speed and no question order.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata report, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/behaviour.html") replace}{p_end}

{pmore}
Stored results: {cmd:r(report)} the page, {cmd:r(nints)} interviews, {cmd:r(nstarted)}
interviews with fieldwork, {cmd:r(ncascades)} compact removals, {cmd:r(nread)},
{cmd:r(nbackwards)}, {cmd:r(ngpstravel)} and {cmd:r(ngpsnear)} interviews with the signals
reading speed, worked backwards, impossible travel and repeated location,
{cmd:r(npeer)} interviews faster than colleagues and {cmd:r(npeerassessed)} interviews where this
could be judged, {cmd:r(ngpscaptures)} positions, of which {cmd:r(ngpsmock)} mock,
{cmd:r(ngpsnetwork)} from the network and {cmd:r(ngpsrecorded)} with a recorded source (the first
two are missing when the file does not record it), {cmd:r(gpsvar)} the question used for the
location, {cmd:r(pausemins)} your limit for pauses (empty when not given),
{cmd:r(whole_seconds)} and {cmd:r(n_order_broken)} as in {cmd:paradata load},
{cmd:r(hqurl)} the address used for links, and {cmd:r(derive_passes)} (for testing). With
{opt backcheck(file)} also the {help suso##backcheck:results of the list}.{p_end}

{dlgtab:Read the page}

{pstd}
Start with {bf:What needs attention} and open a row to see the evidence. The signals are speed
(S), fast streaks (B), short interviews (T), night work (N), answer churn (C), unusual duration
(Z), faster than colleagues (P), answers in two interviews in the same minute (O), reading
speed (R), questions out of order, worked backwards, GPS, and pauses or clock times that do
not fit. {help suso##evidence:Where the cut-offs come from} explains the limits. The page
sorts interviews into three groups:{p_end}

{synoptset 14 tabbed}{...}
{synopt:{bf:Investigate}}a pause during the interview (see {cmd:pausemins()} for another rule); an
end before the start, or a recorded start or end that was changed by 60 seconds or more; a
rejected interview that came back with nothing changed; or signals from three or more areas. The
areas are pace, duration, night work, churn, overlap, order and location{p_end}
{synopt:{bf:Verify}}signals from two areas, or two signals of pace or of duration; answers in two
interviews in the same minute, for 3 minutes or more; a quick correction after a rejection;
removed answers that are still open; or a status that differs from the data{p_end}
{synopt:{bf:Watch}}one signal; questions out of order; a repeated or mock position; a pause as long
as {cmd:pausemins()}; first work spread over several days; or answers changed after
completion{p_end}

{pstd}
The list opens with the most recent interviews; click the heading of the date to turn it
around. Interviews without a date stay last. You can search by interview ID, key, name,
status or assignment number; {cmd:assignment:12} finds assignment 12 only. The limits in the
panel can be changed: the page then updates its list, but the data in Stata stay the same. The
interviewer and question tables sort by a click on a heading, and buttons save the tables as
CSV files. Open validation errors are named by question and by the number of the condition in
Designer. In a very large survey the chart of the work over time counts blocks of seven
days.{p_end}

{pstd}
The {bf:event history} shows one interview event by event. Choose your own
{cmd:paradata.tab} there; the browser reads it on your computer and sends it nowhere. The
events themselves are not in the page, so a colleague needs the file too. Open an interview by
its ID or key. Times are those of the tablet; a time marked with {bf:*} had no usable time zone
and uses the one of the events around it. The page prints without its controls. Links to
Headquarters work when you are signed in there.{p_end}

{dlgtab:Compare the interviewers}

{pstd}
The table {bf:Enumerators} has one row for each interviewer. Beside the share of flagged
interviews stands its {bf:95% range}, which is wide when there are few interviews. The table is
sorted by the lower end of the range, so that one flagged interview out of one does not stand
above twelve out of forty. Interviewers with fewer interviews than {cmd:mininterviews()} come last
and have no rank. {bf:Order by} and {bf:Rank from (interviews)} above the table change
this.{p_end}

{pstd}
{bf:Higher than expected} means that more interviews were flagged than chance explains, compared
with all other interviewers together. suso uses a one-sided Fisher exact test and allows for the
number of interviewers (Benjamini-Hochberg, 5%). Now and then chance alone marks somebody, and a
difficult area can be a good reason. Look at the interviews before you talk to the
person.{p_end}

{pstd}
The {bf:workload} columns are information and change no priority. {bf:Largest day} is the highest
number of interviews completed in one day. It is marked as many when it is at least the usual
number (median) plus three times the usual spread and more than on 95% of the working days; this
needs 10 working days. {bf:Inside another} counts interviews that were answered completely while
another interview of the same person was in progress. {bf:Quick start} counts interviews that
began within 2 minutes of the last answer of the one before. Two firms in one building can give
the same picture. Interviews in a browser, with fewer than 20 answers, or with a wrong clock are
left out.{p_end}

{pstd}
With one interviewer chosen, the median active time at the top of the page still covers whole
interviews, with the work of colleagues in them. The table shows the time of the person
alone.{p_end}

{pstd}
{bf:Approvals by supervisors} counts approvals of interviews that no supervisor had opened before
(for a second approval: since the first). Work in Headquarters is not in the paradata, so a
supervisor who reads interviews there appears here too. An opening without an end counts 15 minutes
at most; the share and the median need 20 approvals.{p_end}

{dlgtab:Faster than colleagues}

{pstd}
{bf:Faster than colleagues (P)} compares the time of an interview with the usual time of the
{it:other} interviewers for the same questions. Less than 35% of it gives the signal. A question
counts when at least 2 others gave 10 or more timed answers to it, and an interview needs 10 such
questions; otherwise the page says "not assessed". So at least three interviewers are
needed.{p_end}

{dlgtab:Questions out of order and worked backwards}

{pstd}
With {opt qx()}, {bf:Question-order deviations} finds questions that were first answered after
a question further down in the questionnaire. Later corrections, preloaded answers and work
after the interview left the tablet do not count, and each question counts once, also in
rosters. Skips and jumps can be right: this is a {bf:Watch} note.{p_end}

{pstd}
{bf:Worked backwards} means that the interview was filled in in three or more parts, and each part
starts earlier in the questionnaire than the one before. Parts of fewer than 3 first answers are
ignored. The interviewer may simply have returned to skipped questions.{p_end}

{dlgtab:Reading speed}

{pstd}
{bf:Reading speed (R)} needs {opt qx()}. A question is assessed when it is read aloud and has 8
or more words, without its number and without words in capital letters (instructions). The
shortest time is its words divided by 3.5 words per second. An answer counts as unread when it
was given in less than that time {it:and} faster than 95% of the other interviewers on the same
question (at least 20 answers are needed). The signal is given to an interviewer with at least
10 assessed answers, of which 25% or more are unread. Texts in scripts without blanks between
words, such as Chinese, Japanese, Thai, Lao, Khmer, Myanmar and Tibetan, are not
assessed.{p_end}

{dlgtab:GPS}

{pstd}
{bf:Impossible travel} compares two positions that one interviewer took one after the other in
different interviews: at least 1 km apart after both accuracies are taken off, and more than 100
km/h. {bf:Repeated location} (a {bf:Watch} note) finds another interview within 20 m that was
taken 12 hours or more apart. It uses the question named in {opt gpsvar(name)}, or the only GPS
question outside rosters. Positions with an accuracy worse than 50 m are shown for
information. The page holds distances, times and speeds, never coordinates; where a location
answer was changed it says "(location, not shown)".{p_end}

{pstd}
{bf:Mock position} (a {bf:Watch} note): the tablet said that a program, not its own receiver, gave
the position. An external GPS receiver is reported in the same way, so ask first which device was
used. Positions from the mobile network are shown for information. Servers before 26.09 do not
record the source; the page then says "not recorded".{p_end}

{dlgtab:Start and end times, pauses, corrections}

{pstd}
{bf:Pauses.} Every pause that the tablet recorded during fieldwork puts the interview under
{bf:Investigate}. A tablet that goes to sleep records a pause too, so you may want to count long
ones only: {cmd:pausemins(30)} makes pauses of 30 minutes or more a {bf:Watch} note and shows
shorter ones for information. The rule stands above the list; change it on the page under
{bf:Advanced thresholds}, {bf:Pause: Watch from min}. A pause directly before the completion does
not count. Nor does a pause that the software added later, because the interview was closed
without one; the page shows how long that interruption really was.{p_end}

{pstd}
{bf:Start and end.} Name the questions that record the start and the end of the interview with
{opt startvar(name)} and {opt endvar(name)}, always both. Without them suso looks for clear
candidates in the questionnaire; if it finds none, these checks are left out.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata report, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:startvar(start_time) endvar(end_time) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/behaviour.html") replace}{p_end}

{pstd}
The page then shows an end before the start, and recorded times that were changed by 60 seconds
or more, whatever {cmd:pausemins()} says. An interview that was completed and opened again on
the same tablet, before it was sent, still counts as first work; the page notes how many answers
changed after that.{p_end}

{dlgtab:The table in memory}

{pstd}
The table has the columns of {help suso##timing:paradata timing} and
{help suso##flags:paradata flags}, and for the additional signals {cmd:flag_read},
{cmd:read_assessed} and {cmd:read_unread}; {cmd:flag_backwards}, {cmd:back_parts} and
{cmd:back_jumps}; {cmd:flag_gps_travel}, {cmd:note_gps_near}, {cmd:gps_near} and
{cmd:gps_near_unknown} (nearby positions where one time is unknown); {cmd:order_violations};
{cmd:timing_pauses} and {cmd:timing_pauses_added} (recorded pauses, and those that the software
added); {cmd:verr_detail} (open validation errors); and the status of the interview in
{cmd:ws}.{p_end}

{marker suite}{...}
{title:Combined QC suite}

{p 4 8 2}{cmd:suso paradata suite} [{cmd:if} {it:condition}] [{cmd:,}
{opt sav:ing(file.html)} {opt replace} {opt tit:le(text)} {opt qx(file.html)}
{opt data(main.dta)} {opt st:atus(status)} {opt filters(varlist)}
{opt miss:codes(numlist)} {opt startvar(name)} {opt endvar(name)} {opt gpsvar(name)}
{opt pausem:ins(#)} {opt minint:erviews(#)} {opt back:check(file)} {opt ran:dom(#)}
{opt seed(#)} {opt vars(patterns)} {opt gapm:ins(#)} {opt fast:secs(#)} {opt allr:oles}
{opt casc:ade(#)} {opt win:dow(#)} {opt lite:cap(#)} {opt top(#)}
{opt hqurl(url)}]{p_end}

{pmore}
Writes one file with up to three tabs: {bf:Review workspace} (the behaviour report),
{bf:Removal review} (the answers that were removed) and {bf:Data QC} (the final data against
the skip logic). Run it with the events in memory; they are still there afterwards. Other
names: {cmd:all}, {cmd:combined}, {cmd:onepage}.{p_end}

{phang2}{opt saving(file.html)} names the file; the default is
{cmd:saving(suso_qc_suite.html)}. {opt title(text)} is its title.{p_end}
{phang2}The Data QC tab needs {opt qx(file.html)} and {opt data(main.dta)}. The condition
after {cmd:if} and {opt status(status)} choose records for that tab only, as in
{help suso##check:paradata check}. They, {opt filters(varlist)} and
{opt misscodes(numlist)} need {opt data(main.dta)}.{p_end}
{phang2}{opt backcheck(file)} also writes a list of interviews to check again; see
{help suso##backcheck:Back-checks}. Here {opt top(#)} is the number of rows in the lists on the
screen, so write the size of the list inside: {cmd:backcheck("list.xlsx", top(20))}.{p_end}
{phang2}The other options are explained under
{help suso##options:Paradata options}.{p_end}

{pmore}
Stored results: {cmd:r(suite)} the file, and as for the report {cmd:r(nstarted)},
{cmd:r(ncascades)}, {cmd:r(npeer)}, {cmd:r(npeerassessed)}, {cmd:r(ngpscaptures)},
{cmd:r(ngpsmock)}, {cmd:r(ngpsnetwork)}, {cmd:r(ngpsrecorded)}, {cmd:r(pausemins)},
{cmd:r(hqurl)} and {cmd:r(derive_passes)}. With {cmd:backcheck()} also the
{help suso##backcheck:results of the list}, and with {cmd:data()} {cmd:r(nhard)},
{cmd:r(nviol)}, {cmd:r(nvund)}, {cmd:r(nbadval)}, {cmd:r(nimiss)} and {cmd:r(nnoteval)}, as for
{help suso##check:paradata check}.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata suite, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:data("C:/survey/main.dta") pausemins(30) mininterviews(5) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/qc_suite.html") replace}{p_end}

{marker backcheck}{...}
{title:Back-checks}

{pstd}
A back-check is a second look at an interview: somebody else calls or visits the respondent and
compares the answers. suso chooses the interviews, and afterwards counts what the checks
found.{p_end}

{dlgtab:1. Write the list}

{pstd}
Add {cmd:backcheck("list.xlsx")} to {cmd:paradata report} or {cmd:paradata suite}. An interview can
be chosen when it was completed at least once and not answered in a browser. The column
{cmd:sample} says why it is on the list:{p_end}

{synoptset 22 tabbed}{...}
{synopt:{cmd:top}}the strongest signals: {bf:Investigate} first, then {bf:Verify} and
{bf:Watch}. This is 10% of the interviews, or fewer when fewer have a signal{p_end}
{synopt:{cmd:random}}5% of all others, chosen at random{p_end}
{synopt:{cmd:one per interviewer}}one more for each interviewer who has none on the list
yet{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata report, saving("C:/survey/behaviour.html") ///}{p_end}
{p 16 16 2}{cmd:backcheck("C:/survey/backcheck.xlsx") ///}{p_end}
{p 16 16 2}{cmd:top(20) random(10) seed(20261224) replace}{p_end}

{pstd}
The numbers may also stand inside: {cmd:backcheck("list.xlsx", top(20) random(10))}. Numbers inside
win over those outside. The same data and the same {cmd:seed()} give the same list. Without
{cmd:seed()} suso takes one, prints it and returns it.{p_end}

{dlgtab:2. Make the checks}

{pstd}
Write {cmd:problem}, {cmd:ok} or {cmd:not reached} into the column {cmd:result}, and leave it empty
until the check is done. Hide the columns {cmd:sample} and {cmd:reasons} from the person who calls,
so that nobody expects a certain result. Do not change the first five columns; {cmd:notes} is free. A
second sheet of the Excel file repeats these rules.{p_end}

{pstd}
{cmd:replace} never replaces a list that already holds results: the command stops with return code
602. Choose another file name, or write {cmd:backcheck("list.xlsx", overwrite)} if you really want
to lose them.{p_end}

{dlgtab:3. Read the results}

{p 4 8 2}{cmd:suso paradata backcheck,} {opt file(file)} [{opt prob:lem(words)}
{opt ok(words)} {opt unr:eached(words)}]{p_end}

{pmore}
Shows for each group how many interviews were checked, how many had a problem, and the share with
its 95% range. The data in memory stay.{p_end}

{phang2}{opt file(file)} is the list, saved as {cmd:.xlsx} or {cmd:.csv}.{p_end}
{phang2}{opt problem(words)}, {opt ok(words)} and {opt unreached(words)} name your own words for the
results, with quotes around a word that has blanks. Left out, the words are {cmd:problem}, {cmd:ok},
and {cmd:not reached} or {cmd:no contact}; capital and small letters are the same. Any other word
stops the command with return code 459.{p_end}

{pmore}
The random group tells you how common problems are where the signals are weak. The groups were
chosen in different ways: compare them, but do not add them up to one share for the whole
survey.{p_end}

{p 12 12 2}{cmd:suso paradata backcheck, file("C:/survey/backcheck.xlsx")}{p_end}
{p 12 12 2}{cmd:suso paradata backcheck, file("C:/survey/backcheck.xlsx") ///}{p_end}
{p 16 16 2}{cmd:problem("no interview" wrong) ok(confirmed) unreached(closed)}{p_end}

{pmore}
Stored results: {cmd:r(n)} interviews on the list and {cmd:r(n_checked)} interviews checked. For the
group {cmd:top}: {cmd:r(top_n)}, {cmd:r(top_checked)}, {cmd:r(top_problems)}, {cmd:r(top_share)},
and its range {cmd:r(top_low)} to {cmd:r(top_high)}. For the group {cmd:random}: {cmd:r(random_n)},
{cmd:r(random_checked)}, {cmd:r(random_problems)}, {cmd:r(random_share)},
{cmd:r(random_low)} and {cmd:r(random_high)}. For {cmd:one per interviewer}: {cmd:r(each_n)},
{cmd:r(each_checked)}, {cmd:r(each_problems)}, {cmd:r(each_share)}, {cmd:r(each_low)} and
{cmd:r(each_high)}. The matrix {cmd:r(results)} holds the whole table.{p_end}

{pmore}
Stored results of {cmd:report} and {cmd:suite} when they write a list: {cmd:r(backcheck_file)},
{cmd:r(backcheck_n)} interviews on the list, {cmd:r(backcheck_top)}, {cmd:r(backcheck_random)} and
{cmd:r(backcheck_each)} in the three groups, {cmd:r(backcheck_eligible)} interviews to choose from,
and {cmd:r(backcheck_seed)}. When no interview can be chosen there is no list, and the counts are
0.{p_end}

{marker options}{...}
{title:Paradata options}

{pstd}
These options mean the same in every paradata command that has them.{p_end}

{phang}{opt qx(file.html)} is the preview of the questionnaire, saved from Designer as an HTML
file. It gives the texts, the order and the conditions of the questions. Use the same version as
the interviews.{p_end}

{phang}{opt data(main.dta)} is the main file of a Stata export, with {cmd:interview__id} and one
row for each interview. It gives the final answers, the status and the assignment. Several
different rows for one interview stop the command with return code 459.{p_end}

{phang}{opt filters(varlist)} makes filter buttons on the page from numeric variables of
{cmd:data()}, with at most 20 values for one variable and 40 in total.{p_end}

{phang}{opt vars(patterns)} looks at some questions only, for example
{cmd:vars(employment* sales*)}. The length of the interview and its signals still use all
events.{p_end}

{phang}{opt gapmins(#)} is the longest gap between two events, in minutes, that counts as work;
the default is {cmd:gapmins(30)}. A longer gap counts as a break, with no time at all.{p_end}

{phang}{opt fastsecs(#)} is the time in seconds below which an answer is called fast; the default
is {cmd:fastsecs(2)}. It can be 0.5 to 10, in steps of 0.5.{p_end}

{phang}{opt allroles} also counts events of supervisors, headquarters and the API. Normally only
the interviewers are looked at.{p_end}

{phang}{opt pausemins(#)} is the length of a pause, in minutes, from which it is a {bf:Watch} note;
shorter pauses are then shown for information. Left out, every recorded pause puts the interview
under {bf:Investigate}. {cmd:pausemins(0)} makes every pause a {bf:Watch} note. It can be 0 to 10080
(one week).{p_end}

{phang}{opt mininterviews(#)} is the smallest number of interviews with which an interviewer gets a
rank and is compared with the others; the default is {cmd:mininterviews(10)}. With few interviews
one flag more or less changes everything.{p_end}

{phang}{opt backcheck(file)} writes a list for {help suso##backcheck:back-checks}, with a name that
ends in {cmd:.xlsx} or {cmd:.csv}. {opt random(#)} is the percentage of the interviews outside the
top group that are added at random; the default is {cmd:random(5)}. {opt seed(#)}, a whole number,
repeats the same random choice. {opt random(#)} and {opt seed(#)} need
{opt backcheck(file)}.{p_end}

{phang}{opt cascade(#)} and {opt window(#)} define a {it:compact} removal: at least # answers
removed within # seconds of an answer. The default is {cmd:cascade(3)} and the default is
{cmd:window(60)}.{p_end}

{phang}{opt top(#)} is the number of rows in the lists on the screen; the default is
{cmd:top(15)}. Files and pages always hold everything. In {cmd:paradata report} it means something
else: the size of the list for {help suso##backcheck:back-checks}.{p_end}

{phang}{opt litecap(#)} keeps large pages fast. With more interviews than this, some details are
left out and the limits for speed and night work cannot be changed in the browser. The default is
{cmd:litecap(15000)}; {cmd:litecap(0)} always writes the small page.{p_end}

{phang}{opt misscodes(numlist)} are the numbers that stand for "no answer" in {cmd:data()}; the
default is {cmd:misscodes(-999999999)}. Your list replaces this default, so repeat it when you
need it. Stata's missing values and the text {cmd:##N/A##} are always understood.{p_end}

{phang}{opt gpsvar(name)} is the GPS question that records where the interview took place. You
need it only when the questionnaire asks for more than one position outside rosters.{p_end}

{phang}{opt startvar(name)} and {opt endvar(name)} are the questions that record the start and
the end of the interview, spelled exactly as in the questionnaire.{p_end}

{phang}{opt hqurl(url)} is the address of the workspace for links on the page, for example
{cmd:https://survey.example.invalid/primary}. Left out, the server and workspace of
{cmd:suso config} are used. No password is written into the page.{p_end}

{phang}{opt saving(file)}, {opt html(file)}, {opt messages(file)} and {opt detail(file)} name
files to write. The folder must exist. A web page needs a name that ends in {cmd:.html}: names such as
{cmd:results.xlsx} or {cmd:main.dta} are refused. No result may have the name of the file in {opt data()} or
{opt qx()}, also not with {opt replace}. With {opt replace} suso tests first whether the old file can
be replaced, and stops with return code 603 if not. An old page stays until the new one is complete;
if only the last step fails, the finished page is kept beside it as
{it:name}{cmd:.new.html}.{p_end}

{pstd}
Pages and tables hold details of single interviews. Share them as you would share the survey
data.{p_end}

{dlgtab:Limits and their defaults}

{pstd}
Every limit of the paradata commands, with the value that is used when you leave it out:{p_end}

{synoptset 22 tabbed}{...}
{synopt:{cmd:gapmins(30)}}report, suite, timing, flags: longest gap that counts as work, in
minutes{p_end}
{synopt:{cmd:fastsecs(2)}}report, suite, timing, flags: a faster answer is a fast one, in
seconds{p_end}
{synopt:{cmd:cascade(3)}}report, suite, skips: answers removed together{p_end}
{synopt:{cmd:window(60)}}report, suite, skips: within so many seconds{p_end}
{synopt:{cmd:mininterviews(10)}}report, suite, flags: interviews needed for a rank{p_end}
{synopt:{cmd:minactive(5)}}flags: shorter is a short interview, in minutes{p_end}
{synopt:{cmd:burstrun(8)}}flags: fast answers in a row{p_end}
{synopt:{cmd:nightshare(0.25)}}flags: share of answers at night{p_end}
{synopt:{cmd:churn(0.20)}}flags: removed answers for each answer given{p_end}
{synopt:{cmd:zcut(3.5)}}flags: unusual duration, as a robust z-score{p_end}
{synopt:{cmd:top(10)}}report: strongest signals on the back-check list, in percent{p_end}
{synopt:{cmd:random(5)}}report, suite: others on the back-check list, in percent{p_end}
{synopt:{cmd:top(15)}}suite, flags, skips: rows in the lists on the screen{p_end}
{synopt:{cmd:top(10)}}check: rows in the lists on the screen{p_end}
{synopt:{cmd:skiptop(15)}}report: rows in the list of removed answers on the screen{p_end}
{synopt:{cmd:litecap(15000)}}report, suite: interviews on a page with all details{p_end}
{synopt:{cmd:misscodes(-999999999)}}report, suite, skips, check: the number for "no answer"{p_end}
{synopt:{cmd:pausemins()}}report, suite: no default; every recorded pause counts{p_end}

{pstd}
The page starts with the same values for {cmd:minactive()}, {cmd:burstrun()}, {cmd:nightshare()},
{cmd:churn()} and {cmd:zcut()}; change them there. Which of these limits rest on research, and which
are conventions, is said under {help suso##evidence:Where the cut-offs come from}.{p_end}

{marker timing}{...}
{title:Timing}

{p 4 8 2}{cmd:suso paradata timing} [{cmd:,} {opt by(level)} {opt gapm:ins(#)}
{opt fast:secs(#)} {opt allr:oles} {opt vars(patterns)}]{p_end}

{pmore}
Replaces the events by a table of durations and answer times. Other names: {cmd:time},
{cmd:timings}, {cmd:durations}.{p_end}

{phang2}{opt by(level)} is one row for each {cmd:interview}, {cmd:question},
{cmd:interviewer}, {cmd:assignment} or {cmd:language}; the default is
{cmd:by(interview)}. Questions are sorted with the slowest first, interviewers with the fastest
first. {cmd:by(assignment)} needs exports from a server of version 26.07 or later;
otherwise the command stops with return code 2000. {cmd:by(language)} calls work before the
first change of language {cmd:(not switched)}.{p_end}
{phang2}{opt gapmins(#)}, {opt fastsecs(#)} and {opt allroles}: see
{help suso##options:Paradata options}. {opt vars(patterns)} works with
{cmd:by(question)} only.{p_end}

{pmore}
{bf:Active time} is the time between events of one interviewer in one session. Pauses, gaps longer
than {cmd:gapmins()} and time between two interviewers do not count. The {bf:first pass} ends when
the interviewer completes the interview and it leaves the tablet; later corrections are kept
apart. When the clock of the tablet was set back, only the gaps beside that step are left out. A
clock that was set {it:forward} cannot be seen in paradata.{p_end}

{pmore}
Main columns by interview: {cmd:responsible}, {cmd:active_min} and {cmd:active_first_min}
(minutes, in total and in the first pass), {cmd:ans_med_s} and {cmd:ans_p90_s} (median and 90th
percentile of seconds for an answer), {cmd:fast_share}, {cmd:fast_run} (longest run of fast
answers), {cmd:night_share} (22:00 to 05:59), {cmd:churn}, {cmd:sessions}, {cmd:n_answers},
{cmd:n_removed}, {cmd:n_removed_auto} (removed by the software because another answer switched the
question off), {cmd:pause_added_min} (idle time that the software marked later),
{cmd:n_web_answers}, {cmd:assignment_id}, {cmd:language_last} and {cmd:timing_ok} (1 when times can
be used). {cmd:describe} shows them all.{p_end}

{pmore}
{cmd:n_invalid} counts validation errors that reached the server. Unless partial synchronization
is on, tablets send only those from the last completion on, so do not compare interviewers with
it. It is missing for reduced exports.{p_end}

{pmore}
Stored results: {cmd:r(nints)}, {cmd:r(medactive)} (median active minutes) and {cmd:r(medans)}
(median seconds for an answer) by interview; {cmd:r(nvars)} by question; {cmd:r(nivw)} by
interviewer; {cmd:r(ngroups)} by assignment or language.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata timing, by(question)}{p_end}

{marker flags}{...}
{title:Flags}

{p 4 8 2}{cmd:suso paradata flags} [{cmd:,} {opt by(interview|interviewer)}
{opt gapm:ins(#)} {opt fast:secs(#)}
{opt allr:oles} {opt min:active(#)} {opt burstrun(#)} {opt night:share(#)}
{opt churn(#)} {opt z:cut(#)} {opt minint:erviews(#)} {opt rank(fair|share)}
{opt burstshare(#)} {opt top(#)} {opt sav:ing(file.dta)} {opt replace}]{p_end}

{pmore}
Adds six yes/no signals to the table of interviews, prints the interviews with most signals, and
compares the interviewers. It starts from the events, or from a table of
{cmd:paradata timing, by(interview)}. Other names: {cmd:flag}, {cmd:quality},
{cmd:anomalies}.{p_end}

{synoptset 14 tabbed}{...}
{synopt:{cmd:f_speed}}the median time for an answer is below {cmd:fastsecs()}{p_end}
{synopt:{cmd:f_burst}}a run of {cmd:burstrun()} or more fast answers{p_end}
{synopt:{cmd:f_short}}completed with fewer active minutes than {cmd:minactive()}{p_end}
{synopt:{cmd:f_night}}more than {cmd:nightshare()} of the answers between 22:00 and 05:59{p_end}
{synopt:{cmd:f_churn}}more than {cmd:churn()} answers removed for each answer given{p_end}
{synopt:{cmd:f_outlier}}active time far from the other completed interviews{p_end}
{synopt:{cmd:n_flags}}number of signals{p_end}

{phang2}{opt by(interview|interviewer)} is what remains in memory: one row for each interview, or
one for each interviewer; the default is {cmd:by(interview)}.{p_end}
{phang2}{opt mininterviews(#)}: interviewers with fewer interviews come last and get no rank; the
default is {cmd:mininterviews(10)}.{p_end}
{phang2}{opt rank(fair|share)} is the order of the interviewers. {cmd:fair} uses the lower end of the
95% range of the flagged share, {cmd:share} the flagged share itself; the default is
{cmd:rank(fair)}.{p_end}
{phang2}{opt minactive(#)} is in minutes; the default is {cmd:minactive(5)}.{p_end}
{phang2}{opt burstrun(#)} is a number of answers; the default is {cmd:burstrun(8)}.{p_end}
{phang2}{opt nightshare(#)} is a share from 0 to 1; the default is
{cmd:nightshare(0.25)}.{p_end}
{phang2}{opt churn(#)} is removed answers for each answer given; the default is
{cmd:churn(0.20)}. Answers that the software removed do not count.{p_end}
{phang2}{opt zcut(#)} is the distance at which a duration is unusual, as a robust z-score of the
logarithm of the active time; the default is {cmd:zcut(3.5)}.{p_end}
{phang2}{opt saving(file.dta)} saves the table that remains in memory.{p_end}
{phang2}{opt gapmins(#)}, {opt fastsecs(#)}, {opt allroles} and {opt top(#)}: see
{help suso##options:Paradata options}. To change the first three, start from the events
again.{p_end}
{phang2}{opt burstshare(#)} is accepted for older do-files and has no effect.{p_end}

{pmore}
Speed, bursts, night work and churn need at least 10 answers. Durations are compared among completed
interviews only, when there are at least 10. Web interviews get no signals of speed, night work or
churn. Interviews with unusable times get no signals of time: a missing signal is not a clean
result.{p_end}

{pmore}
When you start from the events there are more columns, which do {it:not} count in
{cmd:n_flags}: {cmd:peer_ratio}, {cmd:peer_questions} and {cmd:flag_peer} (faster than
colleagues); {cmd:gps_n}, {cmd:gps_mock}, {cmd:gps_network}, {cmd:gps_recorded} and
{cmd:gps_by_source} (positions and how they were taken); and {cmd:note_gps_mock}. The
{help suso##report:behaviour report} explains both.{p_end}

{pmore}
{bf:The table of interviewers} has {cmd:rank}, {cmd:note} ("higher than expected" or "too few to
rank"), {cmd:n_interviews}, {cmd:n_flagged}, {cmd:flag_share} with its 95% range from
{cmd:share_low} to {cmd:share_high}, and {cmd:rate_others}, the share of all other interviewers
together. {cmd:higher} is 1 when a one-sided Fisher exact test finds more flagged interviews than
chance explains ({cmd:p_higher} is its p-value), with the Benjamini-Hochberg correction at 5% for the
number of interviewers. {bf:This is a reason to look at the interviews, not a finding about the}
{bf:person.} When you start from the events, columns that begin with {cmd:w_} describe the
workload; {cmd:describe} explains them. Without names of interviewers {cmd:by(interviewer)} stops
with return code 2000. When only some interviews have no name, each of them has a row of its own that
begins with {cmd:(unattributed:}.{p_end}

{pmore}
Stored results: {cmd:r(nints)}, {cmd:r(nflagged)} (interviews with a signal), {cmd:r(n_speed)},
{cmd:r(n_burst)}, {cmd:r(n_short)}, {cmd:r(n_night)}, {cmd:r(n_churn)}, {cmd:r(n_outlier)};
{cmd:r(n_interviewers)}, {cmd:r(n_higher)} and {cmd:r(n_too_few)} interviewers, those higher than
expected, and those with too few interviews. When you start from the events,
also {cmd:r(n_peer)} and {cmd:r(n_peer_assessed)} interviews faster than colleagues, and those where
this could be judged; {cmd:r(n_gps)}, {cmd:r(n_gps_mock)}, {cmd:r(n_gps_network)} and
{cmd:r(n_gps_recorded)} positions: all, mock, from the network, and with a recorded source.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata flags, saving("C:/survey/flags.dta") replace}{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata flags, by(interviewer) mininterviews(5) ///}{p_end}
{p 16 16 2}{cmd:rank(share) saving("C:/survey/interviewers.dta") replace}{p_end}

{marker skips}{...}
{title:Removed answers}

{p 4 8 2}{cmd:suso paradata skips} [{cmd:,} {opt qx(file.html)} {opt data(main.dta)}
{opt html(file.html)} {opt mess:ages(file.txt)} {opt full} {opt det:ail(file.dta)}
{opt sav:ing(file.dta)} {opt replace} {opt casc:ade(#)} {opt win:dow(#)}
{opt vars(patterns)} {opt top(#)} {opt allr:oles} {opt miss:codes(numlist)}
{opt hqurl(url)}]{p_end}

{pmore}
Finds the places where answers were removed one after another, for example because an earlier
answer was changed and switched a section off. It says which answer probably caused it, whether the
questions were answered again, and, with {opt data(main.dta)}, whether the final data need a second
look. Run it with the events in memory; afterwards there is one row for each interview. Other names: {cmd:skip},
{cmd:skipcheck}, {cmd:gates}, {cmd:cascades}.{p_end}

{phang2}{opt html(file.html)} writes a web page for the supervisors, most urgent interviews
first.{p_end}
{phang2}{opt messages(file.txt)} writes the same as a text to send. {opt full} adds every single
case to it and has no other effect.{p_end}
{phang2}{opt detail(file.dta)} writes one row for each run of removed answers. An existing file is
replaced.{p_end}
{phang2}{opt saving(file.dta)} saves the table of interviews.{p_end}
{phang2}{opt cascade(#)} and {opt window(#)} mark {it:compact} removals; default
{cmd:cascade(3)} and default {cmd:window(60)}. All removals are listed, whatever these
numbers.{p_end}
{phang2}{opt qx(file.html)}, {opt data(main.dta)}, {opt vars(patterns)}, {opt top(#)},
{opt allroles}, {opt misscodes(numlist)} and {opt hqurl(url)}: see
{help suso##options:Paradata options}.{p_end}

{pmore}
{bf:How a blank in the final data is judged.} suso first works out the skip logic. When it can, a
blank is either expected (the question was switched off) or an open question. When it cannot, it
looks at the exported cell: a missing code means that the question was asked and not answered; an
empty cell means that it was not asked, if the same question has a missing code elsewhere in the
file. Anything else is reported as {bf:logic unknown}.{p_end}

{pmore}
Conditions with dates, with functions over rosters or sections, and conditions that the preview file
cuts short cannot be worked out. A removal is often a proper correction. Look first at the
unresolved cases in the final data.{p_end}

{pmore}
Stored results:{p_end}

{synoptset 34 tabbed}{...}
{synopt:{cmd:r(nints)}}interviews{p_end}
{synopt:{cmd:r(naffected)}}interviews with removed answers{p_end}
{synopt:{cmd:r(nhistories)}, {cmd:r(nremovalevents)}}runs of removals, and removed answers in
them{p_end}
{synopt:{cmd:r(ncascades)}, {cmd:r(nwiped)}, {cmd:r(ncompactevents)}}compact runs, and removed
answers in them{p_end}
{synopt:{cmd:r(noutsideevents)}}removed answers outside compact runs{p_end}
{synopt:{cmd:r(naffectedquestions)}}questions affected, counted in each run{p_end}
{synopt:{cmd:r(nreanswered)}, {cmd:r(nopen)}, {cmd:r(nunknown)}}answered again, still removed at the
end, not known{p_end}
{synopt:{cmd:r(nidentityunknown)}}removals without the name of the question{p_end}
{synopt:{cmd:r(ntimingunknownhistories)}, {cmd:r(ntimingunknownevents)}}runs and events without a
usable time{p_end}
{synopt:{cmd:r(hasfinaldata)}}1 with {cmd:data()}{p_end}
{synopt:{cmd:r(nfinalanswered)}}answered in the final data{p_end}
{synopt:{cmd:r(nanswereddisabled)}}answered although switched off{p_end}
{synopt:{cmd:r(nexpectedblank)}, {cmd:r(nblankenabled)}}blank as expected; blank although
asked{p_end}
{synopt:{cmd:r(nlogicunknown)}, {cmd:r(nnotindata)}}logic unknown; not in the file{p_end}
{synopt:{cmd:r(nsettledbycell)}}blanks judged from the exported cell{p_end}
{synopt:{cmd:r(nfinalcheck)}}questions that need a look at the final data{p_end}
{synopt:{cmd:r(triggers)}, {cmd:r(triggers_stats)}}answers that came before the removals most often,
and a matrix with their counts{p_end}
{synopt:{cmd:r(hqurl)}}address used for links{p_end}

{pmore}
Results that end in {cmd:_global} count the same without {cmd:vars()}: {cmd:r(nhistories_global)},
{cmd:r(ncascades_global)}, {cmd:r(nremovalevents_global)},
{cmd:r(ncompactevents_global)}, {cmd:r(noutsideevents_global)},
{cmd:r(ntimingunknownhistories_global)} and {cmd:r(ntimingunknownevents_global)}. {cmd:r(nremovalevents_allroles)}
counts the removals of all persons.{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata skips, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:data("C:/survey/main.dta") ///}{p_end}
{p 16 16 2}{cmd:html("C:/survey/removals.html") ///}{p_end}
{p 16 16 2}{cmd:messages("C:/survey/removals.txt") full replace}{p_end}

{marker check}{...}
{title:Final-data checks}

{p 4 8 2}{cmd:suso paradata check} [{cmd:if} {it:condition}]{cmd:,} {opt qx(file.html)}
{opt data(main.dta)} [{opt st:atus(status)} {opt miss:codes(numlist)}
{opt html(file.html)} {opt filters(varlist)} {opt sav:ing(file.dta)} {opt replace}
{opt top(#)}]{p_end}

{pmore}
Works out the skip logic of the questionnaire for every record of the exported data and compares it
with the answers. It needs no paradata and no server. Afterwards the data in memory have one row for
each question. Other names: {cmd:skiplogic}, {cmd:datacheck}, {cmd:codebook}.{p_end}

{phang2}{cmd:if} {it:condition} chooses records with variables of {opt data(main.dta)}, for example
{cmd:if sector==1}.{p_end}
{phang2}{opt status(status)} keeps interviews by status: {cmd:status(approved)}, or codes of
{cmd:interview__status} such as {cmd:status(100 120 130)}. The codes are 100 completed, 120
approved by the supervisor and 130 approved by headquarters.{p_end}
{phang2}{opt html(file.html)} writes a web page, and {opt saving(file.dta)} saves the table.{p_end}
{phang2}{opt top(#)} is the number of rows in the lists on the screen; here the default is
{cmd:top(10)}.{p_end}
{phang2}{opt qx(file.html)}, {opt data(main.dta)}, {opt misscodes(numlist)} and
{opt filters(varlist)}: see {help suso##options:Paradata options}.{p_end}

{pmore}
Four things are counted: answers to questions that should have been switched off; answers behind a
gate question that itself is unanswered; questions that were asked and not answered; and values of
single-select questions outside the list of options. Multi-select, list and GPS questions are read
from all their columns. If the data have too many variables, a line on the screen asks you to raise
{help maxvar:maxvar}.{p_end}

{pmore}
{bf:Use the main file of the export}, with one row for each interview. When {cmd:interview__id}
repeats, as in a roster file, a warning says that every count is then a number of records, not of
interviews.{p_end}

{pmore}
{bf:Not evaluable} means that a part of the condition that could decide the matter cannot be worked
out, or needs a question that is not in the file. Very long conditions, and those with
{cmd:? :} or {cmd:^}, are among them. Such records are in none of the first three counts; never read
them as correct.{p_end}

{pmore}
{bf:Unanswered questions in a condition.} A comparison such as {cmd:age>17} stays open while
{cmd:age} is unanswered. Where the server would stop with an error, for example when it needs the
value of an unanswered question or searches an unanswered multi-select, it switches the question
off, and suso does the same.{p_end}

{pmore}
The survey software marks questions that were asked and not answered. Two more lines compare these
marks with the logic, for information only. Ignore them if you recoded missing values after the
export.{p_end}

{pmore}
Stored results:{p_end}

{synoptset 34 tabbed}{...}
{synopt:{cmd:r(nviol)}}answers to questions that were switched off{p_end}
{synopt:{cmd:r(nvund)}}answers behind an unanswered gate{p_end}
{synopt:{cmd:r(nbadval)}}values outside the list of options{p_end}
{synopt:{cmd:r(nhard)}}sum of these three{p_end}
{synopt:{cmd:r(nimiss)}}asked and not answered{p_end}
{synopt:{cmd:r(N)}, {cmd:r(ninterviews)}}records, and different interviews among them{p_end}
{synopt:{cmd:r(nquestions)}}questions{p_end}
{synopt:{cmd:r(nevaluated)}, {cmd:r(npartial)}}questions whose condition was worked out; for some
records only{p_end}
{synopt:{cmd:r(nnoteval)}, {cmd:r(nalwayson)}}not evaluable; without any condition{p_end}
{synopt:{cmd:r(nabsent)}, {cmd:r(ncalculated)}}not in the file; calculated variables{p_end}
{synopt:{cmd:r(nsplit)}}questions read from several columns{p_end}
{synopt:{cmd:r(nexpempty)}, {cmd:r(nexpasked)}}differences from the marks of the export; missing when
the file has no marks{p_end}
{synopt:{cmd:r(violvars)}, {cmd:r(vundvars)}, {cmd:r(badvars)}}names of the questions in the first
three counts{p_end}
{synopt:{cmd:r(notevalvars)}}names of the questions that are not evaluable{p_end}

{p 12 12 2}{cmd:suso paradata check if sector==1, ///}{p_end}
{p 16 16 2}{cmd:qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:data("C:/survey/main.dta") ///}{p_end}
{p 16 16 2}{cmd:html("C:/survey/data_qc.html") replace}{p_end}

{marker subcommands}{...}
{marker qx}{...}
{title:Questionnaire metadata}

{p 4 8 2}{cmd:suso paradata qx,} {opt file(file.html)} [{opt sav:ing(file.dta)}
{opt replace}]{p_end}

{pmore}
Reads the questionnaire preview (HTML, from Designer) and leaves one row for each question or
calculated variable, in the order of the questionnaire. {cmd:qx_var} is the name, {cmd:qx_text} the
text without formatting, {cmd:qx_type} the type, {cmd:qx_section} and {cmd:qx_subsection} the place,
{cmd:qx_enable} the full enabling condition, with those of the section and of every group and roster
around the question ({cmd:qx_group_enable} has the groups and rosters alone),
{cmd:qx_enable_deps} the questions that it uses, {cmd:qx_opts} and {cmd:qx_nopts} the options and
their number. Other names: {cmd:questionnaire}, {cmd:instrument}.{p_end}

{phang2}{opt file(file.html)} is the preview, and {opt saving(file.dta)} saves the table.{p_end}

{pmore}
Stored results: {cmd:r(nq)}, the number of rows.{p_end}

{p 12 12 2}{cmd:suso paradata qx, file("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/questions.dta") replace}{p_end}

{marker evidence}{...}
{title:Where the cut-offs come from}

{pstd}
Two limits rest on published work. All others are {bf:conventions}: round numbers that work well as
a start, chosen for this package. We know of no study that measured how often they mark a correct
interview, so there is no {bf:false-positive} rate to quote. Set them for your survey: look at the
distribution first, then choose a limit that gives your team a number of interviews it can really
review.{p_end}

{synoptset 32 tabbed}{...}
{synopt:{bf:With published support}}{p_end}
{synopt:Reading speed: 3.5 words a second}Zhang and Conrad (2014) used 300 milliseconds for a word, and
Conrad and others (2017) 350. Both studied people who read a web survey on a screen, not
interviewers who read aloud, which is slower. The limit here (286) is a little more
cautious.{p_end}
{synopt:Unusual duration: {cmd:zcut(3.5)}}Iglewicz and Hoaglin (1993) recommend 3.5 for the robust
z-score. Using it for the logarithm of the active time is our choice.{p_end}

{synopt:{bf:Conventions}}{p_end}
{synopt:{cmd:fastsecs(2)}, {cmd:burstrun(8)}}fast answers, and runs of them{p_end}
{synopt:{cmd:minactive(5)}}short interview, in minutes; depends on your questionnaire{p_end}
{synopt:{cmd:nightshare(0.25)}, 22:00 to 05:59}work at night; adapt it to local habits{p_end}
{synopt:{cmd:churn(0.20)}}removed answers for each answer given{p_end}
{synopt:{cmd:gapmins(30)}}longest gap that counts as work{p_end}
{synopt:{cmd:cascade(3)}, {cmd:window(60)}}compact removal of answers{p_end}
{synopt:Every recorded pause, or {cmd:pausemins()}}which pauses matter; there is no usual value, so
choose a length that fits your fieldwork{p_end}
{synopt:Faster than colleagues: 35%}less than 35% of the usual time for the same questions; 10 answers
from 2 others for a question, and 10 questions for an interview{p_end}
{synopt:Two interviews at once: 3}minutes with answers in both interviews{p_end}
{synopt:Reading speed: 8 words, 95%, 10 and 25%}which questions and interviewers are
assessed{p_end}
{synopt:Worked backwards: 3 parts}parts of the interview in the reverse order{p_end}
{synopt:GPS: 100 km/h, 1 km, 20 m, 12 hours, 50 m}travel, and repeated location{p_end}
{synopt:At least 10 answers or interviews}smallest number for speed, night work, churn and
durations{p_end}
{synopt:Workload: 20 answers, 2 minutes, 10 days, 95%}which interviews count, a quick start, and many
interviews in one day{p_end}
{synopt:Approvals: 15 minutes, 20 approvals}longest review without an end; smallest number for a
share{p_end}
{synopt:Priorities: 2 and 3 areas}when signals together give {bf:Verify} or {bf:Investigate}{p_end}
{synopt:{cmd:mininterviews(10)}, 5%}interviews for a rank, and the level of the test for "higher than
expected"{p_end}
{synopt:Back-checks: {cmd:top(10)}, {cmd:random(5)}}size of the list, in percent; what you can afford
decides{p_end}

{pstd}
The comparison of the interviewers uses standard statistics: the 95% range of a share (Wilson), the
one-sided Fisher exact test, and the Benjamini-Hochberg correction for many tests. They answer how far
chance alone can explain a difference. They cannot say why an interviewer differs: a difficult area or a
team with long days looks the same as careless work. The counts of
{help suso##check:paradata check} use no cut-offs.{p_end}

{pstd}
{bf:What paradata cannot show.} The export never contains the events that switch questions or
sections on and off, not even in the full form; suso works them out from the questionnaire. The
reduced form leaves out more. A clock that was set forward looks like a long pause. For these
reasons the page says "not available" rather than "no problem" when something could not be
tested.{p_end}

{pstd}
Zhang, C., and F. G. Conrad. 2014. Speeding in web surveys: the tendency to answer very fast and its
association with straightlining. {it:Survey Research Methods} 8(2): 127-135.{break}
Conrad, F. G., R. Tourangeau, M. P. Couper, and C. Zhang. 2017. Reducing speeding in web surveys by
providing immediate feedback. {it:Survey Research Methods} 11(1): 45-61.{break}
Iglewicz, B., and D. C. Hoaglin. 1993. {it:How to Detect and Handle Outliers}. Milwaukee: ASQC Quality
Press.{p_end}

{marker assignment}{...}
{title:Assignments}

{pstd}
An assignment is known by its number, {opt id(#)}. Most commands that change an assignment return its new
state: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(responsiblename)} and {cmd:r(quantity)}. Some commands need a newer server; this is said where
it matters.{p_end}

{marker assignment_list}{...}
{p 4 8 2}{cmd:suso assignment list} [{cmd:,} {opt resp:onsible(login)}
{opt sup:ervisor(login)} {opt status(list)} {opt search:by(text)} {opt archive:d}
{opt ord:er(text)} {opt guid(id)} {opt qver(#)} {opt any:questionnaire} {opt all}
{opt limit(#)} {opt offset(#)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads assignments, one row for each. {opt guid(id)} needs {opt qver(#)} here.{p_end}

{phang2}{opt responsible(login)} keeps the assignments of one person, and
{opt supervisor(login)} those of a team.{p_end}
{phang2}{opt status(list)} keeps {cmd:Open}, {cmd:Completed} or {cmd:Closed}, or several of
them. It needs a server of version 26.06 or later; an older server ignores it, and the command then
stops with return code 459.{p_end}
{phang2}{opt searchby(text)} searches the assignments for a text. {opt archived} lists the archived
assignments instead of the others.{p_end}
{phang2}{opt order(text)} sorts on the server, for example {cmd:order("Id Desc")}.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso assignment list, responsible(int_one) all}{p_end}

{marker assignment_get}{...}
{p 4 8 2}{cmd:suso assignment get,} {opt id(#)} [{opt verbose}]{p_end}

{pmore}
Shows one assignment. {opt id(#)} is its number. The data in memory stay.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(responsiblename)}, {cmd:r(quantity)} and {cmd:r(interviewscount)}.{p_end}

{p 12 12 2}{cmd:suso assignment get, id(100)}{p_end}

{marker assignment_history}{...}
{p 4 8 2}{cmd:suso assignment history,} {opt id(#)} [{opt start(#)} {opt length(#)}
{opt verbose}]{p_end}

{pmore}
Loads what happened to an assignment, one row for each event. {opt id(#)} is its number.{p_end}

{phang2}{opt start(#)} skips that many events; the default is {cmd:start(0)}. {opt length(#)}
is the largest number of events to load; the default is
{cmd:length(1000)}.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(nvars)} and {cmd:r(totalcount)}.{p_end}

{p 12 12 2}{cmd:suso assignment history, id(100)}{p_end}

{marker assignment_quantitysettings}{...}
{p 4 8 2}{cmd:suso assignment quantitysettings,} {opt id(#)} [{opt verbose}]{p_end}

{pmore}
Tells whether the quantity of the assignment {opt id(#)} can be changed.{p_end}

{pmore}
Stored results: {cmd:r(canchangequantity)}.{p_end}

{p 12 12 2}{cmd:suso assignment quantitysettings, id(100)}{p_end}

{marker assignment_create}{...}
{p 4 8 2}{cmd:suso assignment create,} {opt resp:onsible(login)} [{opt guid(id)}
{opt qver(#)} {opt quant:ity(#)} {opt ident:ifying(json)} {opt comm:ents(text)}
{opt target:area(name)} {opt web:mode} {opt email(address)} {opt pass:word(text)}
{opt audio} {opt audios:cope(names)} {opt protect:edvariables(names)}
{opt verbose}]{p_end}

{pmore}
Creates an assignment for an interviewer or supervisor. The version is needed, here or in
{cmd:suso config}.{p_end}

{phang2}{opt responsible(login)} is the login name of the person who gets it.{p_end}
{phang2}{opt quantity(#)} is the number of interviews; {cmd:quantity(-1)} means no limit. Left
out, the server decides.{p_end}
{phang2}{opt identifying(json)} fills in the cover page. It is a JSON list with the variable and the
answer of each question; see the example.{p_end}
{phang2}{opt comments(text)} is a note for the interviewer, and {opt targetarea(name)} a target area
of at most 64 characters.{p_end}
{phang2}{opt webmode} makes it a web interview; {opt email(address)} and {opt password(text)} are for
the respondent. The link is shown and stored in {cmd:r(weblink)}.{p_end}
{phang2}{opt audio} records the interview in the background. {opt audioscope(names)} limits this to
some sections, rosters or variables; it needs a server of version 26.07 or later and cannot be
changed afterwards.{p_end}
{phang2}{opt protectedvariables(names)} are questions whose filled-in answers the interviewer cannot
remove.{p_end}

{pmore}
Stored results: {cmd:r(id)}, the number of the new assignment, {cmd:r(weblink)}, and every
{it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}.{p_end}

{p 12 12 2}{cmd:suso assignment create, responsible(int_one) quantity(5) ///}{p_end}
{p 16 16 2}{cmd:identifying(`"[{c -(}"Variable":"firmname","Answer":"Bakery"{c )-}]"')}{p_end}

{marker assignment_assign}{...}
{p 4 8 2}{cmd:suso assignment assign,} {opt id(#)} {opt resp:onsible(login)}
[{opt verbose}]{p_end}

{pmore}
Gives the assignment {opt id(#)} to another person, {opt responsible(login)}.{p_end}

{p 12 12 2}{cmd:suso assignment assign, id(100) responsible(int_two)}{p_end}

{marker assignment_quantity}{...}
{p 4 8 2}{cmd:suso assignment quantity,} {opt id(#)} {opt n(#)} [{opt verbose}]{p_end}

{pmore}
Sets the number of interviews of the assignment {opt id(#)} to {opt n(#)};
{cmd:n(-1)} means no limit.{p_end}

{p 12 12 2}{cmd:suso assignment quantity, id(100) n(8)}{p_end}

{marker assignment_close}{...}
{marker assignment_downsize}{...}
{p 4 8 2}{cmd:suso assignment downsize,} {opt id(#)} [{opt verbose}]{p_end}
{p 4 8 2}{cmd:suso assignment close,} {opt id(#)} [{opt verbose}]{p_end}

{pmore}
Set the quantity of the assignment {opt id(#)} to the number of interviews that were collected, so
that no new ones can be started. {cmd:close} is the older name of the same request: it does not change
the status of the assignment. Use {cmd:setstatus} for that. Archived assignments and web interviews
cannot be downsized.{p_end}

{pmore}
Stored results of {cmd:downsize}: {cmd:r(request)}, which is {cmd:close} when a server before 26.06
needed the older request.{p_end}

{p 12 12 2}{cmd:suso assignment downsize, id(101)}{p_end}
{p 12 12 2}{cmd:suso assignment close, id(102)}{p_end}

{marker assignment_changestatus}{...}
{marker assignment_setstatus}{...}
{p 4 8 2}{cmd:suso assignment setstatus,} {opt id(#)} {opt status(Open|Closed)}
[{opt comment(text)} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso assignment changestatus,} {opt id(#)} {opt status(Open|Closed)}
[{opt comment(text)} {opt verbose}]{p_end}

{pmore}
Mark the assignment {opt id(#)} as open or closed; {opt status(Open|Closed)} is the new status. Both
names do the same. They need a server of version 26.06 or later and a headquarters or administrator
account; API accounts are refused.{p_end}

{phang2}{opt comment(text)} is a reason of at most 500 characters.{p_end}

{pmore}
Stored results: {cmd:r(status)}.{p_end}

{p 12 12 2}{cmd:suso assignment setstatus, id(103) status(Closed) ///}{p_end}
{p 16 16 2}{cmd:comment("fieldwork finished")}{p_end}
{p 12 12 2}{cmd:suso assignment changestatus, id(103) status(Open)}{p_end}

{marker assignment_unarchive}{...}
{marker assignment_archive}{...}
{p 4 8 2}{cmd:suso assignment archive,} {opt id(#)} [{opt confirm} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso assignment unarchive,} {opt id(#)} [{opt verbose}]{p_end}

{pmore}
Archive the assignment {opt id(#)}, or bring it back. {cmd:archive} needs {opt confirm} and is
written to the {help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso assignment archive, id(104) confirm}{p_end}
{p 12 12 2}{cmd:suso assignment unarchive, id(104)}{p_end}

{marker assignment_audio}{...}
{p 4 8 2}{cmd:suso assignment audio,} {opt id(#)} [{opt on} {opt off}
{opt verbose}]{p_end}

{pmore}
Turns the background recording for the assignment {opt id(#)} {opt on} or {opt off}. Without either,
the present setting is shown.{p_end}

{pmore}
Stored results: {cmd:r(enabled)}, when the setting is shown.{p_end}

{p 12 12 2}{cmd:suso assignment audio, id(100)}{p_end}

{marker assignment_targetarea}{...}
{p 4 8 2}{cmd:suso assignment targetarea,} {opt id(#)} {opt area(name)}
[{opt verbose}]{p_end}

{pmore}
Sets the target area of the assignment {opt id(#)} to {opt area(name)}. Servers from 26.09 accept at
most 64 characters.{p_end}

{p 12 12 2}{cmd:suso assignment targetarea, id(100) area("north_12")}{p_end}

{marker interview}{...}
{title:Interviews and appointments}

{pstd}
An interview is known by {cmd:interview__id}, the long identifier of the exported data. It goes into
{opt id(id)}. The short key such as {cmd:12-34-56-78} works in {cmd:interview search, key()}.{p_end}

{marker interview_list}{...}
{p 4 8 2}{cmd:suso interview list} [{cmd:,} {opt status(status)} {opt id(id)}
{opt guid(id)} {opt qver(#)} {opt any:questionnaire} {opt all} {opt limit(#)}
{opt page(#)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads interviews, one row for each. {help suso##interview_search:interview search} has more filters,
gives the cover page, and needs fewer requests.{p_end}

{phang2}{opt status(status)} keeps one status, for example {cmd:status(Completed)}. {opt id(id)}
keeps one interview. {opt page(#)} loads one page only, by its number.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso interview list, status(Completed) all}{p_end}

{marker interview_search}{...}
{p 4 8 2}{cmd:suso interview search} [{cmd:,} {help suso##filters:{it:filters}}
{opt ord:er(name [desc])} {opt limit(#)} {opt noid:entifying} {opt exp:osed(names)}
{opt cal:endar} {opt all} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads every interview that matches the {help suso##filters:filters}, one row for each. Without filters
these are all interviews of the questionnaire of the session, or of the whole workspace.{p_end}

{phang2}{opt order(name [desc])} sorts by one column, {cmd:desc} for the largest first; the default is
{cmd:order(created)}, oldest first. The names are {cmd:created}, {cmd:updated},
{cmd:received_by_tablet}, {cmd:responsible}, {cmd:responsible_role}, {cmd:interview__status},
{cmd:interview__id}, {cmd:key}, {cmd:assignment__id}, {cmd:errors}, {cmd:unanswered},
{cmd:questionnaire_id} and {cmd:questionnaire_version}.{p_end}
{phang2}{opt noidentifying} leaves out the answers of the cover page. This is about twice as
fast.{p_end}
{phang2}{opt exposed(names)} adds single-select questions and true/false variables that are exposed on
the server or on the cover page, as {cmd:exp_}{it:name}. It needs one questionnaire and one request
for each answer option (at most 30), so it is slower. {cmd:suso questionnaire items, exposed} shows
the names.{p_end}
{phang2}{opt calendar} adds the appointment of each interview.{p_end}
{phang2}{opt all} is accepted, but not needed.{p_end}

{pmore}
Columns: {cmd:interview__id}, {cmd:interview__key}, {cmd:interview__status} (the codes of the export,
with labels), {cmd:interview_mode}, {cmd:assignment__id}, {cmd:responsible},
{cmd:responsible_role}, {cmd:supervisor}, {cmd:was_completed}, {cmd:created}, {cmd:updated},
{cmd:received_by_tablet} (times in UTC), {cmd:errors}, {cmd:unanswered}, {cmd:questionnaire_id},
{cmd:questionnaire_version}, and {cmd:id_}{it:name} for each question of the cover page.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(totalcount)}, {cmd:r(complete)} (0 when the list changed while
it was read; run the command again) and {cmd:r(identifying)}, the names of the cover-page
columns.{p_end}

{p 12 12 2}{cmd:suso interview search, status(Completed) supervisor(sup_a) ///}{p_end}
{p 16 16 2}{cmd:identifying(sector = 2 & n_emp >= 50)}{p_end}

{marker interview_count}{...}
{p 4 8 2}{cmd:suso interview count} [{cmd:,} {help suso##filters:{it:filters}}
{opt verbose}]{p_end}

{pmore}
Shows how many interviews have each status, with one request. The data in memory stay.{p_end}

{pmore}
Stored results: {cmd:r(total)}, {cmd:r(supervisorassigned)}, {cmd:r(interviewerassigned)},
{cmd:r(completed)}, {cmd:r(rejectedbysupervisor)}, {cmd:r(approvedbysupervisor)},
{cmd:r(rejectedbyheadquarters)}, {cmd:r(approvedbyheadquarters)} and {cmd:r(other)}.{p_end}

{p 12 12 2}{cmd:suso interview count, responsible(int_one)}{p_end}

{marker interview_gps}{...}
{p 4 8 2}{cmd:suso interview gps,} {opt var:iable(name)} [{help suso##filters:{it:filters}}
{opt verbose}]{p_end}

{pmore}
Loads the coordinates of one GPS question, {opt variable(name)}, from the map report of the server: {cmd:interview__id},
{cmd:latitude}, {cmd:longitude} and {cmd:n_points}. Accuracy and time are only in
the export. When points are very close together the server may send them as one row: then
{cmd:n_points} is above 1 and {cmd:interview__id} is empty. Use filters to get fewer points at a
time.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(grouped)} (rows with several points), {cmd:r(totalcount)} and
{cmd:r(complete)} (1 when every point has its own row).{p_end}

{p 12 12 2}{cmd:suso interview gps, variable(gps_loc) status(Completed)}{p_end}

{marker calendar_list}{...}
{p 4 8 2}{cmd:suso calendar list} [{cmd:,} {opt overdue}
{opt for(interviews|assignments)} {help suso##filters:{it:filters}} {opt pages:ize(#)}
{opt verbose}]{p_end}

{pmore}
Loads the appointments that interviewers wrote in the calendar of the tablet, one row for each, with
{cmd:event_start} (UTC), {cmd:event_timezone}, {cmd:event_comment}, {cmd:event_completed} and
{cmd:overdue}. Filters other than {opt guid(id)} and {opt qver(#)} concern interviews only; with them,
appointments of assignments are left out. suso cannot change appointments.{p_end}

{phang2}{opt overdue} keeps appointments whose time has passed while the work is not finished.{p_end}
{phang2}{opt for(interviews|assignments)} keeps one kind; without it both are listed.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(n_overdue)} and {cmd:r(complete)}.{p_end}

{p 12 12 2}{cmd:suso calendar list, overdue responsible(int_one)}{p_end}

{marker filters}{...}
{dlgtab:Search filters}

{pstd}
These filters work in {cmd:interview search}, {cmd:interview count}, {cmd:interview gps} and
{cmd:calendar list}. An interview must match all of them.{p_end}

{phang}{opt guid(id)}, {opt qver(#)} or {opt qvar(name)}: the questionnaire, by GUID and version or by
its variable name.{p_end}

{phang}{opt status(list)}: one or more statuses, by name or code: {cmd:SupervisorAssigned} (40),
{cmd:InterviewerAssigned} (60), {cmd:RejectedBySupervisor} (65), {cmd:Completed} (100),
{cmd:ApprovedBySupervisor} (120), {cmd:RejectedByHeadquarters} (125),
{cmd:ApprovedByHeadquarters} (130).{p_end}

{phang}{opt resp:onsible(logins)} and {opt sup:ervisor(logins)}: the persons, by login name.{p_end}

{phang}{opt key(list)} and {opt assign:ment(numlist)}: interview keys, and assignment
numbers.{p_end}

{phang}{opt mode(capi|cawi)}: interviews on a tablet, or on the web.{p_end}

{phang}{opt createdf:rom(date)}, {opt createdt:o(date)}, {opt updatedf:rom(date)} and
{opt updatedt:o(date)}: when the interview was created or last changed, in UTC, written
{cmd:2026-12-01} or {cmd:2026-12-01 14:30}. An end date without a time includes that
day.{p_end}

{phang}{opt err:ors(#)} and {opt unans:wered(#)}: at least # validation errors, or unanswered
questions.{p_end}

{phang}{opt ident:ifying(conditions)}: conditions on questions of the cover page, or on questions and
variables that are exposed on the server, joined by {cmd:&}. Use {cmd:=}, {cmd:>}, {cmd:>=}, {cmd:<},
{cmd:<=}, {cmd:contains} or {cmd:startswith}, for example
{cmd:identifying(sector = 2 & firmname contains "bakery")}. A number is compared with the code or the
numeric answer, a date is written {cmd:2026-12-01}. Capital and small letters are the
same.{p_end}

{phang}{opt where(json)}: a filter in the language of the GraphQL service, for anything else.{p_end}

{marker interview_get}{...}
{p 4 8 2}{cmd:suso interview get,} {opt id(id)} [{opt verbose}]{p_end}

{pmore}
Loads the answers of the interview {opt id(id)}, one row for each question.{p_end}

{pmore}
Stored results: {cmd:r(nobs)} and {cmd:r(nvars)}.{p_end}

{p 12 12 2}{cmd:suso interview get, id("a1000001-0000-4000-8000-000000000001")}{p_end}

{marker interview_stats}{...}
{p 4 8 2}{cmd:suso interview stats,} {opt id(id)} [{opt verbose}]{p_end}

{pmore}
Shows counts for the interview {opt id(id)}. The data in memory stay.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(answered)}, {cmd:r(invalid)}, {cmd:r(withcomments)} and {cmd:r(status)}.{p_end}

{p 12 12 2}{cmd:suso interview stats, id("a1000001-0000-4000-8000-000000000001")}{p_end}

{marker interview_history}{...}
{p 4 8 2}{cmd:suso interview history,} {opt id(id)} [{opt verbose}]{p_end}

{pmore}
Loads what happened to the interview {opt id(id)}, as the server shows it, one row for each event. For
quality checks use {help suso##paradata_get:paradata get}.{p_end}

{pmore}
Stored results: {cmd:r(nobs)} and {cmd:r(nvars)}.{p_end}

{p 12 12 2}{cmd:suso interview history, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001")}{p_end}

{marker interview_pdf}{...}
{p 4 8 2}{cmd:suso interview pdf,} {opt id(id)} {opt saving(file.pdf)} [{opt replace}
{opt verbose}]{p_end}

{pmore}
Saves the interview {opt id(id)} as a PDF file.{p_end}

{pmore}
Stored results: {cmd:r(saved)}, {cmd:r(bytes)}, {cmd:r(sha256)}, {cmd:r(backup)},
{cmd:r(attempts)} and {cmd:r(elapsed_seconds)}, as for
{help suso##export_files:every download}.{p_end}

{p 12 12 2}{cmd:suso interview pdf, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/interview.pdf") replace}{p_end}

{marker interview_hqapprove}{...}
{marker interview_hqunapprove}{...}
{marker interview_approve}{...}
{p 4 8 2}{cmd:suso interview approve,} {opt id(id)} [{opt comment(text)}
{opt verbose}]{p_end}
{p 4 8 2}{cmd:suso interview hqapprove,} {opt id(id)} [{opt comment(text)}
{opt verbose}]{p_end}
{p 4 8 2}{cmd:suso interview hqunapprove,} {opt id(id)} [{opt comment(text)}
{opt verbose}]{p_end}

{pmore}
Approve the interview {opt id(id)} as supervisor or as headquarters, or take back the approval of
headquarters. {opt comment(text)} is kept in the history of the interview.{p_end}

{p 12 12 2}{cmd:suso interview approve, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001")}{p_end}
{p 12 12 2}{cmd:suso interview hqapprove, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") comment("checked")}{p_end}
{p 12 12 2}{cmd:suso interview hqunapprove, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001")}{p_end}

{marker interview_hqreject}{...}
{marker interview_reject}{...}
{p 4 8 2}{cmd:suso interview reject,} {opt id(id)} [{opt comment(text)}
{opt resp:onsible(login)} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso interview hqreject,} {opt id(id)} [{opt comment(text)}
{opt resp:onsible(login)} {opt verbose}]{p_end}

{pmore}
Send the interview {opt id(id)} back as supervisor or as headquarters. {opt comment(text)} tells the
interviewer what to correct.{p_end}

{phang2}{opt responsible(login)} gives it to this person instead of the last interviewer. When the
person is not found, the interview is not rejected.{p_end}

{p 12 12 2}{cmd:suso interview reject, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:comment("please check the revenue")}{p_end}
{p 12 12 2}{cmd:suso interview hqreject, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:responsible(int_two)}{p_end}

{marker interview_assignsupervisor}{...}
{marker interview_assign}{...}
{p 4 8 2}{cmd:suso interview assign,} {opt id(id)} [{opt resp:onsible(login)}
{opt responsibleid(id)} {opt responsiblen:ame(login)} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso interview assignsupervisor,} {opt id(id)} [{opt resp:onsible(login)}
{opt responsibleid(id)} {opt responsiblen:ame(login)} {opt verbose}]{p_end}

{pmore}
Give the interview {opt id(id)} to another interviewer, or to another supervisor. One of the three
options for the person is needed.{p_end}

{phang2}{opt responsible(login)} is the login or the UserId. {opt responsibleid(id)} (UserId only) and
{opt responsiblename(login)} (login only) are older forms.{p_end}

{p 12 12 2}{cmd:suso interview assign, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:responsible(int_two)}{p_end}
{p 12 12 2}{cmd:suso interview assignsupervisor, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") responsible(sup_a)}{p_end}

{marker interview_comment}{...}
{p 4 8 2}{cmd:suso interview comment,} {opt id(id)} {opt question(id)}
{opt comment(text)} [{opt verbose}]{p_end}

{pmore}
Writes a comment to one question of the interview {opt id(id)}. {opt question(id)} is the identifier of
the question; {cmd:commentbyvar} is easier because it takes the name. {opt comment(text)} is the
text.{p_end}

{p 12 12 2}{cmd:suso interview comment, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:question("b2000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:comment("why so high?")}{p_end}

{marker interview_commentbyvar}{...}
{p 4 8 2}{cmd:suso interview commentbyvar,} {opt id(id)} {opt var:iable(name)}
{opt comment(text)} [{opt roster:vector(numlist)} {opt verbose}]{p_end}

{pmore}
Writes a comment to the question {opt variable(name)} of the interview {opt id(id)}. {opt comment(text)}
is the text.{p_end}

{phang2}{opt rostervector(numlist)} is the row in a roster, as whole numbers, for example
{cmd:rostervector(2)}, or {cmd:rostervector(2 1)} for a roster inside a roster.{p_end}

{p 12 12 2}{cmd:suso interview commentbyvar, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") ///}{p_end}
{p 16 16 2}{cmd:variable(revenue) comment("is this per month or per year?")}{p_end}

{marker interview_delete}{...}
{p 4 8 2}{cmd:suso interview delete,} {opt id(id)} [{opt confirm} {opt verbose}]{p_end}

{pmore}
Deletes the interview {opt id(id)}. This cannot be undone. It needs {opt confirm} and is written to the
{help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso interview delete, ///}{p_end}
{p 16 16 2}{cmd:id("a1000001-0000-4000-8000-000000000001") confirm}{p_end}

{marker questionnaire}{...}
{title:Questionnaires}

{pstd}
Most of these commands need one version: give {opt guid(id)} and {opt qver(#)}, or set them with
{cmd:suso config}.{p_end}

{marker questionnaire_list}{...}
{p 4 8 2}{cmd:suso questionnaire list} [{cmd:,} {opt all} {opt limit(#)} {opt offset(#)}
{opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads the questionnaires of the workspace, one row for each version.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso questionnaire list, all}{p_end}

{marker questionnaire_get}{...}
{p 4 8 2}{cmd:suso questionnaire get} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt verbose}]{p_end}

{pmore}
With a version, shows its title and variable name and leaves the data in memory. Without a version,
loads all versions of the questionnaire.{p_end}

{pmore}
Stored results: with a version every {it:field} of the server's answer as
{cmd:r(}{it:field}{cmd:)}, for example {cmd:r(title)} and {cmd:r(variable)}; without one, those of
{help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso questionnaire get, ///}{p_end}
{p 16 16 2}{cmd:guid("0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0") qver(2)}{p_end}

{marker questionnaire_document}{...}
{p 4 8 2}{cmd:suso questionnaire document,} {opt saving(file.json)} [{opt guid(id)}
{opt qver(#)} {opt replace} {opt verbose}]{p_end}

{pmore}
Saves the definition of the questionnaire as JSON, a text file for programs. The quality checks do not
read it: they need the HTML preview from Designer.{p_end}

{pmore}
Stored results: {cmd:r(saved)}, {cmd:r(bytes)}, {cmd:r(sha256)}, {cmd:r(backup)},
{cmd:r(attempts)} and {cmd:r(elapsed_seconds)}, as for
{help suso##export_files:every download}.{p_end}

{p 12 12 2}{cmd:suso questionnaire document, ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/questionnaire.json") replace}{p_end}

{marker questionnaire_items}{...}
{p 4 8 2}{cmd:suso questionnaire items} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt opt:ions} {opt ident:ifying} {opt exp:osed} {opt scope(name)} {opt lang:uage(name)}
{opt verbose}]{p_end}

{pmore}
Loads the questions and calculated variables of one version: {cmd:variable}, {cmd:label}, {cmd:title},
{cmd:entity_type}, {cmd:type}, {cmd:variable_type}, {cmd:scope}, {cmd:identifying} and
{cmd:exposed_since}.{p_end}

{phang2}{opt options} gives one row for each answer option, with {cmd:option_value},
{cmd:option_title} and {cmd:option_parent}.{p_end}
{phang2}{opt identifying} keeps the questions of the cover page, and {opt exposed} these and all
questions and variables that are exposed on the server.{p_end}
{phang2}{opt scope(name)} keeps {cmd:interviewer}, {cmd:supervisor}, {cmd:headquarter} or
{cmd:hidden} questions.{p_end}
{phang2}{opt language(name)} gives the texts in a translation, by its name in Headquarters.{p_end}

{pmore}
Stored results: {cmd:r(n_items)}, and {cmd:r(nobs)} rows.{p_end}

{p 12 12 2}{cmd:suso questionnaire items, options}{p_end}

{marker questionnaire_interviews}{...}
{p 4 8 2}{cmd:suso questionnaire interviews} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt all} {opt limit(#)} {opt offset(#)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads the interviews of one version.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso questionnaire interviews, all}{p_end}

{marker questionnaire_audio}{...}
{p 4 8 2}{cmd:suso questionnaire audio} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt get} {opt on} {opt off} {opt verbose}]{p_end}

{pmore}
Turns the background recording for one version {opt on} or {opt off}. {opt get}, or none of the three,
shows the present setting.{p_end}

{pmore}
Stored results: {cmd:r(enabled)}, when the setting is shown.{p_end}

{p 12 12 2}{cmd:suso questionnaire audio, get}{p_end}

{marker questionnaire_criticality}{...}
{p 4 8 2}{cmd:suso questionnaire criticality} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt get} {opt level(name)} {opt verbose}]{p_end}

{pmore}
Shows or sets what happens when an interview with critical errors is completed. {opt get}, or no
option, shows it.{p_end}

{phang2}{opt level(name)} is Ignore, Warn or Block. Questionnaires made before this setting existed do
not have one: the server then refuses with status 406.{p_end}

{pmore}
Stored results: {cmd:r(criticalitylevel)}, when the setting is shown.{p_end}

{p 12 12 2}{cmd:suso questionnaire criticality}{p_end}
{p 12 12 2}{cmd:suso questionnaire criticality, level(Warn)}{p_end}

{marker maps}{...}
{title:Maps}

{pstd}
Maps are shown on the tablets of the interviewers who have them. {opt workspace(name)} takes another
workspace than the one of the session.{p_end}

{marker maps_list}{...}
{p 4 8 2}{cmd:suso maps list} [{cmd:,} {opt name(text)} {opt users} {opt extent}
{opt workspace(name)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads all maps, sorted by file name.{p_end}

{phang2}{opt name(text)} keeps maps with this text in the file name.{p_end}
{phang2}{opt users} gives one row for each map and person; {cmd:userName} is empty for a map that
nobody has.{p_end}
{phang2}{opt extent} adds the borders and scales of the maps.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(totalcount)} and {cmd:r(complete)}; with {opt users} also
{cmd:r(n_maps)} and {cmd:r(n_unassigned)}.{p_end}

{p 12 12 2}{cmd:suso maps list, name(north) users}{p_end}

{marker maps_upload}{...}
{p 4 8 2}{cmd:suso maps upload,} {opt file(file.zip)} [{opt name(name.zip)}
{opt workspace(name)} {opt verbose}]{p_end}

{pmore}
Uploads a ZIP file of at most 500 MB with one or more maps ({cmd:.tif}, {cmd:.tpk}, {cmd:.mmpk} or
shapefiles). {opt file(file.zip)} is the file on your disk. It is sent once and never repeated by
itself: if the connection breaks, look at {cmd:suso maps list} before you try again.{p_end}

{phang2}{opt name(name.zip)} sends the file under another name, which must also end in
{cmd:.zip}.{p_end}

{pmore}
Stored results: {cmd:r(maps)}, up to 10 names on the server, and {cmd:r(nmaps)}, their number, missing
when it could not be counted.{p_end}

{p 12 12 2}{cmd:suso maps upload, file("C:/survey/region.zip")}{p_end}

{marker maps_unassign}{...}
{marker maps_assign}{...}
{p 4 8 2}{cmd:suso maps assign,} {opt name(map)} {opt user(login)} [{opt workspace(name)}
{opt verbose}]{p_end}
{p 4 8 2}{cmd:suso maps unassign,} {opt name(map)} {opt user(login)} [{opt workspace(name)}
{opt verbose}]{p_end}

{pmore}
Give a map to a person, or take it back. {opt name(map)} is the file name from {cmd:suso maps list}, and
{opt user(login)} the login name.{p_end}

{p 12 12 2}{cmd:suso maps assign, name("a_north_000.tif") user(int_one)}{p_end}
{p 12 12 2}{cmd:suso maps unassign, name("a_north_000.tif") user(int_one)}{p_end}

{marker maps_delete}{...}
{p 4 8 2}{cmd:suso maps delete,} {opt name(map)} [{opt workspace(name)} {opt confirm}
{opt verbose}]{p_end}

{pmore}
Deletes the map with the file name {opt name(map)}. It needs {opt confirm} and is written to the
{help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso maps delete, name("a_north_000.tif") confirm}{p_end}

{marker maps_deleteall}{...}
{p 4 8 2}{cmd:suso maps deleteall} [{cmd:,} {opt workspace(name)} {opt i:knowthis(name)}
{opt dry:run} {opt sleep(ms)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Shows how many maps the workspace has. With {opt iknowthis(name)} it deletes {bf:all} of them. This
cannot be undone.{p_end}

{phang2}{opt iknowthis(name)} is the name of the workspace, typed as a confirmation.{p_end}
{phang2}{opt dryrun} only counts, also when {opt iknowthis(name)} is given.{p_end}
{phang2}{opt sleep(ms)} is the pause between two requests in milliseconds; the default is
{cmd:sleep(200)}.{p_end}

{pmore}
Stored results: {cmd:r(total)}, {cmd:r(deleted)} and {cmd:r(failed)}.{p_end}

{p 12 12 2}{cmd:suso maps deleteall, dryrun}{p_end}

{marker user}{...}
{marker users}{...}
{title:Users and teams}

{pstd}
Commands that show or change one person return every {it:field} of the server's answer as
{cmd:r(}{it:field}{cmd:)}.{p_end}

{marker user_get}{...}
{p 4 8 2}{cmd:suso user get,} {opt id(login)} [{opt verbose}]{p_end}

{pmore}
Shows one user. {opt id(login)} is the login name, the UserId or the e-mail address.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(userid)}, {cmd:r(username)}, {cmd:r(role)}, {cmd:r(islocked)} and
{cmd:r(isarchived)}.{p_end}

{p 12 12 2}{cmd:suso user get, id(int_one)}{p_end}

{marker user_create}{...}
{p 4 8 2}{cmd:suso user create,} {opt role(role)} {opt u:sername(login)}
{opt p:assword(text)} [{opt supervisor(login)} {opt full:name(text)} {opt email(address)}
{opt phone(text)} {opt verbose}]{p_end}

{pmore}
Creates a user.{p_end}

{phang2}{opt role(role)} is {cmd:Interviewer}, {cmd:Supervisor}, {cmd:Headquarter}, {cmd:Observer} or
{cmd:ApiUser}. From 26.04, API and headquarters accounts can create only interviewers and
supervisors.{p_end}
{phang2}{opt username(login)} and {opt password(text)} are what the person signs in with. The server
has rules for the password and says so when it refuses one.{p_end}
{phang2}{opt supervisor(login)} is needed for an interviewer.{p_end}
{phang2}{opt fullname(text)}, {opt email(address)} and {opt phone(text)} are shown in
Headquarters.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}.{p_end}

{p 12 12 2}{cmd:suso user create, role(Interviewer) username(int_new) ///}{p_end}
{p 16 16 2}{cmd:password("test-only-password") supervisor(sup_a)}{p_end}

{marker user_unarchive}{...}
{marker user_archive}{...}
{p 4 8 2}{cmd:suso user archive,} {opt id(login)} [{opt confirm} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso user unarchive,} {opt id(login)} [{opt verbose}]{p_end}

{pmore}
Archive the interviewer or supervisor {opt id(login)}, or bring the person back. {bf:Archiving a}
{bf:supervisor also archives all interviewers of the team.} {cmd:archive} needs {opt confirm} and is
written to the {help suso##destructive:audit log}. If {cmd:unarchive} does not find a login name,
give the UserId.{p_end}

{p 12 12 2}{cmd:suso user archive, id(int_three) confirm}{p_end}
{p 12 12 2}{cmd:suso user unarchive, id(int_three)}{p_end}

{marker supervisor_list}{...}
{p 4 8 2}{cmd:suso supervisor list} [{cmd:,} {opt all} {opt limit(#)} {opt offset(#)}
{opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads the supervisors who are not archived.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso supervisor list, all}{p_end}

{marker supervisor_get}{...}
{p 4 8 2}{cmd:suso supervisor get,} {opt id(login)} [{opt verbose}]{p_end}

{pmore}
Shows the supervisor {opt id(login)}.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(username)} and {cmd:r(isarchived)}.{p_end}

{p 12 12 2}{cmd:suso supervisor get, id(sup_a)}{p_end}

{marker supervisor_interviewers}{...}
{p 4 8 2}{cmd:suso supervisor interviewers,} {opt id(login)} [{opt all} {opt limit(#)}
{opt offset(#)} {opt pages:ize(#)} {opt verbose}]{p_end}

{pmore}
Loads the interviewers of the supervisor {opt id(login)}.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}.{p_end}

{p 12 12 2}{cmd:suso supervisor interviewers, id(sup_a) all}{p_end}

{marker interviewer_get}{...}
{p 4 8 2}{cmd:suso interviewer get,} {opt id(login)} [{opt verbose}]{p_end}

{pmore}
Shows the interviewer {opt id(login)} and the supervisor.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(username)}, {cmd:r(supervisorname)}, {cmd:r(islocked)} and {cmd:r(isarchived)}.{p_end}

{p 12 12 2}{cmd:suso interviewer get, id(int_one)}{p_end}

{marker interviewer_actionslog}{...}
{p 4 8 2}{cmd:suso interviewer actionslog,} {opt id(login)} [{opt start(date)}
{opt end(date)} {opt verbose}]{p_end}

{pmore}
Loads what the interviewer {opt id(login)} did on the tablet: synchronizing, opening and completing
interviews, and so on.{p_end}

{phang2}{opt start(date)} and {opt end(date)} limit the period, for example
{cmd:start(2026-12-01)}. The server covers 7 days when one of them is left out; give both for a longer
period.{p_end}

{pmore}
Stored results: {cmd:r(nobs)} and {cmd:r(nvars)}.{p_end}

{p 12 12 2}{cmd:suso interviewer actionslog, id(int_one) ///}{p_end}
{p 16 16 2}{cmd:start(2026-12-01) end(2026-12-20)}{p_end}

{marker workspace}{...}
{title:Workspaces}

{pstd}
Most of these commands need an administrator account. {opt name(name)} is always the short name of the
workspace, as in the address of its pages. Commands for one workspace return every {it:field} of the
server's answer as {cmd:r(}{it:field}{cmd:)}.{p_end}

{marker workspace_list}{...}
{p 4 8 2}{cmd:suso workspace list} [{cmd:,} {opt userid(login)} {opt search(text)}
{opt includedis:abled} {opt usews} {opt verbose}]{p_end}

{pmore}
Loads up to 1,000 workspaces that the account may see.{p_end}

{phang2}{opt userid(login)} keeps the workspaces of one user, {opt search(text)} those with this text in
the name, and {opt includedisabled} adds the disabled ones.{p_end}

{pmore}
Stored results: {cmd:r(nobs)}, {cmd:r(nvars)} and {cmd:r(totalcount)}.{p_end}

{p 12 12 2}{cmd:suso workspace list, userid(int_one)}{p_end}

{marker workspace_get}{...}
{p 4 8 2}{cmd:suso workspace get,} {opt name(name)} [{opt usews} {opt verbose}]{p_end}

{pmore}
Shows the workspace {opt name(name)}.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(name)} and {cmd:r(displayname)}.{p_end}

{p 12 12 2}{cmd:suso workspace get, name(primary)}{p_end}

{marker workspace_status}{...}
{p 4 8 2}{cmd:suso workspace status,} {opt name(name)} [{opt usews} {opt verbose}]{p_end}

{pmore}
Shows what the workspace {opt name(name)} contains and whether it can be deleted.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, for example
{cmd:r(canbedeleted)}, {cmd:r(existingquestionnairescount)}, {cmd:r(supervisorscount)},
{cmd:r(interviewerscount)} and {cmd:r(mapscount)}.{p_end}

{p 12 12 2}{cmd:suso workspace status, name(primary)}{p_end}

{marker workspace_update}{...}
{marker workspace_create}{...}
{p 4 8 2}{cmd:suso workspace create,} {opt name(name)} {opt display:name(text)}
[{opt usews} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso workspace update,} {opt name(name)} {opt display:name(text)}
[{opt usews} {opt verbose}]{p_end}

{pmore}
Create a workspace, or change the display name of one. {opt name(name)} has at most 12 small letters
and digits and cannot be changed later. {opt displayname(text)} is the name that people see.{p_end}

{p 12 12 2}{cmd:suso workspace create, name(pilot) displayname("Pilot survey")}{p_end}
{p 12 12 2}{cmd:suso workspace update, name(pilot) displayname("Pilot, round 2")}{p_end}

{marker workspace_disable}{...}
{marker workspace_enable}{...}
{p 4 8 2}{cmd:suso workspace enable,} {opt name(name)} [{opt usews} {opt verbose}]{p_end}
{p 4 8 2}{cmd:suso workspace disable,} {opt name(name)} [{opt confirm} {opt usews}
{opt verbose}]{p_end}

{pmore}
Enable or disable the workspace {opt name(name)}. Nobody can work in a disabled workspace, but nothing
is deleted. {cmd:disable} needs {opt confirm} and is written to the
{help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso workspace disable, name(pilot) confirm}{p_end}
{p 12 12 2}{cmd:suso workspace enable, name(pilot)}{p_end}

{marker workspace_delete}{...}
{p 4 8 2}{cmd:suso workspace delete,} {opt name(name)} [{opt i:knowthis(name)}
{opt force} {opt usews} {opt verbose}]{p_end}

{pmore}
Deletes the workspace {opt name(name)}. This cannot be undone; make a
{help suso##backup:backup} first.{p_end}

{phang2}{opt iknowthis(name)} is the same name typed again, as a confirmation. Without it nothing is
deleted.{p_end}
{phang2}{opt force} tries it even when the server says that the workspace still has data. The server can
refuse; the command then stops with return code 459.{p_end}

{p 12 12 2}{cmd:suso workspace delete, name(pilot) iknowthis(pilot)}{p_end}

{marker workspace_assign}{...}
{p 4 8 2}{cmd:suso workspace assign,} {opt userids(logins)} {opt works:paces(names)}
[{opt mode(Assign|Add|Remove)} {opt supervisor(logins)} {opt usews} {opt verbose}]{p_end}

{pmore}
Gives users access to workspaces. {opt userids(logins)} are one or more login names or UserIds, and
{opt workspaces(names)} the workspaces. The change is written to the
{help suso##destructive:audit log}.{p_end}

{phang2}{opt mode(Assign|Add|Remove)}: {cmd:Add} adds these workspaces, {cmd:Remove} takes them away. The
default is {cmd:mode(Assign)}, which {bf:replaces} all workspaces that the users have
now.{p_end}
{phang2}{opt supervisor(logins)} is needed for interviewers, except with {cmd:mode(Remove)}: one
supervisor for all workspaces, or one for each in the same order.{p_end}

{p 12 12 2}{cmd:suso workspace assign, userids(int_one) workspaces(north) ///}{p_end}
{p 16 16 2}{cmd:mode(Add) supervisor(sup_a)}{p_end}

{marker settings}{...}
{title:Notice and statistics}

{pstd}
The notice is a line of text that everybody in the workspace sees in Headquarters. The word
{cmd:globalnotice} may be left out: {cmd:suso settings get}.{p_end}

{marker settings_get}{...}
{p 4 8 2}{cmd:suso settings globalnotice get} [{cmd:,} {opt verbose}]{p_end}

{pmore}
Shows the notice.{p_end}

{pmore}
Stored results: {cmd:r(message)}.{p_end}

{p 12 12 2}{cmd:suso settings globalnotice get}{p_end}

{marker settings_set}{...}
{p 4 8 2}{cmd:suso settings globalnotice set,} {opt message(text)} [{opt verbose}]{p_end}

{pmore}
Changes the notice to {opt message(text)}.{p_end}

{p 12 12 2}{cmd:suso settings globalnotice set, ///}{p_end}
{p 16 16 2}{cmd:message("The server is offline on Friday from 18:00.")}{p_end}

{marker settings_clear}{...}
{p 4 8 2}{cmd:suso settings globalnotice clear} [{cmd:,} {opt confirm}
{opt verbose}]{p_end}

{pmore}
Removes the notice. It needs {opt confirm} and is written to the
{help suso##destructive:audit log}.{p_end}

{p 12 12 2}{cmd:suso settings globalnotice clear, confirm}{p_end}

{marker statistics_questionnaires}{...}
{p 4 8 2}{cmd:suso statistics questionnaires} [{cmd:,} {opt verbose}]{p_end}

{pmore}
Loads the questionnaires that have data for {cmd:statistics report}.{p_end}

{pmore}
Stored results: {cmd:r(nobs)} and {cmd:r(nvars)}.{p_end}

{p 12 12 2}{cmd:suso statistics questionnaires}{p_end}

{marker statistics_questions}{...}
{p 4 8 2}{cmd:suso statistics questions} [{cmd:,} {opt guid(id)} {opt qver(#)}
{opt verbose}]{p_end}

{pmore}
Loads the questions of a questionnaire that can be tabulated.{p_end}

{pmore}
Stored results: {cmd:r(nobs)} and {cmd:r(nvars)}.{p_end}

{p 12 12 2}{cmd:suso statistics questions}{p_end}

{marker statistics_report}{...}
{p 4 8 2}{cmd:suso statistics report,} {opt question(name)} [{opt guid(id)} {opt qver(#)}
{opt expand:teams} {opt status:es(list)} {opt min(#)} {opt max(#)}
{opt conditional(name)} {opt condition(codes)} {opt pivot}
{opt export:type(Excel|Csv|Tab)} {opt saving(file)} {opt replace} {opt q:uery(text)}
{opt verbose}]{p_end}

{pmore}
Loads a table that the server makes from the answers: for a single-select question the number of each
answer, for a numeric question the mean, median and other figures, by team.{p_end}

{phang2}{opt question(name)} is the question, by variable name or identifier.{p_end}
{phang2}{opt expandteams} shows the interviewers of each team.{p_end}
{phang2}{opt statuses(list)} counts only interviews with these statuses, for example
{cmd:statuses(Completed ApprovedBySupervisor)}.{p_end}
{phang2}{opt min(#)} and {opt max(#)}, whole numbers, leave out smaller and larger answers of a numeric
question.{p_end}
{phang2}{opt conditional(name)} names a second question. Add {opt condition(codes)} to count only
interviews with these answer codes, or {opt pivot} for a table of the two questions.{p_end}
{phang2}{opt exporttype(Excel|Csv|Tab)} with {opt saving(file)} saves the table as a file and leaves the
data in memory.{p_end}
{phang2}{opt query(text)} adds further parameters of the REST service, for example
{cmd:query("Length=50")}.{p_end}

{pmore}
Stored results: those of {help suso##pagination:every list}, or for a file
{cmd:r(saved)}, {cmd:r(bytes)}, {cmd:r(sha256)}, {cmd:r(backup)}, {cmd:r(attempts)} and
{cmd:r(elapsed_seconds)}.{p_end}

{p 12 12 2}{cmd:suso statistics report, question(n_emp) expandteams}{p_end}

{marker other}{...}
{title:Any other request}

{pstd}
These two commands send requests that have no command of their own. Prefer the named commands, which
check your input and warn you.{p_end}

{marker cmd_raw}{...}
{p 4 8 2}{cmd:suso raw} {it:path} [{cmd:,} {opt method(name)} {opt q:uery(text)}
{opt body(json)} {opt todata} {opt array:key(name)} {opt save:file(file)}
{opt replace} {opt ct:ype(text)} {opt acc:ept(text)} {opt root}
{opt allow:destructive} {opt verbose}]{p_end}

{pmore}
Sends one request to the REST service. {it:path} starts with {cmd:/api/}, without the workspace, which is
added. Put it in quotes when it holds a question mark.{p_end}

{phang2}{opt method(name)} is the type of request, such as {cmd:POST} or {cmd:PATCH}; the default is
{cmd:method(GET)}.{p_end}
{phang2}{opt query(text)} is the part of the address after the question mark. Put the text in quotes;
without them a text of more than about 5,000 characters fails. {opt body(json)} is the text to
send.{p_end}
{phang2}{opt todata} loads a list into memory; {opt arraykey(name)} names the list in the answer when
there is more than one. Only the page that you asked for is loaded.{p_end}
{phang2}{opt savefile(file)} saves the answer as a file. It cannot be combined with
{opt todata}.{p_end}
{phang2}{opt ctype(text)} and {opt accept(text)} set the headers {it:Content-Type} and {it:Accept}. You
rarely need them.{p_end}
{phang2}{opt root} leaves the workspace out of the address.{p_end}
{phang2}{opt allowdestructive} is needed for {cmd:method(DELETE)}, which is written to the
{help suso##destructive:audit log}.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}; with
{opt todata} {cmd:r(nobs)}, {cmd:r(nvars)} and {cmd:r(totalcount)}; with {opt savefile(file)} the
results of {help suso##export_files:every download}.{p_end}

{p 12 12 2}{cmd:suso raw /api/v1/interviews, query("status=Completed") ///}{p_end}
{p 16 16 2}{cmd:todata arraykey(Interviews)}{p_end}
{p 12 12 2}{cmd:suso raw "/api/v1/assignments?Limit=5", todata}{p_end}

{marker cmd_graphql}{...}
{p 4 8 2}{cmd:suso graphql} [{cmd:,} {opt query(text)} {opt file(file)}
{opt var:iables(json)} {opt node(path)} {opt todata} {opt all} {opt limit(#)}
{opt pages:ize(#)} {opt workspace(name)} {opt sav:ing(file)} {opt replace}
{opt allowmut:ation} {opt confirm} {opt verbose}]{p_end}

{pmore}
Sends a query to the GraphQL service. Give the text in {opt query(text)}, or put it in a file and name
it in {opt file(file)}; one of the two is needed. In {cmd:query()} write a backslash before every dollar
sign; in a file you need none.{p_end}

{phang2}{opt variables(json)} gives values to the variables of the query, as a JSON object. If the query
declares a variable called {cmd:workspace}, suso fills it in.{p_end}
{phang2}{opt node(path)} says where the list is in the answer, for example {cmd:node(maps.nodes)}, and
loads it as data. {opt todata} is then not needed.{p_end}
{phang2}{opt all} reads every page. The query must use the variables {cmd:take} and {cmd:skip}, and
should sort the rows. Ask for {cmd:totalCount:filteredCount} beside {cmd:nodes}, the number of rows that
match your filter: only then can suso notice missing rows. {opt limit(#)} stops after # rows; the
default is {cmd:limit(0)}, no limit other than {cmd:suso config, maxrows()}. {opt pagesize(#)} has the
default {cmd:pagesize(100)}.{p_end}
{phang2}{opt saving(file)} saves the answer as text. It cannot be combined with
{opt node(path)}.{p_end}
{phang2}{opt allowmutation} is needed for text that changes data on the server, and also
{opt confirm} when it deletes. Both are written to the {help suso##destructive:audit log}.{p_end}

{pmore}
Without {opt node(path)} and {opt saving(file)} the values are returned in {cmd:r()} and the data in
memory stay.{p_end}

{pmore}
Stored results: every {it:field} of the server's answer as {cmd:r(}{it:field}{cmd:)}, with their names
in {cmd:r(gqlkeys)}; {cmd:r(nobs)} with {opt node(path)}; with {opt all} also {cmd:r(totalcount)},
{cmd:r(complete)} (0 when rows are missing; a message says so) and {cmd:r(utc)}, the time of the request;
{cmd:r(saved)} and {cmd:r(bytes)} with {opt saving(file)}.{p_end}

{p 12 12 2}{cmd:suso graphql, file("C:/survey/maps.graphql") node(maps.nodes) all}{p_end}

{marker destructive}{...}
{title:Confirmation and audit log}

{pstd}
Commands that delete, archive or disable something do nothing until you confirm. Run them without the
confirmation first: they tell you what they would do, and nothing is changed. A missing {opt confirm}
ends with return code 1.{p_end}

{synoptset 34 tabbed}{...}
{synopthdr:confirmation}
{synoptline}
{synopt:{opt confirm}}{cmd:assignment archive}, {cmd:interview delete}, {cmd:maps delete},
{cmd:user archive}, {cmd:workspace disable}, {cmd:export cancel}, {cmd:settings globalnotice clear}, and
deletions with {cmd:graphql}{p_end}
{synopt:{opt iknowthis(name)}}{cmd:maps deleteall} and {cmd:workspace delete}: type the name of the
workspace{p_end}
{synopt:{opt allowdestructive}}{cmd:raw} with {cmd:method(DELETE)}{p_end}
{synopt:{opt allowmutation}}every change with {cmd:graphql}{p_end}
{synoptline}

{pstd}
{bf:Changes that need no confirmation.} Creating, assigning, approving and rejecting, changing a quantity
or a status, and uploading maps happen at once. Try a new do-file on a test workspace first.{p_end}

{pstd}
{bf:Audit log.} The actions in the table, and {cmd:workspace assign}, are written to a text file: the
time, the user, the workspace, the action and the answer of the server. The file is
{cmd:suso_audit.log} in your PERSONAL folder (type {cmd:sysdir}), or the one that you name with
{cmd:suso config, auditfile()}. If it cannot be written, a warning appears, because the action has
already been done. A line with FAILED or unconfirmed means that the server refused the action or gave no
clear answer. Several Stata sessions can share one log; for an instant you may see a folder with its name
and {cmd:.lock} beside it.{p_end}

{pstd}
If the connection breaks while something is changed, the server may have done it all the same. Look at the
result on the server before you repeat the command.{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
The stored results of each command are listed with it. Type {cmd:return list} directly after the command,
and copy what you need into a local, because the next command replaces {cmd:r()}.{p_end}

{pstd}
Every command that contacts the server also returns {cmd:r(http)}, the status of the answer (200 is a
success), and often {cmd:r(message)}, a text from the server. Lists return:{p_end}

{synoptset 22 tabbed}{...}
{synopt:{cmd:r(nobs)}, {cmd:r(nvars)}}rows and columns in memory{p_end}
{synopt:{cmd:r(totalcount)}}rows on the server, if it says so{p_end}
{synopt:{cmd:r(incomplete)}}1 when rows are missing that you asked for{p_end}

{pstd}
{bf:After an error} {cmd:r(http)} and {cmd:r(message)} hold what the server answered, so that a do-file can
react:{p_end}

{p 12 12 2}{cmd:capture suso user get, id(nobody)}{p_end}
{p 12 12 2}{cmd:if _rc display "`r(http)' `r(message)'"}{p_end}

{marker examples}{...}
{title:Longer examples}

{pstd}
Each command above has its own short example. These show how commands work together.{p_end}

{dlgtab:Interviews that were rejected and not touched since}

{p 12 12 2}{cmd:suso interview search, status(RejectedBySupervisor) ///}{p_end}
{p 16 16 2}{cmd:updatedto(2026-12-10)}{p_end}
{p 12 12 2}{cmd:tabulate responsible}{p_end}

{dlgtab:All quality pages, without a server}

{p 12 12 2}{cmd:suso paradata load, file("C:/survey/paradata.zip")}{p_end}
{p 12 12 2}{cmd:save "C:/survey/events.dta", replace}{p_end}
{p 12 12 2}{cmd:suso paradata suite, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:data("C:/survey/main.dta") filters(sector) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/qc_suite.html") replace}{p_end}

{dlgtab:From the signals to the back-checks}

{pstd}
Write the page and a list with 20% of the interviews with the strongest signals and 10% of the
others. Pauses count from 30 minutes on:{p_end}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata report, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:pausemins(30) mininterviews(5) ///}{p_end}
{p 16 16 2}{cmd:backcheck("C:/survey/calls.xlsx", top(20) random(10)) ///}{p_end}
{p 16 16 2}{cmd:saving("C:/survey/behaviour.html") replace}{p_end}

{pstd}
Call the respondents and fill in the column {cmd:result}. Then read the list back:{p_end}

{p 12 12 2}{cmd:suso paradata backcheck, file("C:/survey/calls.xlsx")}{p_end}
{p 12 12 2}{cmd:display "Problems in the random group: " r(random_problems)}{p_end}

{dlgtab:Compare the interviewers in Stata}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata flags, by(interviewer)}{p_end}
{p 12 12 2}{cmd:list responsible n_interviews n_flagged share_low share_high note}{p_end}

{dlgtab:Your own limits for the signals}

{p 12 12 2}{cmd:use "C:/survey/events.dta", clear}{p_end}
{p 12 12 2}{cmd:suso paradata timing}{p_end}
{p 12 12 2}{cmd:summarize active_min ans_med_s, detail}{p_end}
{p 12 12 2}{cmd:suso paradata flags, minactive(15) burstrun(12)}{p_end}
{p 12 12 2}{cmd:list interview__id responsible n_flags if n_flags>=2}{p_end}

{dlgtab:Name the questions whose final data break the skip logic}

{p 12 12 2}{cmd:suso paradata check, qx("C:/survey/questionnaire.html") ///}{p_end}
{p 16 16 2}{cmd:data("C:/survey/main.dta") status(approved)}{p_end}
{p 12 12 2}{cmd:local look "`r(violvars)' `r(vundvars)' `r(badvars)'"}{p_end}
{p 12 12 2}{cmd:if r(nhard)>0 display "Look at these questions: `look'"}{p_end}

{dlgtab:Continue with an export that was interrupted}

{p 12 12 2}{cmd:suso export list, type(STATA) all}{p_end}
{p 12 12 2}{cmd:suso export download, id(7) saving("C:/survey/data.zip") replace}{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{phang}{bf:The first thing to do.} Run {cmd:suso doctor}, then {cmd:suso ping} and {cmd:suso whoami}. If one
command fails, repeat it with {opt verbose}.{p_end}

{phang}{bf:"suso.jar" is not found, or does not fit.} Keep {cmd:suso.ado}, {cmd:suso.sthlp} and
{cmd:suso.jar} from the same package in one folder. {cmd:which suso} shows the folder that Stata uses. Before
an update, type {cmd:discard}; see {help suso##cmd_doctor:suso doctor}.{p_end}

{phang}{bf:Memory for ado-files.} Stata keeps 1,000 KB of ado-files in memory, and suso needs more. The first
suso command therefore sets {cmd:adosize} to 4000 for this Stata session, unless it is higher already. Your saved
setting does not change; see {help adosize}.{p_end}

{phang}{bf:Status 401 or 403.} 401 means that the user name or password is wrong. 403 means that the account
may not do this, or does not belong to the workspace; {cmd:suso whoami} shows its role and
workspaces.{p_end}

{phang}{bf:Status 404.} The number, name or identifier does not exist in this workspace, or the server is too
old for the request.{p_end}

{phang}{bf:A batch run stops with return code 198 at the first request.} The user name or password is missing;
see {help suso##setup:Connection and settings}.{p_end}

{phang}{bf:A message begins with} "Local file error:". The problem is a file or folder on your computer, not the
network: no permission, a file that is open in another program, or a name that is not allowed. An earlier
file is unchanged.{p_end}

{phang}{bf:The certificate of the server is not trusted.} Ask your IT department to install the certificate of
the organization. {cmd:suso config, insecure} is only a test: exports cannot be downloaded with it.{p_end}

{phang}{bf:The password of a ZIP file is refused although it is right.} See
{help suso##zip_password:Passwords with special characters}. The file is kept: {cmd:suso export extract}
tries again without a new download.{p_end}

{phang}{bf:A list is shorter than expected.} Add {opt all}. Then look at the note about the questionnaire of
the session, and add {opt anyquestionnaire} if you want them all. The last limit is
{cmd:suso config, maxrows()}.{p_end}

{phang}{bf:A paradata command says that no events are loaded.} The data in memory are a result table. Open your
saved events again, or repeat {cmd:suso paradata load}.{p_end}

{phang}{bf:Texts, reading speed or question order are missing on the page.} Add {opt qx(file.html)} with the
preview of the same questionnaire version.{p_end}

{phang}{bf:A saved timing table is refused by} {cmd:flags}. It was made by an older version of suso. Run
{cmd:suso paradata timing} again from the events.{p_end}

{pstd}
Return codes that you may meet:{p_end}

{synoptset 12 tabbed}{...}
{synopthdr:code}
{synoptline}
{synopt:1}the confirmation is missing; nothing was changed (or you pressed Break){p_end}
{synopt:111}the person was not found on the server, or a variable is not in the data{p_end}
{synopt:198}an option is missing, misspelt, or does not fit with another one{p_end}
{synopt:459}the server refused the request, or the input cannot be used; the message says why{p_end}
{synopt:601}a file was not found{p_end}
{synopt:602}the file exists already; add {opt replace}. Or a back-check list already holds
results{p_end}
{synopt:603}the folder does not exist, or the file cannot be written{p_end}
{synopt:900}the data have more variables than Stata allows; raise {help maxvar:maxvar} first{p_end}
{synopt:2000}there are no records, or no work by interviewers{p_end}
{synoptline}

{marker requirements}{...}
{title:Requirements}

{pstd}
Stata 17 or later, which brings the Java that suso needs (11 or later). In Stata 16, install a JDK 11 or
later and type {cmd:java set home "}{it:its folder}{cmd:"}. In Stata 14.2 and 15 only paradata commands on a
{cmd:.tab} file work, without {opt qx(file.html)}. Some requests need a
newer Survey Solutions server; the help says so where it matters. Run {cmd:suso doctor} to check your
computer.{p_end}

{pstd}
To install from a folder on your computer:{p_end}

{p 12 12 2}{cmd:net install suso, ///}{p_end}
{p 16 16 2}{cmd:from("C:/path/to/survey_solutions_api-main/install") replace}{p_end}

{pstd}
The package also has a guide that opens in the browser, {cmd:wiki/index.html}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
{bf:Attique Ur Rehman}, Economist{break}
The World Bank {hline 1} Development Economics (DEC), Enterprise Surveys{break}
Email: {browse "mailto:attique@worldbank.org":attique@worldbank.org}{break}
Web: {browse "https://sites.google.com/view/attique-ur-rehman":https://sites.google.com/view/attique-ur-rehman}{p_end}

{title:Acknowledgments}

{pstd}
Thanks to {bf:Fahad Mirza} (World Bank / CERP,
{browse "https://github.com/fahad-mirza":github.com/fahad-mirza}) for his insights
and guidance, and for his self-contained Stata tooling ({cmd:sparkta},
{cmd:wordcloud2}) that helped shape this package's design.{p_end}

{pstd}
Built on the World Bank
{browse "https://docs.mysurvey.solutions/":Survey Solutions} platform and its
public REST API. This package is an independent client and is not an official
Survey Solutions product.{p_end}

{title:Also see}

{pstd}
Online: {browse "https://docs.mysurvey.solutions/headquarters/api/api-r-package/":Survey Solutions API documentation}{p_end}

{pstd}
Help:  {helpb survEye}, {helpb javacall}, {helpb import}, {helpb shell}{p_end}
