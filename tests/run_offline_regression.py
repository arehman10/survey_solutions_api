#!/usr/bin/env python3
"""tests/run_offline.py runs its suites at the same time; order, output and exit code must stay.

The test makes a small package with six tiny suites in a temporary folder and runs a copy of
run_offline.py there. Run: python tests/run_offline_regression.py   (needs Node.js, no Stata)
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

RUNNER = Path(__file__).resolve().with_name("run_offline.py")
# Two suites end well only if both run at the same time: each waits for the other (20 s is a limit, not a goal).
MEET = """const fs=require('fs'),end=Date.now()+20000;fs.writeFileSync(__dirname+'/ME.started','');
(function look(){if(fs.existsSync(__dirname+'/OTHER.started'))console.log('x'.repeat(300000)+' ME saw OTHER');
else if(Date.now()<end)setTimeout(look,20);else{console.log('ME ran alone');process.exitCode=1;}})();"""
FILES = {
    "suso.ado": "* made up\n",
    "tests/baseline/a_first.js": MEET.replace("ME", "first").replace("OTHER", "second"),
    "tests/baseline/b_second.js": MEET.replace("ME", "second").replace("OTHER", "first"),
    "tests/c_fails_regression.js": "console.log('third \\u00e9');console.error('reason of third');process.exitCode=3;",
    "tests/d_source_regression.js": "console.log('source '+require('path').basename(process.argv[2]));",
    "tests/demo_dom_regression.js": "console.log('dom '+require('path').basename(process.argv[2]));",
    "tests/suite_layout_regression.js": "console.log(require('fs').readFileSync(process.argv[2]+'/page.html','utf8'));",
    # The page comes late, so the layout suite must wait for it.
    "tools/render_demo.py": "import sys,time,pathlib\ntime.sleep(1)\npathlib.Path(sys.argv[sys.argv.index('--out')+1],'page.html').write_text('page ready')\n",
}
WANTED = [("a_first.js", "x" * 300000 + " first saw second"), ("b_second.js", "x" * 300000 + " second saw first"), ("c_fails_regression.js", "third \u00e9"),
          ("d_source_regression.js", "source suso.ado"), ("demo_dom_regression.js", "dom suso.ado"), ("suite_layout_regression.js", "page ready")]


def run(root, *options):
    done = subprocess.run([sys.executable, str(root / "tests" / "run_offline.py"), *options], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    out = done.stdout.decode("utf-8").replace("\r\n", "\n")
    parts = re.split(r"\nRUN (.+)\n", out.split("\nFAIL: ")[0].split("\nPASS: ")[0])[1:]
    return done.returncode, [(re.split(r"[\\/]", n)[-1], text.strip()) for n, text in zip(parts[::2], parts[1::2])], out, done.stderr.decode("utf-8")


def same(got, want, case):
    assert [n for n, _ in got] == [n for n, _ in want], f"{case}: order is {[n for n, _ in got]}"
    for (name, text), (_, right) in zip(got, want):
        assert text == right, f"{case}: {name} printed {text[-80:]!r}, not {right[-80:]!r}"


with tempfile.TemporaryDirectory(prefix="suso runner ") as folder:  # the space in the name is on purpose
    root = Path(folder).resolve()
    for name, text in FILES.items():
        (root / name).parent.mkdir(parents=True, exist_ok=True)
        (root / name).write_text(text, encoding="utf-8")
    shutil.copy(RUNNER, root / "tests" / "run_offline.py")

    code, got, out, err = run(root, "--dom", "--jobs", "8")
    same(got, WANTED, "--dom")
    assert code == 1 and "\nFAIL: c_fails_regression.js\n" in out, "a failing suite must be named and give exit code 1"
    assert err.count("reason of third") == 1, "the error text of a suite is missing"

    code, got, out, err = run(root, "--dom", "--jobs", "1")  # the two files of the first run are still there
    same(got, WANTED, "--jobs 1")
    assert code == 1, "--jobs 1: a failing suite must give exit code 1"

    (root / "tests/c_fails_regression.js").unlink()
    want = [w for w in WANTED if not w[0].startswith("c_")]
    code, got, out, err = run(root, "--jobs", "0")
    same(got, want[:3], "without --dom")
    assert code == 0 and "PASS: 3 offline JavaScript suites" in out and not err, "good suites must give exit code 0"

    (root / "tools/render_demo.py").write_text("raise SystemExit('no page')\n")
    code, got, out, err = run(root, "--dom")
    assert code != 0 and "PASS" not in out, "a failed page render must not pass"
print("PASS: suites run side by side; order, output, errors and exit codes are right")
