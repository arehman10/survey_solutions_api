[Wiki home](Home.md)

# Command reference

This reference describes the public Stata interface in **suso 1.9.0**. It follows the actual option declarations and routing in [suso.ado](../suso.ado), with explanations from [suso.sthlp](../suso.sthlp). It documents what the wrapper accepts; the server still determines permissions, valid identifiers, and supported API values.

For setup, see [Getting started](Getting-Started.md) and [Configuration](Configuration.md). For operational recipes, see [Exports and backups](Exports-and-Backups.md), [Paradata analysis](Paradata-Analysis.md), and [Reports and data QC](Reports-and-Data-QC.md).

## Syntax and conventions

```stata
suso noun action, required_options optional_options
```

Use full option names as shown below. Values containing spaces belong in quotes. A flag such as `verbose`, `all`, or `confirm` has no parentheses. An option such as `id(value)` takes a value. Options belong to a particular action: accepting `guid()` on `questionnaire get` does not make it valid on `questionnaire list`.

The tables distinguish:

| Result | Effect on the current Stata dataset |
| --- | --- |
| **Rows** | Loads the returned rows as the current dataset, replacing its contents on success. Save or `preserve` your work first. |
| **Fields** | Leaves the dataset in place and exposes available response fields in `r()`. Fields depend on the actual server response. |
| **File** | Saves an artifact without importing it. Leaves the dataset in place. |
| **Local/display** | Performs a local operation or prints information. |

Unless an action-specific requirement says otherwise, `guid()` and `qver()` are optional in the syntax. Commands that need a questionnaire resolve omitted values from `suso config`. An omitted GUID uses the configured GUID. An omitted version or `qver(0)` uses the configured version, but only for the configured questionnaire: with `guid()` of another questionnaire, give its `qver()` too. `qver(0)` does **not** clear an existing version default.

A person can be given by login or by UserId in every option that asks for a person. suso looks the login up first, which costs one request; an unknown login stops with r(111) before anything is changed. Administrator accounts cannot be looked up.

“Effective GUID/version required” below means the requirement can be satisfied either by the action's options or by session configuration. A positive version is required where stated. Use [Configuration](Configuration.md) to inspect or reset defaults.

## Top-level commands and aliases

| Command | Accepted public options | Purpose |
| --- | --- | --- |
| `suso` | None | Print the usage banner. |
| `suso help` or `suso ?` | None | Open installed help, with a brief fallback message if help cannot open. |
| `suso about` or `suso version` | None | Display version/build information; return `r(version)`, `r(build)`, and `r(expected_backend)`. |
| `suso doctor` | `strict` | Check the Stata/Java/JAR environment locally. Return `r(ok)`, `r(ado_build)`, `r(backend_build)`, `r(java_version)`, `r(jar_asked)`, and `r(jar_loaded)`. The line `running from` shows the JAR that Stata uses. `strict` returns error 459 when the check fails. |
| `suso ping` | `verbose` | Make a small export-list request using the current connection configuration. |
| `suso whoami` | `verbose` | Show the signed-in user, role and workspaces. Return `r(user)`, `r(user_id)`, `r(role)`, `r(workspaces)`, and `r(in_workspace)`. The dataset stays. |
| `suso login` | None | Prompt for session credentials. It needs a screen: a batch run stops with r(198), so give the credentials another way there. |
| `suso config` | See the next table | Set, show, or clear session configuration. |
| `suso examples` | None | Print recipes. Aliases: `example`, `recipes`, `cheatsheet`, `cheat`. |
| `suso endpoints` | None | Print the command menu. Aliases: `endpoint`, `commands`, `menu`, `list`. This last alias is a menu, not a server-wide data-list action. |
| `suso raw path` | See [Raw requests](#raw-requests) | Call an endpoint directly. |
| `suso graphql` | See [Raw requests](#raw-requests) | Send any GraphQL query. |
| `suso calendar list` | See [Calendar](#calendar) | Load appointments. |
| `suso backup` | See [Backup](#backup) | Create a local archive run through multiple API calls. |

The display routes and `login` do not forward trailing text to an action parser. Extra text on those routes may therefore be ignored; it is not an accepted way to configure them. For example, `suso login, user(...)` is not a supported public option. Use `suso config, user(...)` or the login dialog.

The router accepts these noun aliases:

| Canonical noun | Aliases |
| --- | --- |
| `assignment` | `assignments` |
| `interview` | `interviews` |
| `questionnaire` | `questionnaires` |
| `export` | `exports` |
| `user` | `users` |
| `supervisor` | `supervisors` |
| `interviewer` | `interviewers` |
| `workspace` | `workspaces` |
| `settings` | `setting` |
| `statistics` | `statistic`, `stats` |
| `maps` | `map` |
| `paradata` | `para` |

There are no public `logout`, `jar`, `init`, or `selftest` commands. `suso config, clear` clears session configuration. Programs whose names start with `_suso_` are implementation helpers, not public commands.

## Configuration

All `config` options are optional; use a comma before options. Calling `suso config` displays settings. Configuration itself does not require a server connection or open a credential prompt.

| Group | Options |
| --- | --- |
| Connection | `server(url)`, `workspace(name)` |
| Authentication | `user(name)`, `password(value)`, `token(value)`, `auth(basic)` or `auth(bearer)` |
| Package/runtime | `jar(path)` |
| Questionnaire defaults | `guid(uuid)`, `qver(integer)` |
| Archive password default | `exportpw(value)` |
| Proxy | `proxyhost(host)`, `proxyport(integer)`, `proxyuser(name)`, `proxypass(value)`, `noproxy` |
| TLS | `insecure`, `noinsecure` — mutually exclusive |
| Timeouts and row cap | `conntimeout(milliseconds)`, `readtimeout(milliseconds)`, `maxrows(integer)` |
| Audit destination | `auditfile(path)` |
| Session operations | `show`, `clear` |

The authentication default is `basic`; `token()` selects `bearer` when no user and password are set. Default connect/read timeouts are 30,000/300,000 milliseconds and the generic paginated-list cap is 100,000 rows. Positive numeric values update those settings; zero means no update for the numeric setters. Negative or missing numeric values are rejected, and a specified proxy port must not exceed 65,535. `clear` removes the stored session configuration first; other options in the same command are applied after it. `jar()` is used only when there is no `suso.jar` on the adopath. A `server()` address that contains a user name or password is refused, and no setting changes.

Do not use `insecure` for downloads: file downloads require verified TLS. See [Configuration](Configuration.md) for credential handling, proxy policy, and certificates.

## Pagination shared by REST list actions

Where listed in an action table, the common paging options are `all`, `limit(integer)`, `pagesize(integer)`, and either `offset(integer)` or `page(integer)`.

| Endpoint family | Position option | Meaning/default position | Default and maximum requested page size |
| --- | --- | --- | --- |
| `assignment list` | `offset()` | Number of rows skipped; starts at 0 | 200 |
| `export list` | `offset()` | Number of rows skipped; starts at 0 | 200 |
| `interview list` | `page()` | Page number; starts at 1 | 100 |
| `questionnaire list` | `offset()` | Page number despite the option's name; starts at 1 | 40 |
| `questionnaire interviews` | `offset()` | Page number; starts at 1 | 200 |
| `supervisor list`, `supervisor interviewers` | `offset()` | Page number; starts at 1 | 200 |

- Without `all` or `limit()`, the wrapper fetches one page and says how many rows the server has. An explicit nonnegative `offset()` or `page()` without `limit()` selects a single page even when `all` is also present.
- A positive `limit()` returns that number of rows and reads as many pages as it needs. `limit(0)` means no limit was given.
- `r(incomplete)` is 1 when the server has more rows than were returned and you did not ask for fewer.
- A server that sends the same page twice stops the list with r(459), and the data in memory stay.
- The rows count as unsaved data: a later `use` needs `clear`.
- `pagesize(0)` selects the action's default. Larger requested values are clamped to the maximum above; a server can impose a smaller limit.
- Negative `limit()`/`pagesize()` values and missing numeric values are rejected. The internal/default position sentinel is `-1`; lower positions are rejected.
- Generic paginated lists also honor the configured `maxrows()` cap. Lists can therefore stop before the server's total count. This cap does not limit export files or paradata.
- Later-page request errors and incompatible column types restore the pre-request dataset. A successful empty result leaves an empty dataset.

`assignment list`, `interview list` and `export list` use the questionnaire stored with `suso config` and say so. `anyquestionnaire` lists all questionnaires instead.

`maps list`, `interview search` and `calendar list` use GraphQL and read every page by themselves; `workspace list` makes one request with a fixed length of 1,000.

## Assignments

Prefix each action with `suso assignment`.

| Action | Required | Optional | Result |
| --- | --- | --- | --- |
| `list` | None | `searchby(text)`, `guid(uuid)`, `qver(integer)`, `responsible(person)`, `supervisor(person)`, `status(Open Completed Closed)`, `order(value)`, `archived`, `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `anyquestionnaire`, `verbose` | Rows |
| `get` | `id(value)` | `verbose` | Fields |
| `history` | `id(value)` | `start(integer)` default 0, `length(integer)` default 1,000, `verbose` | Rows |
| `quantitysettings` | `id(value)` | `verbose` | Fields |
| `create` | `responsible(person)`, effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `quantity(value)`, `email(value)`, `password(value)`, `webmode`, `audio`, `audioscope(names)`, `protectedvariables(names)`, `comments(text)`, `targetarea(value)`, `identifying(json)`, `verbose` | Fields; `r(weblink)` with `webmode` |
| `assign` | `id(value)`, `responsible(person)` | `verbose` | Fields |
| `quantity` | `id(value)`, `n(integer-text)` | `verbose` | Fields |
| `close` | `id(value)` | `verbose` | Fields; sets the quantity to the interviews collected |
| `downsize` | `id(value)` | `verbose` | Fields; as `close`, and `r(request)` says which request was used |
| `setstatus` | `id(value)`, `status(Open` or `Closed)` | `comment(text)` up to 500 characters, `verbose` | Fields and `r(status)` |
| `archive` | `id(value)` and `confirm` to execute | `verbose` | Fields; audited |
| `unarchive` | `id(value)` | `verbose` | Fields |
| `audio` | `id(value)` | `on` or `off`, `verbose` | Fields |
| `targetarea` | `id(value)`, `area(value)` | `verbose` | Fields |

`archived` sends `ShowArchive=true`; it does not archive anything. `quantity, n()` requires an integer string; the command's guidance uses `-1` for unlimited. `create, quantity()` is passed as a JSON value and `identifying()` as JSON identifying data; the wrapper does not validate their full server-side schema. Omitted identifying data becomes an empty array. `password()` here belongs to the assignment payload, not the API connection.

`audio` with neither flag reads the current setting. `on`/`off` change it; specifying both is an error.

These need a recent server: `status()` in `list` and `setstatus` 26.06, `audioscope()` 26.07. `setstatus` also needs a headquarters or administrator account; the server refuses API accounts with HTTP 403. When an older server ignores `status()`, the list stops with r(459) and the data in memory stay. `downsize` uses the older request before 26.06. Closed and archived are different states.

```stata
suso assignment list, searchby("North district") all
suso assignment history, id(123) start(0) length(100)
suso assignment quantity, id(123) n(-1)
suso assignment list, status(Open) responsible(int_01) all
suso assignment setstatus, id(123) status(Closed) comment("Fieldwork finished")
```

## Interviews

Prefix each action with `suso interview`.

| Action | Required | Optional | Result |
| --- | --- | --- | --- |
| `search` | None | filters below, `order(name [desc])`, `limit(integer)`, `pagesize(integer)`, `all`, `calendar`, `noidentifying`, `exposed(names)`, `verbose` | Rows: one per interview |
| `count` | None | filters below, `verbose` | Counts by status in `r()`; the dataset stays |
| `gps` | `variable(name)`, effective GUID and positive version | filters below, `verbose` | Rows: `interview__id`, `latitude`, `longitude`, `n_points` |
| `list` | None | `guid(uuid)`, `qver(integer)`, `status(value)`, `id(value)`, `all`, `limit(integer)`, `page(integer)`, `pagesize(integer)`, `anyquestionnaire`, `verbose` | Rows |
| `get` | `id(value)` | `verbose` | Rows: answers, not a single scalar object |
| `stats` | `id(value)` | `verbose` | Fields |
| `history` | `id(value)` | `verbose` | Rows |
| `pdf` | `id(value)`, `saving(path)` | `replace`, `verbose` | File |
| `approve` | `id(value)` | `comment(text)`, `verbose` | Fields |
| `hqapprove` | `id(value)` | `comment(text)`, `verbose` | Fields |
| `hqunapprove` | `id(value)` | `comment(text)`, `verbose` | Fields |
| `reject` | `id(value)` | `comment(text)`, `responsible(person)`, `verbose` | Fields |
| `hqreject` | `id(value)` | `comment(text)`, `responsible(person)`, `verbose` | Fields |
| `assign` | `id(value)` and a responsible-user option | `responsible(value)`, `responsibleid(uuid)`, `responsiblename(name)`, `verbose` | Fields |
| `assignsupervisor` | `id(value)` and a responsible-user option | `responsible(value)`, `responsibleid(uuid)`, `responsiblename(name)`, `verbose` | Fields |
| `comment` | `id(value)`, `question(value)`, `comment(text)` | `verbose` | Fields |
| `commentbyvar` | `id(value)`, `variable(name)`, `comment(text)` | `rostervector(numlist)`, `verbose` | Fields |
| `delete` | `id(value)` and `confirm` to execute | `verbose` | Fields; audited |

**Filters of `search`, `count` and `gps`:** `guid(uuid)`, `qver(integer)`, `qvar(name)`, `status(list)`, `mode(capi` or `cawi)`, `key(list)`, `assignment(numlist)`, `responsible(logins)`, `supervisor(logins)`, `createdfrom(date)`, `createdto(date)`, `updatedfrom(date)`, `updatedto(date)`, `errors(integer)` and `unanswered(integer)` (at least that many), `identifying(conditions)`, `where(JSON)`.

- `status()` takes names such as `Completed` or export codes such as 100. Dates are UTC, written `2026-12-01` or `2026-12-01 14:30`; an end date without a time includes that day.
- `identifying()` holds conditions on cover-page questions and exposed variables, joined by `&`. Operators: `=`, `>`, `>=`, `<`, `<=`, `contains`, `startswith`. Numbers are compared with the answer code or the numeric answer.
- `search` loads every match, up to `maxrows()`. It gives `interview__id`, `interview__key`, `interview__status`, `assignment__id`, `responsible`, `supervisor`, `created`, `updated`, `errors`, `unanswered`, the questionnaire and one `id_` column for each cover-page question. `noidentifying` leaves these out and is about twice as fast. `calendar` adds the appointment.
- `exposed()` adds answers of single-select questions that are exposed on the server. It makes one search per answer option, so it is slower.
- `count` returns `r(total)`, `r(completed)`, `r(approvedbysupervisor)` and so on for each status.
- `gps` has no accuracy, altitude or time; use an export for those. When the server groups close points, `r(grouped)` is above 0 and `r(complete)` is 0.
- `r(complete)` is 0 when the list changed on the server while it was read. Run the command again.

`list` uses older endpoints that Survey Solutions no longer recommends; prefer `search`.

For `assign` and `assignsupervisor`, `responsible()` takes a UserId, with or without hyphens, or a login. Prefer one of the three alternatives per call; when both ID and name are populated, the ID is sent. `reject, responsible()` looks a login up first and does not reject the interview when it is unknown.

`comment` addresses a question identifier; `commentbyvar` addresses a variable and optionally its roster vector. Omitting `rostervector()` is valid. The Stata numlist is expanded before repeated `rosterVector` query values are constructed.

```stata
suso interview count, supervisor(sup_a)
suso interview search, status(Completed) updatedfrom(2026-12-01) ///
    identifying(sector = 2 & employees >= 50)
suso interview gps, variable(gps_loc) status(Completed)
suso interview stats, id("11111111-2222-4333-8444-555555555555")
suso interview commentbyvar, ///
    id("11111111-2222-4333-8444-555555555555") ///
    variable(sales) comment("Please verify the reported units") rostervector(1)
```

## Questionnaires

Prefix each action with `suso questionnaire`.

| Action | Required | Optional | Result |
| --- | --- | --- | --- |
| `list` | None | `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `verbose` | Rows |
| `get` | Effective GUID | `guid(uuid)`, `qver(integer)`, `verbose` | Fields for a positive version; rows of versions otherwise |
| `items` | Effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `language(name)`, `scope(value)`, `identifying`, `exposed`, `options`, `verbose` | Rows: questions and calculated variables, or answer options with `options` |
| `document` | `saving(path)`, effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `replace`, `verbose` | File: questionnaire document as JSON |
| `interviews` | Effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `verbose` | Rows |
| `audio` | Effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `get`, `on`, `off`, `verbose` | Fields |
| `criticality` | Effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `get`, `level(value)`, `verbose` | Fields |

`audio` reads when no mode is specified; `get`, `on`, and `off` are mutually exclusive. `criticality` reads when `get` is present or `level()` is absent. Consequently `get level(Warn)` performs a read; use `level(Warn)` alone to write. Accepted levels are `Ignore`, `Warn`, and `Block`, normalized by the wrapper. The server can report `Unknown`, which cannot be set, and answers 406 for an old questionnaire without this feature.

`items` loads `variable`, `label`, `title`, `entity_type`, `type`, `variable_type`, `scope`, `identifying` and `exposed_since`. `scope()` is `interviewer`, `supervisor`, `headquarter` or `hidden`. `exposed` keeps cover-page and exposed items. `get` without a version returns all versions.

`document` calls the API document endpoint and saves JSON, not a PDF. It does not create the exported HTML preview expected by `paradata qx`; see [Reports and data QC](Reports-and-Data-QC.md) for questionnaire HTML inputs.

## Exports

Prefix each action with `suso export`. See [Exports and backups](Exports-and-Backups.md) for complete workflows and recovery.

| Action | Required | Optional | Result |
| --- | --- | --- | --- |
| `list` | None | `type(value)`, `istatus(value)`, `guid(uuid)`, `qver(integer)`, `estatus(value)`, `hasfile`, `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `anyquestionnaire`, `verbose` | Rows: export jobs |
| `start` | `type(value)`, effective GUID and positive version | `istatus(value)`, `guid(uuid)`, `qver(integer)`, `from(value)`, `to(value)`, `meta`, `nometa`, `paradatareduced`, `translation(uuid)`, `verbose` | Fields, including job ID when returned |
| `status` | `id(value)` | `verbose` | Fields, `r(preparation_state)`, `r(eta)` while it runs, `r(error)` when it failed |
| `get` | `type(value)`, `saving(path)`, effective GUID and positive version | `guid(uuid)`, `qver(integer)`, `istatus(value)`, `from(value)`, `to(value)`, `paradatareduced`, `meta`, `nometa`, `translation(uuid)`, `pollsecs(integer)`, `jobtimeout(integer)`, `replace`, `unzip`, `unzipw(value)`, `unzipto(path)`, `verbose` | File, optional extraction; no data import |
| `get` with `versions()` | `type(STATA)`, `saving(path)`, `versions(all)` or `versions(numlist)`, effective GUID | `appendto(path)`, `clear`, `guid(uuid)`, `istatus(value)`, `from(value)`, `to(value)`, `meta`, `nometa`, `translation(uuid)`, `unzipw(value)`, `pollsecs(integer)`, `jobtimeout(integer)`, `replace`, `verbose` | One archive for each version, and the [appended files](Exports-and-Backups.md#append-several-versions-of-one-questionnaire) |
| `append` | `files(paths)`, `appendto(path)` | `versions(numlist)`, `unzipw(value)`, `replace`, `clear`, `verbose` | Appended files; no API request |
| `download` | `id(value)`, `saving(path)` | `replace`, `unzip`, `unzipw(value)`, `unzipto(path)`, `verbose` | File, optional extraction; no data import |
| `extract` | `file(path)` | `unzipto(path)`, `unzipw(value)` | Local extraction; no API request or data import |
| `cancel` | `id(value)` and `confirm` to execute | `verbose` | Fields; audited |

`type()` is `Tabular`, `STATA`, `SPSS`, `Binary`, `DDI`, `Paradata` or `AudioAudit`. `istatus()` is `All`, `SupervisorAssigned`, `InterviewerAssigned`, `Completed`, `RejectedBySupervisor`, `ApprovedBySupervisor`, `RejectedByHeadquarters` or `ApprovedByHeadquarters`. Other values stop with r(198). `Binary` holds pictures, audio answers and other files, without the audio audit; use `AudioAudit` for that. `from()` and `to()` are UTC and filter by the last change of the interview. Letting the server write to cloud storage is not supported.

`meta` and `nometa` conflict. `paradatareduced` is the public export option; `reduced` belongs to `paradata get`, not `export get`. `export extract` does not accept `replace`, `verbose`, `saving()`, or `unzip`.

## Users, supervisors, and interviewers

| Command | Required | Optional | Result |
| --- | --- | --- | --- |
| `suso user get` | `id(value)` | `verbose` | Fields |
| `suso user create` | `role(value)`, `username(name)`, `password(value)` | `fullname(text)`, `phone(value)`, `email(value)`, `supervisor(value)`, `verbose` | Fields |
| `suso user archive` | `id(person)` and `confirm` to execute | `verbose` | Fields; audited |
| `suso user unarchive` | `id(person)` | `verbose` | Fields |
| `suso supervisor list` | None | `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `verbose` | Rows |
| `suso supervisor get` | `id(value)` | `verbose` | Fields |
| `suso supervisor interviewers` | `id(person)` | `all`, `limit(integer)`, `offset(integer)`, `pagesize(integer)`, `verbose` | Rows |
| `suso interviewer get` | `id(person)` | `verbose` | Fields |
| `suso interviewer actionslog` | `id(person)` | `start(value)`, `end(value)`, `verbose` | Rows; 7 days when `start()` or `end()` is left out |

Accepted user roles are `Supervisor`, `Interviewer`, `Headquarter`, `Observer`, and `ApiUser`, normalized by the wrapper. `role(Interviewer)` needs `supervisor()`. From server 26.04, API and headquarters accounts can create only supervisors and interviewers. `user create, password()` sets the new user's password; it does not change the current API password. The archive guard warns that archiving a user also archives their interviewers. There is no wrapped `user list` or `interviewer list` action; use the available supervisor/team routes or a suitable raw endpoint.

## Workspaces

Workspace actions use the **server root** by default. After HTTP 403, `list`, `get`, `update` and `assign` are tried once through the configured workspace. `usews` uses that route directly; it does not choose a different workspace name. Every action below accepts `usews` and `verbose` in addition to its listed options.

| Action after `suso workspace` | Required | Other optional options | Result |
| --- | --- | --- | --- |
| `list` | None | `userid(person)`, `search(text)`, `includedisabled` | Rows; one request with `Start=0&Length=1000` |
| `get` | `name(value)` | None | Fields |
| `status` | `name(value)` | None | Fields, including deletion eligibility when supplied |
| `create` | `name(value)`, `displayname(text)` | None | Fields |
| `update` | `name(value)`, `displayname(text)` | None | Fields; changes the display name |
| `enable` | `name(value)` | None | Fields |
| `disable` | `name(value)` and `confirm` to execute | None | Fields; audited |
| `delete` | `name(value)` and matching `iknowthis(value)` to execute | `force` | Fields; audited |
| `assign` | `userids("person1 person2 ...")`, `workspaces("name1 name2 ...")` | `mode(value)`, `supervisor(value)` | Fields; audited |

The client checks new workspace names against `^[0-9a-z,]+$` and a maximum length of 12. Use straightforward lowercase letters/digits for practical names; final acceptance belongs to the server. `update` changes `DisplayName`, not the short name used in URLs.

`delete` first requires the exact name in `iknowthis()`, then checks server status. If `CanBeDeleted` is not true, it stops unless `force` is specified. `force` does not bypass the typed-name confirmation and does not grant server permissions. Review `workspace status` first.

`assign` accepts modes `Assign` (default), `Add`, or `Remove`. **Without `mode()` the listed workspaces replace all present workspaces of these users.** Use `mode(Add)` to add one and `mode(Remove)` to take one away. `supervisor()` is one person for all workspaces, or one per workspace in the same order. Interviewers need a supervisor except with `mode(Remove)`.

## Settings

Only `globalnotice` is wrapped. `suso settings get`, `set` and `clear` are short forms.

| Command | Required | Optional | Result |
| --- | --- | --- | --- |
| `suso settings globalnotice get` | None | `verbose` | Shows the notice; `r(message)` |
| `suso settings globalnotice set` | `message(text)` | `verbose` | Fields |
| `suso settings globalnotice clear` | `confirm` to execute | `verbose` | Fields; audited |

## Statistics

| Action after `suso statistics` | Required | Optional | Result |
| --- | --- | --- | --- |
| `questionnaires` | None | `verbose` | Rows |
| `questions` | Effective GUID | `guid(uuid)`, `qver(integer)`, `verbose` | Rows |
| `report` | `question(value)`, effective GUID | `guid(uuid)`, `qver(integer)`, `min(integer)`, `max(integer)`, `conditional(question)`, `condition(codes)`, `pivot`, `expandteams`, `statuses(list)`, `exporttype(Excel` or `Csv` or `Tab)`, `saving(path)`, `replace`, `query(string)`, `verbose` | Rows without `saving()`; file with it |

Without `saving()`, all rows are loaded and the figures are numbers. `conditional()` with `condition()` keeps interviews with these answer codes in a second question; with `pivot` it makes a table of the two questions. `min()` and `max()` limit a numeric question. `expandteams` gives one row per interviewer. `exporttype()` needs `saving()`. `query()` appends an already constructed query string to the request.

```stata
suso statistics report, question(age) conditional(sex) condition(1) expandteams
```

## Maps

Maps use GraphQL at the server's `/graphql` endpoint. `workspace()` is passed in the GraphQL variables; omitted values use the configured workspace. All actions below require an effective workspace and accept `verbose`.

| Action after `suso maps` | Required | Other optional options | Result |
| --- | --- | --- | --- |
| `list` | Effective workspace | `workspace(name)`, `name(text)`, `users`, `extent`, `pagesize(integer)` default 100 | Rows |
| `upload` | `file(path)` and effective workspace | `name(value)`, `workspace(name)` | Upload; `r(http)` |
| `delete` | `name(value)`, effective workspace, and `confirm` to execute | `workspace(name)` | `r(http)`; audited |
| `deleteall` | Effective workspace | `workspace(name)`, `iknowthis(value)`, `sleep(integer)` default 200 ms, `pagesize(integer)` default 100, `dryrun` | Preserves the active dataset; deletion counts after execution |
| `assign` | `name(value)`, `user(value)`, effective workspace | `workspace(name)` | `r(http)` |
| `unassign` | `name(value)`, `user(value)`, effective workspace | `workspace(name)` | `r(http)` |

`list` fetches every page, sorted by file name, each map once. `name()` keeps maps whose file name contains the text; `users` gives one row per map and user; `extent` adds the borders and scales. `pagesize()` must be positive; `all`, `offset()`, and `limit()` are not accepted. It returns `r(nobs)`, `r(totalcount)` and `r(complete)`, which is 0 when the list kept changing on the server while it was read. Fields that an older server does not have are left out with a note. A failed request restores the starting dataset.

Upload a `.zip` archive of at most 500 MB with shapefiles, `.tif`, `.tpk` or `.mmpk` maps. The default upload name is the input basename; it must end in `.zip`. `r(maps)` holds the first 10 names on the server and `r(nmaps)` their number. Assign/unassign control user access to a map; they do not create or delete the map itself.

`deleteall` first fetches the map list and deletes nothing when the list changes meanwhile. It is a dry run unless `iknowthis()` exactly matches the effective workspace and `dryrun` is absent. The Break key stops it. It continues through individual deletion failures, writes them to the audit log, then returns `r(deleted)`, `r(failed)`, and `r(total)`. `sleep()` must be nonnegative. Dry runs and the no-maps branch do not promise these execution counters.

```stata
* Read-only preview: this never deletes maps.
suso maps deleteall, workspace(examplews) dryrun
```

## Calendar

`suso calendar list` loads one row per appointment of interviews and assignments. It only reads. Optional: `for(interviews` or `assignments)`, `overdue`, `pagesize(integer)`, `verbose`, and the filters of [`interview search`](#interviews).

Columns: `event_start` (UTC), `event_timezone`, `event_comment`, `event_completed`, `overdue`, and the interview or assignment. `overdue` is 1 when the time has passed, the appointment is not marked completed, and the interview is not completed or approved. Filters other than `guid()` and `qver()` apply to interviews only, so assignments are then left out. The server cannot filter on appointments, so suso reads all matching interviews first. Results: `r(nobs)`, `r(n_overdue)`, `r(complete)`.

```stata
suso calendar list, overdue responsible(int_01)
```

## Backup

```stata
suso backup, dir("C:/survey/archive") types("STATA Paradata")
```

Required: `dir(path)`, plus configured server and workspace. Optional: `types(string)`, `istatus(value)`, `nometa`, `pollsecs(integer)`, `jobtimeout(integer)`, `noexports`, `noquestionnaires`, `noworkspace`, `archived`, `interviewers`, `verbose`.

The command preserves the current dataset and returns `r(ok)`, `r(skipped)`, `r(failed)`, `r(complete)`, `r(scope)`, `r(root)`, and `r(dir)`. These counts and the skip switches have specific meanings; see [Exports and backups](Exports-and-Backups.md#back-up-the-configured-workspace). It is an archive workflow, not a server-restore command.

## Paradata

The public actions are `get`, `load`, `timing`, `flags`, `skips`, `report`, `qx`, `check`, `suite`, and `backcheck`. Their inputs, options, cached-data requirements, and returned results are documented in [Paradata analysis](Paradata-Analysis.md) and [Reports and data QC](Reports-and-Data-QC.md). They are not interchangeable with REST `list` paging options.

## Raw requests

```stata
suso raw /api/v1/assignments, query("Offset=0&Limit=10") ///
    todata arraykey(Assignments)
```

The endpoint path is required. It may stand in quotes, and needs them when it contains `?` or `=`. Accepted options are:

| Option | Meaning |
| --- | --- |
| `method(value)` | HTTP method; defaults to `GET`, normalized to uppercase. |
| `query(string)` | Query string supplied as written; construct/encode values appropriately. Put the text in quotes; without them a text of more than about 5,000 characters fails. |
| `body(json)` | Request body supplied as written. |
| `ctype(value)` | Content type; a nonempty body defaults to JSON when this is omitted. |
| `accept(value)` | Accept header; defaults to JSON in the transport. |
| `todata` | Parse the response into the current dataset. |
| `arraykey(name)` | Preferred array key for row loading. |
| `savefile(path)` | Download the response to a file. |
| `replace` | Permit replacing an existing `savefile()` target. |
| `root` | Omit the configured workspace prefix. |
| `allowdestructive` | Permit a raw `DELETE`; without it the Java backstop rejects the request. |
| `verbose` | Print request diagnostics. |

Choose a single response mode: fields by default, `todata` for rows, or `savefile()` for a file. `todata` and `savefile()` together are refused. `arraykey()` matters only for row loading.

The raw destructive gate is based on `method(DELETE)`. It is not a blanket confirmation system for every POST/PATCH endpoint that might change data. Raw requests require knowing the endpoint's behavior. Raw DELETE requests are audited.

### GraphQL queries

`suso graphql` sends any query to the GraphQL service of the server.

| Option | Meaning |
| --- | --- |
| `query(text)` or `file(filename)` | The query. In `query()` type a backslash before each dollar sign; in a file none is needed. |
| `variables(JSON)` | Values for the variables of the query. A declared variable `workspace` is filled in by suso. |
| `workspace(name)` | Another workspace than the configured one. |
| `node(path)` | The list in the reply that becomes the dataset, such as `maps.nodes`. `todata` is optional with it. |
| `all`, `limit(integer)`, `pagesize(integer)` | Read every page. The query must use the variables `take` and `skip`, and should ask for an order and for `totalCount:filteredCount` (the rows that match your filter), so that suso knows when every row has arrived. |
| `saving(filename)`, `replace` | Write the raw reply to a file instead. |
| `allowmutation`, `confirm` | Needed for queries that change data; deletions need both. They are written to the audit log. |

Without `node()` or `saving()` the values are returned in `r()` and the dataset stays. With `node()` the results are `r(nobs)`, `r(totalcount)` and `r(complete)`; `r(complete)` is 0 when rows are missing.

```stata
suso graphql, query("query{viewer{userName role}}")
return list
```

## Stored results and safe scripting

Inspect `return list` immediately after a successful command. Results are not a persistent job registry: another command can replace them.

| Result family | Typical values |
| --- | --- |
| HTTP | `r(http)` for request-oriented commands. Do not assume one universal numeric/string representation across every wrapper. |
| Failed requests | `r(http)` and `r(message)` hold the HTTP status and the server's text, also after `capture`. |
| REST rows | Numeric `r(nobs)`, `r(nvars)`, `r(incomplete)`, and `r(totalcount)` when the server supplies a total. |
| GraphQL rows | `r(nobs)`, `r(totalcount)`, and `r(complete)`. |
| Single response objects | Lowercased, sanitized field names such as `r(responsiblename)`, `r(exportstatus)`, or `r(jobid)`. These generally arrive as local macros; nested objects/arrays may be serialized JSON text. |
| Downloads | `r(saved)`, `r(bytes)`, `r(sha256)`, `r(backup)`, `r(elapsed_seconds)`, `r(attempts)` when populated by that download. |
| Export/extraction/backup | Additional command-specific results in [Exports and backups](Exports-and-Backups.md#stored-results). |

Rows are held in the active dataset, not duplicated as a list inside `r()`. Response fields may be absent on empty success responses. Diagnostic/display commands and dry-run branches should not be treated as if they returned a server object.

```stata
suso export start, type(STATA) ///
    guid("11111111-2222-4333-8444-555555555555") qver(1)
local jobid `"`r(jobid)'"'

* The saved local survives subsequent r-class commands in this do-file.
suso export status, id(`jobid')
```

## Destructive guards and troubleshooting

`confirm` gates assignment/user archiving, interview deletion, export cancellation, workspace disabling, map deletion, and global-notice clearing. Workspace deletion uses matching `iknowthis()` plus the status check; map bulk deletion uses its own matching-name/dry-run mechanism. Other write actions such as approval, assignment, creation, and setting changes do not all require confirmation.

The configured audit destination records selected destructive actions, also when they failed or their result is not known; it is not a complete API activity log. When the file cannot be written, suso says so; the action itself is not undone. Several Stata sessions can write to one file at the same time.

For request errors, validation failures, TLS, and recovery, use [Troubleshooting](Troubleshooting.md).
