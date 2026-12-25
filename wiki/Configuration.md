[Wiki home](Home.md)

# Configuration

`suso config, ...` stores settings in the current Stata session. It can also configure offline extraction without contacting a server or opening a credential dialog. Use `suso config, show` to inspect settings and `suso config, clear` to reset them.

## Connection and identity options

| Option | Purpose and behaviour |
| --- | --- |
| `server(url)` | Base Survey Solutions server URL; supply HTTPS for authenticated requests and downloads. An address that contains a user name or password is refused with r(198), and no setting changes |
| `workspace(name)` | Workspace short name, such as `primary` |
| `user(name)` | API username for Basic authentication |
| `password(value)` | Basic-authentication password; explicit values typed into commands can appear in command history or logs |
| `auth(basic)` / `auth(bearer)` | Select authentication mode; default is `basic` |
| `token(value)` | Bearer token. Without a user and password it selects bearer authentication by itself |
| `guid(uuid)` | Default questionnaire identifier for commands that accept questionnaire defaults |
| `qver(integer)` | Default version of the questionnaire in `guid()`; never used for another questionnaire |
| `jar(path)` | Path to `suso.jar` when there is none on the adopath. A `suso.jar` on the adopath is used first. The path is stored in full, so a later `cd` does not matter |
| `exportpw(value)` | Password used for supported encrypted export archives when the extraction command has no explicit password |
| `show` | Display configuration, masking the stored password, bearer token and export password |
| `clear` | Clear session configuration, including questionnaire defaults, credentials, proxy settings and explicit JAR path. Other options in the same command are set after clearing |

Passwords, tokens and user names are sent exactly as given, also with `$`, backticks or quotes. Stata itself replaces `$name` before the command starts: type `\$` for a dollar sign in a do-file or on the command line. The sign-in window of `suso login` and `SUSO_PASSWORD` need no backslash.

Settings are not saved as a persistent configuration file. This does not erase values already recorded in a do-file, log or Stata history. The audit log described below is a separate output for selected destructive operations.

### Basic authentication

```stata
suso config, server("https://survey.example.invalid") ///
    workspace("primary") user("API_USER") auth(basic)
```

Replace the URL and account name. The helper loads `SUSO_PASSWORD` from the process environment when neither a password nor a token is already set. An actual API request may prompt when Basic credentials are missing; `suso config` itself does not. `suso login` explicitly opens the credential dialog and stores the entered values.

**Batch runs** (`stata /e do file.do`, scheduled jobs) have no window for a password. A request without a user or password stops there with r(198) and says what is missing. Give the user with `suso config, user()`, and set the environment variable `SUSO_PASSWORD` before Stata starts; suso reads it by itself. A token works too.

### Bearer authentication

A token can be read into a local macro from an environment variable and then supplied explicitly:

```stata
local api_token : environment SUSO_TOKEN
suso config, server("https://survey.example.invalid") ///
    workspace("primary") auth(bearer) token("`api_token'")
```

The variable must contain a token usable with your server. `token()` alone is enough when no user and password are set; add `auth(bearer)` when they are. `SUSO_TOKEN` is read explicitly by this example, whereas `SUSO_PASSWORD` has built-in fallback handling.

When switching accounts or authentication modes, clear the old configuration and then set the intended values. After `clear`, a later initialization can read `SUSO_PASSWORD` from the environment again.

### Questionnaire defaults

```stata
suso config, guid("11111111-1111-4111-8111-111111111111") qver(1)
```

The example UUID is a placeholder. Discover your actual identifier and version with `suso questionnaire list, all`. Per-command values override defaults where that action accepts them. Use `guid()` for the API questionnaire identifier and `qx()` for a local questionnaire HTML input in paradata commands; `questionnaire()` is not an export option in this build.

`assignment list`, `interview list` and `export list` use this default and say so. Add `anyquestionnaire` to one of them to list all questionnaires. `guid()` for another questionnaire needs its own `qver()`, because the server ignores a questionnaire without a version in these lists. `suso backup` always saves the assignments of all questionnaires.

## Timeouts and pagination

| Option | Default | Meaning |
| --- | --- | --- |
| `conntimeout(ms)` | `30000` | Connection timeout in milliseconds |
| `readtimeout(ms)` | `300000` | Deadline for receiving the complete response, including its body, per request/redirect hop |
| `maxrows(integer)` | `100000` | Cap on records loaded by capped paginated API list operations; not a limit on export files or local paradata size |

```stata
suso config, conntimeout(30000) readtimeout(300000) maxrows(200000)
```

These configuration options and `qver()` accept nonnegative integers; positive values update the stored setting, while zero leaves it unchanged. Missing (`.`) and negative values are rejected. Do not use `maxrows(0)` to request unlimited rows. A larger read timeout does not change the export job's polling deadline; `pollsecs()` and `jobtimeout()` belong to the export workflow and use seconds.

Without `all` or `limit(#)`, ordinary paginated list commands load the first page and say how many rows the server has. `limit(#)` reads as many pages as it needs, and `all` follows pages up to `maxrows()`. `r(incomplete)` is 1 when the server has more rows than were returned. Inspect `r(nobs)` and any available `r(totalcount)` to understand how much was loaded. See [the command reference](Command-Reference.md).

## TLS and proxies

| Option | Behaviour |
| --- | --- |
| `proxyhost(host)` | Explicit HTTP proxy host |
| `proxyport(integer)` | Explicit proxy port; positive values through 65535 update it, zero leaves it unchanged |
| `proxyuser(name)` / `proxypass(value)` | Credentials for a proxy requiring Basic authentication |
| `noproxy` | Remove all proxy settings |
| `insecure` | Skip certificate-chain verification for this command's HTTP client on non-download requests; hostname checking remains enabled |
| `noinsecure` | Restore certificate-chain verification |

```stata
suso config, proxyhost("proxy.example.invalid") proxyport(8080)
suso config, noinsecure
```

Replace the proxy hostname. For authenticated proxies, supply the required `proxyuser()` and `proxypass()` through your controlled credential workflow. The API and proxy credentials are separate. Basic HTTPS CONNECT also depends on the Stata JVM's tunneling policy; the command does not change that policy globally.

Downloads always require verified TLS. `insecure` does not make insecure downloads work and is rejected when combined with `noinsecure`. For a corporate certificate error, identify the JVM used by Stata and work with its managed trust configuration; see [troubleshooting](Troubleshooting.md). Do not infer browser trust from Java trust: they may use different certificate stores.

## Audit output and action guards

```stata
suso config, auditfile("C:/survey/suso-audit.log")
```

`auditfile(path)` selects the destination for selected destructive-action records. The default is `suso_audit.log` in Stata's PERSONAL directory. Records include time, configured user/server/workspace, action, target and HTTP status. Destructive requests that failed after they may have reached the server are recorded as unconfirmed, and a file that cannot be written gives a warning. Two Stata sessions can write to the same file: while a line is written, a folder with the name of the file and `.lock` stands beside it for a moment. A lock left by a session that crashed is removed after about two seconds. Read-only calls and local paradata analysis do not create this file merely because its path is displayed.

The guards belong to individual actions: many destructive commands require `confirm`; deleting a workspace or all maps uses `iknowthis()`; raw `DELETE` requests require `allowdestructive`; GraphQL queries that change data require `allowmutation`, and deletions also `confirm`. Successful ordinary writes such as approvals are not dry runs. Check [the action reference](Command-Reference.md) for the exact requirements.

## Inspect and reset

```stata
suso config, show
suso doctor, strict
suso config, clear
```

`doctor` checks the local runtime and matching JAR. `ping` checks an authenticated server request. `whoami` shows the account, its role and its workspaces. They answer different questions; a successful `doctor` does not establish connectivity or server permissions.

Source: [configuration and helper implementations](../suso.ado), [Stata help](../suso.sthlp), [Java HTTP transport](../src/org/worldbank/suso/Http.java).
