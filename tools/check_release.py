#!/usr/bin/env python3
"""Check that a suso package is consistent before it is released.

    python tools/check_release.py
    python tools/check_release.py --zip release/suso_v1.9.0.zip

Checks: one version and build in the ADO header, about, doctor, version, help, package file,
readme files and manifest; install/ equal to the package root; checksums; and the JAR built
from the sources in src/ (compiled again and compared class by class).  With --zip the
finished archive is compared with its manifest and scanned for private details.
Nothing is changed.  Exit code 1 means at least one check failed.
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import release_safety  # noqa: E402

DISTRIBUTED = ("suso.ado", "suso.sthlp", "suso.jar", "suso.pkg", "stata.toc", "LICENSE")
QUICK = ["-XX:TieredStopAtLevel=1"]  # a short run ends before the slower compiler of Java pays off
JAVAC = [*QUICK, "-m", "jdk.compiler/com.sun.tools.javac.Main"]
JAVAP = [*QUICK, "-m", "jdk.jdeps/com.sun.tools.javap.Main"]


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


class Check:
    def __init__(self) -> None:
        self.failures = 0

    def __call__(self, name: str, problems: list[str] | str | None = None) -> None:
        problems = [problems] if isinstance(problems, str) else list(problems or [])
        self.failures += bool(problems)
        print(("FAIL " if problems else "PASS ") + name)
        for text in problems[:12]:
            print("     " + text)
        if len(problems) > 12:
            print(f"     ... and {len(problems) - 12} more")


def stata_ado_version(ado: str) -> tuple[str, str, str]:
    head = re.match(r"\*! suso v(\d+\.\d+\.\d+) build (\S+)", ado)
    backend = re.search(r'return local expected_backend "([^"]+)"', ado)
    if not head or not backend:
        raise SystemExit("suso.ado has no version header or no expected backend.")
    return head[1], head[2], backend[1]


def ado_versions(ado: str, version: str, build: str, backend: str) -> list[str]:
    """Every version the running command shows or stores; version notes in comments are history."""
    tag, bad = build.split("-")[-1], []
    wanted = {"return local version": rf'return local version "{re.escape(version)}"',
              "return local build": rf'return local build "{re.escape(build)}"',
              "return local ado_build": rf'return local ado_build "{re.escape(version)}-{re.escape(tag)}"',
              "about": rf"suso  v{re.escape(version)} \(build {re.escape(build)}\)",
              "backend comparison in doctor": rf'"\$SUSO_JARBUILD"!="{re.escape(backend)}"'}
    for name, pattern in wanted.items():
        if not re.search(pattern, ado):
            bad.append(f"{name}: expected {version} / {build} / {backend}")
    for number, line in enumerate(ado.split("\n"), 1):
        if line.lstrip().startswith(("*", "//")) or re.search(r'"\s*(?:/\*|//)', line):
            continue
        for found in re.findall(r"\b(\d+\.\d+\.\d+)-[A-Z][A-Z0-9]+\b", line) + re.findall(r"suso v(\d+\.\d+\.\d+)", line) \
                + re.findall(r"same v(\d+\.\d+\.\d+) package", line):
            if found != version:
                bad.append(f"line {number} shows {found}")
    return bad


def versions(repo: Path, check: Check) -> tuple[str, str, str]:
    ado = (repo / "suso.ado").read_text(encoding="utf-8")
    version, build, backend = stata_ado_version(ado)
    tag, day = build.split("-")[-1], build[:10].replace("-", "")
    check(f"suso.ado shows {version}, {build} and backend {backend} everywhere", ado_versions(ado, version, build, backend))

    source = repo / "src/org/worldbank/suso"
    bad = []
    found = re.search(r'BACKEND_BUILD = "([^"]+)"', (source / "Stata.java").read_text(encoding="utf-8"))
    if not found or found[1] != backend:
        bad.append(f"Stata.java has {found[1] if found else 'no BACKEND_BUILD'}, the ADO expects {backend}")
    number = re.match(r"[\d.]+", backend)[0]
    for file in sorted(source.glob("*.java")):
        for agent in sorted(set(re.findall(r'"suso-stata/(\d+\.\d+\.\d+)"', file.read_text(encoding="utf-8")))):
            if agent != number:
                bad.append(f"{file.name} sends User-Agent suso-stata/{agent}, not {number}")
    with zipfile.ZipFile(repo / "suso.jar") as jar:
        if backend.encode() not in jar.read("org/worldbank/suso/Stata.class"):
            bad.append(f"suso.jar was not built with backend {backend}")
    check("Java sources and suso.jar carry the backend version", bad)

    help_text = (repo / "suso.sthlp").read_text(encoding="utf-8")
    check("suso.sthlp shows no other version", [f"help shows {v}" for v in sorted(set(re.findall(r"\bsuso v(\d+\.\d+\.\d+)|^\*! version (\d+\.\d+\.\d+)", help_text, re.M)))
                                                 if version not in v])
    package, bad = (repo / "suso.pkg").read_text(encoding="utf-8"), []
    if f"Build: {build} (v{version}; Java backend {backend})" not in package:
        line = next((x for x in package.splitlines() if "Build:" in x), "no Build line")
        bad.append(f"has '{line.strip()}', expected 'd Build: {build} (v{version}; Java backend {backend}).'")
    if f"d Distribution-Date: {day}" not in package:
        bad.append(f"Distribution-Date is not {day}")
    check("suso.pkg", bad)
    bad = []
    for name, pattern in (("README.md", r"\bv(\d+\.\d+\.\d+)"), ("wiki/Home.md", r"\bv(\d+\.\d+\.\d+)"),
                          ("CHANGELOG_LOCAL.md", r"^#+ .*?\bv(\d+\.\d+\.\d+)")):
        path = repo / name
        first = re.search(pattern, path.read_text(encoding="utf-8"), re.M) if path.is_file() else None
        if not path.is_file():
            bad.append(f"{name} is missing")
        elif not first or first[1] != version:
            bad.append(f"{name} names {first[1] if first else 'no version'} first")
    check("readme, wiki and changelog name the current version first", bad)
    return version, build, backend


def install_equal(repo: Path) -> list[str]:
    bad = []
    for name in DISTRIBUTED:
        copy = repo / "install" / name
        if not copy.is_file():
            bad.append(f"install/{name} is missing")
        elif copy.read_bytes() != (repo / name).read_bytes():
            bad.append(f"install/{name} differs from {name}")
    return bad


def checksums(repo: Path, version: str, build: str) -> list[str]:
    """The files that tools/package_release.py writes."""
    bad, jar = [], (repo / "suso.jar").read_bytes()
    listed = (repo / "suso.jar.sha256").read_text(encoding="ascii").split()[:1] if (repo / "suso.jar.sha256").is_file() else []
    if listed != [sha(jar)]:
        bad.append("suso.jar.sha256 is not the checksum of suso.jar")
    copy = repo / "suso_jar_base64.txt"
    if copy.is_file() and base64.b64decode(copy.read_text(encoding="ascii")) != jar:
        bad.append("suso_jar_base64.txt is not suso.jar")
    submission = repo / "ssc_submission.zip"
    if submission.is_file():
        with zipfile.ZipFile(submission) as z:
            for name in z.namelist():
                if not (repo / name).is_file() or z.read(name) != (repo / name).read_bytes():
                    bad.append(f"ssc_submission.zip has another {name}")
    manifest = repo / "release-manifest.json"
    if not manifest.is_file():
        return bad + ["release-manifest.json is missing"]
    data = json.loads(manifest.read_text(encoding="utf-8"))
    if (data.get("version"), data.get("build")) != (version, build):
        bad.append(f"release-manifest.json is for {data.get('version')} {data.get('build')}")
    for name, digest in data["files"].items():
        path = repo / name
        if name.startswith("build/"):
            continue  # test results are cleaned while packing and can be deleted afterwards
        if not path.is_file():
            bad.append(f"{name} is in the manifest but not in the package")
        elif sha(path.read_bytes()) != digest:
            bad.append(f"{name} changed after the manifest was written")
    return bad


def find_java(stata: str) -> tuple[str, str]:
    """Java with a compiler, and Stata's sfi-api.jar, from Stata's own folder unless given."""
    homes = [Path(stata).parent] if stata else []
    if os.environ.get("SUSO_STATA"):
        homes.append(Path(os.environ["SUSO_STATA"]).parent)
    homes += sorted(Path(os.environ.get("ProgramFiles", "C:/Program Files")).glob("Stata*"), reverse=True)
    for home in homes:
        api = next(iter(sorted(home.glob("utilities/jar/sfi-api.jar"))), None)
        java = next((p for pattern in ("utilities/java/*/*/bin/java.exe", "utilities/java/*/*/bin/java") for p in sorted(home.glob(pattern))), None)
        if api and java:
            return str(java), str(api)
    return "", ""


def jar_from_sources(repo: Path, java: str, sfi: str) -> list[str]:
    if not java or not sfi:
        return ["no Java compiler or sfi-api.jar found; give --stata, or --java and --sfi"]
    with tempfile.TemporaryDirectory(prefix="suso_jar_") as folder:
        out = Path(folder)
        sources = sorted(str(p) for p in (repo / "src/org/worldbank/suso").glob("*.java"))
        run = subprocess.run([java, *JAVAC, "--release", "11", "-nowarn", "-cp", sfi, "-d", str(out), *sources], capture_output=True, text=True)
        if run.returncode:
            return ["the sources do not compile"] + (run.stdout + run.stderr).strip().splitlines()[:6]
        built = {p.relative_to(out).as_posix(): p.read_bytes() for p in out.rglob("*.class")}
        with zipfile.ZipFile(repo / "suso.jar") as z:
            packed = {n: z.read(n) for n in z.namelist() if n.endswith(".class")}
        bad = [f"{n} is not made by the sources" for n in sorted(packed.keys() - built.keys())]
        bad += [f"{n} is missing from suso.jar" for n in sorted(built.keys() - packed.keys())]
        differ = sorted(n for n in packed.keys() & built.keys() if packed[n] != built[n])
        if differ:  # another compiler version can write equal code in other bytes
            old = out / "packed"
            for name in differ:
                (old / name).parent.mkdir(parents=True, exist_ok=True)
                (old / name).write_bytes(packed[name])

            def code(root: Path, name: str) -> str:
                text = subprocess.run([java, *JAVAP, "-c", "-p", "-constants", str(root / name)], capture_output=True, text=True).stdout
                return re.sub(r"#\d+(?:, *\d+)?", "#", text)

            bad += [f"{n} differs from the class the sources give" for n in differ if code(old, n) != code(out, n)]
        return bad


def archive(path: Path, version: str, allowed: set[str]) -> list[str]:
    bad = []
    with zipfile.ZipFile(path) as z:
        if z.testzip():
            return ["the archive is damaged"]
        names = set(z.namelist())
        manifest = json.loads(z.read("release-manifest.json"))
        if manifest["version"] != version:
            bad.append(f"the archive is version {manifest['version']}")
        for name in sorted(names - set(manifest["files"]) - {"release-manifest.json"}):
            bad.append(f"{name} is not in the manifest")
        for name, digest in manifest["files"].items():
            if name not in names or sha(z.read(name)) != digest:
                bad.append(f"{name} does not match the manifest")
        for name in DISTRIBUTED:
            if f"install/{name}" not in names or z.read(name) != z.read(f"install/{name}"):
                bad.append(f"install/{name} differs from {name}")
    found = release_safety.scan_path(path, allowed)
    return bad + release_safety.report(found, 10).splitlines()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--stata", default="", help="Stata program; its Java compiler and sfi-api.jar are used")
    parser.add_argument("--java", default="", help="java of a JDK 11 or newer")
    parser.add_argument("--sfi", default="", help="Stata's sfi-api.jar")
    parser.add_argument("--zip", type=Path, help="finished archive to check as well")
    parser.add_argument("--allow-host", action="append", default=[], help="a server address that may be shown")
    args = parser.parse_args()
    repo, check = args.repo.resolve(), Check()
    version, build, _ = versions(repo, check)
    check("install/ equals the package root", install_equal(repo))
    check("checksums and manifest (written by tools/package_release.py)", checksums(repo, version, build))
    java, sfi = find_java(args.stata)
    check("suso.jar is built from src/", jar_from_sources(repo, args.java or java, args.sfi or sfi))
    if args.zip:
        check(f"{args.zip.name}: manifest and private details", archive(args.zip, version, {h.lower() for h in args.allow_host}))
    print(f"RELEASE_CHECK: failures={check.failures}")
    return int(check.failures > 0)


if __name__ == "__main__":
    sys.exit(main())
