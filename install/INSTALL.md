# Installing the `suso` Stata package

`suso` is a Stata client for the Survey Solutions (SuSo) REST API. This folder holds everything that is needed
to install version 1.9.0. `net install` puts three files on your computer:

| File         | Purpose                                  |
|--------------|------------------------------------------|
| `suso.ado`   | the Stata command                        |
| `suso.sthlp` | help file (`help suso`)                  |
| `suso.jar`   | dependency-free Java backend (HTTP calls)|

**Version 1.9.0 has not been tested on a real server or with a real export.** All tests used made-up data and a mock server.

The other files stay here: `suso.pkg` and `stata.toc` tell `net install` what to copy, `LICENSE` holds the
license, and this file is the installation guide.

You need Stata 17 or newer, which brings its own Java, or Stata 16 with a JDK 11 or newer (`java set home "<its
folder>"`). In Stata 14.2 and 15 only paradata commands on a `.tab` file work, without `qx()`. `suso doctor` shows
which Java is used.

## Install

From GitHub:

```stata
discard
net install suso, from("https://raw.githubusercontent.com/arehman10/survey_solutions_api/main/install") replace
```

From a copy of this folder on your computer:

```stata
discard
net install suso, from("C:/path/to/survey_solutions_api/install") replace
```

On Windows use forward slashes in `from()`. `discard` makes Stata let go of a `suso.jar` that it has used; Windows does
not replace a file that is in use. If `net install` still says that `suso.jar` already exists, close Stata, open it and
install before any other suso command.

## Check the installation

```stata
which suso
help suso
suso doctor, strict
```

`suso doctor, strict` should show `ado code build : 1.9.0-VERSIONS` and `backend build : 1.8.0`, and end
without an error. The line `running from` shows which `suso.jar` Stata really uses. If the two files do not
belong together, every command that needs Java stops with r(459) and nothing is sent to the server.

## Try it without installing

Start a new Stata session in the package folder:

```stata
adopath ++ "./install"
which suso
suso doctor, strict
```

`../examples/README.md` describes an example with made-up interviews.

## If Stata finds the wrong files

- `which suso, all` lists every copy of `suso.ado` on the adopath. Remove or rename old ones.
- A `suso.jar` on the adopath is used before the file named in `suso config , jar()`. Use `jar()` only when there is
  no `suso.jar` next to `suso.ado`, and give the full path. After changing it, restart Stata.
- To install by hand, put `suso.ado`, `suso.sthlp` and `suso.jar` together in the `s` subfolder of your `PLUS` folder
  (`display c(sysdir_plus)`), or in your `PERSONAL` folder. First delete an older `suso.jar` that `net install` left in
  the `jar` subfolder of `PLUS`. `suso doctor` lists every copy when there is more than one.

## Update and uninstall

To update, type `discard` and run the same `net install` command with `replace`. To remove the package:

```stata
ado uninstall suso
```

If Stata says that more than one package matches, type `ado dir` and then `ado uninstall [#]` for each number.

After an update, make old HTML reports again; existing pages do not change. The v1.8.0 part of
the changelog (`../CHANGELOG_LOCAL.md`) starts with the results, lists and priorities that differ from earlier versions, and says
who is affected.

## First use

```stata
suso config , server("https://<your-server>") workspace(<workspace>) user(<api-user>)
suso login
suso ping
suso whoami
```

`suso login` asks for the password without showing it. A batch run cannot ask: set the environment variable
`SUSO_PASSWORD` before Stata starts, otherwise the first request stops with r(198). Use a dedicated **API user**, not a headquarters or
administrator account.
