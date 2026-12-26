#!/usr/bin/env python3
"""tests/run_parallel.ps1 must report every file rightly and stop only its own processes.

Small made-up files run through the runner in a folder with a space, brackets, an apostrophe and an accent.
A little program takes the place of Stata, so neither Stata nor a server is needed (Windows only).
Run: python tests/run_parallel_regression.py
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

RUNNER = Path(__file__).resolve().with_name("run_parallel.ps1")
if os.name != "nt":
    print("PASS: nothing to test, run_parallel.ps1 is for Windows")
    sys.exit()

# It reads run.do as Stata would: the do-file, the audit file, and the return code in the log.
STATA = r'''
import re
text = open("run.do", encoding="utf-8").read()
body = open(re.search(r'do "(.+?)"', text)[1], encoding="utf-8").read()
log = "audit " + re.search(r'global SUSO_AUDIT "(.+?)"', text)[1] + "\nfolder " + re.search(r'cd "(.+?)"', text)[1] + "\n" + body
if "leaves early" not in body:
    log += "\nRUN_PARALLEL_RC=" + ("9" if "error" in body else "0") + "\n"
open("run.log", "w", encoding="utf-8").write(log)
'''
SLOW = r'''
import pathlib, subprocess, sys, time
child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(90)"])
pathlib.Path(__file__).with_name("child.txt").write_text(str(child.pid))
time.sleep(90)
'''


def run(root, logs, files, *options):
    environment = dict(os.environ, PYTHON=sys.executable, STAND_IN=str(root / "stand in.py"))
    done = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(RUNNER), ",".join(map(str, files)),
                           "-Folder", str(root), "-Logs", str(logs), "-Stata", str(root / "stata.cmd"), *options],
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=environment)
    text = done.stdout.decode("utf-8", "replace")
    return done.returncode, re.findall(r"s  (pass|FAIL) (\S+) ", text), text + done.stderr.decode("utf-8", "replace")


def alive(pid):
    return str(pid) in subprocess.run(["tasklist", "/FI", f"PID eq {pid}", "/NH"], stdout=subprocess.PIPE).stdout.decode("ascii", "replace")


# A process of somebody else, with the same program as the slow test: the runner must leave it alone.
other = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(120)"])
try:
    with tempfile.TemporaryDirectory(prefix="suso [1] o'neil \u00e9 ") as folder, tempfile.TemporaryDirectory(prefix="suso logs ") as logs:
        root, logs = Path(folder), Path(logs)
        (root / "stand in.py").write_text(STATA, encoding="utf-8")
        (root / "stata.cmd").write_text(f'@"{sys.executable}" "%STAND_IN%"\n', encoding="utf-8")
        for name in ("a", "b"):
            (root / name).mkdir()
        (root / "a/twin.py").write_text("print('from a')")
        (root / "b/twin.py").write_text("import sys; print('from b'); sys.exit(4)")
        (root / "good.do").write_text("display 1")
        (root / "bad.do").write_text("an error")
        (root / "left.do").write_text("leaves early")
        (root / "script.ps1").write_text("'from powershell'; exit 0")
        (root / "slow.py").write_text(SLOW)

        code, lines, text = run(root, logs, ["a\\twin.py", root / "b/twin.py", root / "good.do", "bad.do", "left.do", "script.p*1"], "-MaxParallel", "3")
        assert sorted(lines) == [("FAIL", "bad.do"), ("FAIL", "left.do"), ("FAIL", "twin.py"), ("pass", "good.do"), ("pass", "script.ps1"), ("pass", "twin.py")], text
        assert code == 3 and "3 of 6 files passed" in text, f"the exit code is the number of failures, not {code}\n{text}"
        for place, wanted in (("00_twin.py/out.txt", "from a"), ("01_twin.py/out.txt", "from b"), ("05_script.ps1/out.txt", "from powershell")):
            assert (logs / place).read_text().strip() == wanted, f"{place} must hold the output of its own file"
        good = (logs / "02_good.do/run.log").read_text(encoding="utf-8").splitlines()
        assert Path(good[0][6:]).parent.samefile(logs / "02_good.do"), "the audit file of a do-file must be in its log folder"
        assert Path(good[1][7:]).samefile(root), "a do-file must start in the package folder"

        code, lines, text = run(root, logs, ["good.do"])
        assert code == 0 and lines == [("pass", "good.do")], text
        for missing in ("none.do", "none_*.do"):
            code, lines, text = run(root, logs, ["good.do", missing])
            assert code != 0 and not lines, f"{missing}: a missing file must stop the run\n{text}"

        code, lines, text = run(root, logs, ["slow.py"], "-Seconds", "3")
        assert code == 1 and lines == [("FAIL", "slow.py")] and "stopped after 3 s" in text, text
        if (root / "child.txt").is_file():
            assert not alive((root / "child.txt").read_text()), "a process that the stopped file had started still runs"
        # Windows PowerShell waits for at most 63 processes at once; more files than that must still all run.
        (root / "many").mkdir()
        for i in range(66):
            (root / f"many/m{i}.py").write_text("import time; time.sleep(4)")
        code, lines, text = run(root, logs, ["many\\*.py"], "-MaxParallel", "66")
        assert code == 0 and len(lines) == 66 and "66 of 66 files passed" in text, text[-600:]
        assert other.poll() is None, "the runner stopped a process that it did not start"
finally:
    other.kill()
print("PASS: results, exit codes, log folders, audit file, missing files and time limit of run_parallel.ps1")
