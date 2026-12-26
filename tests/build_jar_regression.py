#!/usr/bin/env python3
"""build.bat must make the released suso.jar from src/, and must stop with code 1 on an error.

It builds in a temporary copy whose folder name has spaces. It uses the Java that comes with
Stata; without Windows or Stata's Java nothing is tested. No Stata run, no server.
Run: python tests/build_jar_regression.py
"""
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import check_release  # noqa: E402

java, sfi = check_release.find_java("")
if os.name != "nt" or not java:
    print("PASS: nothing to test, no Windows or no Java of Stata here")
    sys.exit()


def build(root):
    done = subprocess.run(["cmd", "/c", "call", str(root / "build.bat"), sfi], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return done.returncode, done.stdout.decode("utf-8", "replace")


def entries(jar):
    with zipfile.ZipFile(jar) as z:
        assert z.testzip() is None, f"{jar} is damaged"
        return [(i.filename, i.date_time) for i in z.infolist()]


with tempfile.TemporaryDirectory(prefix="suso build ") as folder:
    root = Path(folder).resolve() / "a package"
    (root / "tools").mkdir(parents=True)
    shutil.copy(ROOT / "build.bat", root)
    shutil.copy(ROOT / "tools" / "BuildJar.java", root / "tools")
    shutil.copytree(ROOT / "src", root / "src")

    code, text = build(root)
    built = root / "dist" / "suso.jar"
    assert code == 0 and built.is_file(), f"build.bat ended with code {code}\n{text}"
    assert entries(built) == entries(ROOT / "suso.jar"), "names, order or dates in the new JAR differ from suso.jar"
    # Byte for byte where the compiler is the same, otherwise the same code in every class.
    if built.read_bytes() != (ROOT / "suso.jar").read_bytes():
        shutil.copy(ROOT / "suso.jar", root)
        problems = check_release.jar_from_sources(root, java, sfi)
        assert not problems, "\n".join(problems)

    # An error in the packing tool, then an error in a source: code 1, a message, and no JAR.
    for broken in (root / "tools" / "BuildJar.java", root / "src/org/worldbank/suso/Json.java"):
        shutil.rmtree(root / "dist")
        good = broken.read_bytes()
        broken.write_bytes(good + b"\nclass {\n")
        code, text = build(root)
        broken.write_bytes(good)
        assert code == 1 and not built.exists(), f"an error in {broken.name} gave code {code}, JAR written: {built.exists()}"
        assert broken.name in text and "Built " not in text, f"the message does not name {broken.name}:\n{text}"

    # tools/check_release.py must find a change in a source, and nothing in the released package.
    assert check_release.jar_from_sources(ROOT, java, sfi) == [], "check_release.py: suso.jar is not made by src/"
    shutil.copy(ROOT / "suso.jar", root)
    json = (ROOT / "src/org/worldbank/suso/Json.java").read_text(encoding="utf-8")
    end = json.rindex("}")
    broken.write_text(json[:end] + "static int added(int a) { return a + 7; }\n}\n", encoding="utf-8")
    problems = check_release.jar_from_sources(root, java, sfi)
    assert problems and all("Json" in p for p in problems), f"check_release.py: a changed Json.java gave {problems}"
print("PASS: build.bat gives the released JAR, also in a folder with spaces, and stops on errors; check_release.py sees a changed source")
