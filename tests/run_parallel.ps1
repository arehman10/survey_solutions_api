<#
.SYNOPSIS
Runs test files at the same time, waits for all of them and ends with one result line.

.DESCRIPTION
    .\tests\run_parallel.ps1 tests\data_path_smoke.do, tests\section_timing_smoke.do
    .\tests\run_parallel.ps1 tests\*_smoke.do, tests\baseline\*.js -MaxParallel 8

.do runs in Stata, .py in Python, .js in Node, .ps1 in PowerShell. A line is printed the moment a
file ends, and the command returns the moment the last one ends: call it in the foreground and do
not sleep or poll. The output of each file is in -Logs. A do-file fails when it ends with an error
or closes Stata itself (exit, clear STATA); any other file fails when its exit code is not 0. The
exit code is the number of failures.
For a do-file SUSO_AUDIT and the PERSONAL folder of Stata point to -Logs, so that it does not write
to the audit log of the user, also not after -suso config, clear-. A test in another language that
starts Stata must set SUSO_AUDIT itself. Set PYTHON for .py files; the two DOM suites
(demo_dom_regression.js, suite_layout_regression.js) need NODE_PATH as well, see tests/README.md.
#>
param(
    [Parameter(Mandatory, Position = 0)][string[]]$File,
    [string]$Folder,                                   # working folder of every file; default the package root
    [string]$Logs = (Join-Path ([IO.Path]::GetTempPath()) ('suso_run_' + [guid]::NewGuid().ToString('N').Substring(0, 8))),
    [int]$MaxParallel = [math]::Max(2, [int]([Environment]::ProcessorCount / 3)),
    [int]$Seconds = 540,                               # stop a file that runs longer
    [string]$Stata = $env:SUSO_STATA, [string]$Python = $env:PYTHON, [string]$Node = $env:NODE
)
$ErrorActionPreference = 'Stop'
$MaxParallel = [math]::Max(1, [math]::Min($MaxParallel, 63))   # WaitAny below takes no more in Windows PowerShell
if (!$Folder) { $Folder = Split-Path $PSScriptRoot }
$Folder = (Resolve-Path -LiteralPath $Folder).Path
$files = @($File | ForEach-Object { $_ -split ',' } | Where-Object { $_ } | ForEach-Object { if ([IO.Path]::IsPathRooted($_)) { $_ } else { Join-Path ([Management.Automation.WildcardPattern]::Escape($Folder)) $_ } } |
    ForEach-Object { $found = @(if (Test-Path -LiteralPath $_) { Get-Item -LiteralPath $_ } else { Get-Item -Path $_ }); if (!$found) { throw "Not found: $_" }; $found })
if (!$Stata) { $Stata = Get-Item "$env:ProgramFiles\Stata*\Stata*-64.exe" -ErrorAction SilentlyContinue | Select-Object -Last 1 -ExpandProperty FullName }
if (!$Python) { $Python = 'python' }; if (!$Node) { $Node = 'node' }
$Logs = (New-Item -ItemType Directory -Force $Logs).FullName
$clock = [Diagnostics.Stopwatch]::StartNew(); $running = @{}; $failed = 0; $next = 0
try {
    while ($next -lt $files.Count -or $running.Count) {
        while ($next -lt $files.Count -and $running.Count -lt $MaxParallel) {
            $f = $files[$next]; $own = (New-Item -ItemType Directory -Force (Join-Path $Logs ('{0:d2}_{1}' -f $next, $f.Name))).FullName; $next++
            $start = @{WorkingDirectory = [Management.Automation.WildcardPattern]::Escape($Folder); WindowStyle = 'Hidden'; PassThru = $true}
            if ($f.Extension -eq '.do') {
                # a small do-file sets the log and the audit file, then runs the test from the working folder
                [IO.File]::WriteAllText("$own\run.do", "global SUSO_AUDIT `"$own\audit.log`"`r`nsysdir set PERSONAL `"$own`"`r`nquietly cd `"$Folder`"`r`ncapture noisily do `"$($f.FullName)`"`r`ndisplay `"RUN_PARALLEL_RC=`" _rc`r`nexit, clear STATA")   # UTF-8 without a byte order mark
                $start.WorkingDirectory = [Management.Automation.WildcardPattern]::Escape($own)
                $p = Start-Process $Stata -ArgumentList '/e do run.do' @start
            } else {
                $program, $more = switch ($f.Extension) { '.py' { $Python, '' } '.js' { $Node, '' } '.ps1' { 'powershell', '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' } default { throw "No program for $($f.Name)" } }
                $p = Start-Process $program -ArgumentList "$more`"$($f.FullName)`"" -RedirectStandardOutput "$own\out.txt" -RedirectStandardError "$own\err.txt" @start
            }
            $null = $p.Handle                           # keeps the exit code readable
            $running[$p.Id] = @{p = $p; f = $f; own = $own; t = [Diagnostics.Stopwatch]::StartNew()}
        }
        # returns at once when any process ends
        $left = ($running.Values | ForEach-Object { $Seconds * 1000 - $_.t.ElapsedMilliseconds } | Measure-Object -Minimum).Minimum
        $handles = [Threading.WaitHandle[]]@($running.Values | ForEach-Object { $h = New-Object Threading.ManualResetEvent $false; $h.SafeWaitHandle = New-Object Microsoft.Win32.SafeHandles.SafeWaitHandle $_.p.Handle, $false; $h })
        $null = [Threading.WaitHandle]::WaitAny($handles, [int][math]::Max(0, $left))
        foreach ($job in @($running.Values)) {
            $late = $job.t.Elapsed.TotalSeconds -ge $Seconds
            if (!$job.p.HasExited -and !$late) { continue }
            $sec = $job.t.Elapsed.TotalSeconds; $note = ''
            if (!$job.p.HasExited) { cmd /c "taskkill /T /F /PID $($job.p.Id) >nul 2>&1"; $note = "stopped after $Seconds s" }
            elseif ($job.f.Extension -eq '.do') { $log = "$($job.own)\run.log"; if (!(Test-Path -LiteralPath $log) -or [IO.File]::ReadAllText($log) -notmatch '(?m)^RUN_PARALLEL_RC=0\s*$') { $note = "error, see $log" } }
            elseif ($job.p.ExitCode) { $note = "exit code $($job.p.ExitCode), see $($job.own)" }
            if ($note) { $failed++ }
            '{0,6:n1} s  {1} {2} ({3:n1} s) {4}' -f $clock.Elapsed.TotalSeconds, $(if ($note) { 'FAIL' } else { 'pass' }), $job.f.Name, $sec, $note
            $running.Remove($job.p.Id)
        }
    }
} finally { foreach ($job in $running.Values) { if (!$job.p.HasExited) { cmd /c "taskkill /T /F /PID $($job.p.Id) >nul 2>&1" } } }
'{0} of {1} files passed in {2:n1} s. Logs: {3}' -f ($files.Count - $failed), $files.Count, $clock.Elapsed.TotalSeconds, $Logs
exit $failed
