# Notes for coding agents

The times are from the sessions that built versions 1.8.0 and 1.9.0 on one Windows computer:
8,000 tool calls, 39 hours of waiting added up over all agents.

## One shell call at a time
Shell calls sent together run one after another. A short read sent beside a two-minute test waits two
minutes. This took about 260 minutes.

- Put work that can run side by side in one call, for example with `tests/run_parallel.ps1`.
- Do not send a read or a search beside a long shell call. Use the file tools for it.

## Reading and searching
`suso.ado` has 23,600 lines. Read it by line range and search it with the file tools of the agent.
Such a call took 0.1 s. The same step through PowerShell took 1.7 s, because each call starts a new
process. When a shell is needed, put several searches in one call.

| Slow | Fast |
|---|---|
| `Get-Content suso.ado \| Where-Object { $_ -match 'x' }` (0.43 s) | `Select-String -Path suso.ado -Pattern 'x'` (0.01 s) |
| `$l = Get-Content suso.ado; $l[8000..8030]` (0.17 s) | `[IO.File]::ReadAllLines("$PWD\suso.ado")[8000..8030]` (0.01 s) |
| `[regex]::Matches($t, '(?i).{0,200}(x).{0,200}')` (5.5 s) | find `(?i)x`, then `$t.Substring(...)` around each hit (0.02 s) |

## Running tests
- `python tests/run_offline.py` runs the JavaScript suites and needs only Node.js. With `--dom` it also runs
  the page tests: first `npm install --prefix tests`, then set `NODE_PATH` to the full path of
  `tests/node_modules` and, on Windows, `PYTHON` to the Python program.
- `powershell -ExecutionPolicy Bypass -File tests\run_parallel.ps1 "tests\*_smoke.do"` runs the Stata tests,
  several at a time.
- Both commands return when the last file ends, so run them in the foreground with a long enough time
  limit. Waiting with `Start-Sleep` for a background job went on for up to 193 s after the job was done.
- While you work, run the files that the change touches. Run everything once at the end.
- Set `global SUSO_AUDIT` to a file of the test before the first `suso` command, so that a test does not
  write to the audit log of the user. `run_parallel.ps1` does this.
