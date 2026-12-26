#!/usr/bin/env python3
"""Find or remove private details in files that are kept or released.

    python tools/release_safety.py scan suso_v1.9.0.zip
    python tools/release_safety.py scan . --allow-host survey.example-institute.org
    python tools/release_safety.py redact build/qa_all

scan looks for Stata licence lines and serial numbers, user names in paths, credentials and
server addresses.  It opens ZIP and JAR files inside a ZIP and the Base64 copy of the JAR.
Exit code 1 means something was found.  Values are never printed in full.

redact rewrites text results below the given folders: licence lines and the names of user
folders are replaced.  Credentials and server addresses are not redacted; they must be
removed at their source.
"""
from __future__ import annotations

import argparse
import base64
import io
import re
import sys
import zipfile
import zlib
from pathlib import Path

GONE = "<removed>"
WRAP = r"(?:\r?\n> )?"  # Stata breaks long log lines this way
TEXT = {".log", ".smcl", ".txt", ".json", ".csv", ".tsv", ".tab", ".html", ".md", ".do", ".xml", ".trk"}

# Licence lines as Stata prints them at the start of a batch log.
LICENCE = re.compile(r"^[ \t]*(Stata license|Serial number|Licensed to):[ \t]+(?!<)(\S[^\r\n]*)", re.M)
SERIAL = re.compile(r"^[ \t]*Serial number:[ \t]+(\d{6,})", re.M)
BANNER = re.compile(r"^([ \t]*Licensed to:)[^\r\n]*(?:\r?\n[ \t]{10,}[^\r\n]*)*", re.M)

# A drive with \Users\, also with doubled, forward or encoded separators; /Users/ and /home/.
SEP = r"(?:\\{1,4}|/{1,2}|%5C|%2F)"
USER = re.compile(rf"(?:[A-Za-z](?::|%3A){SEP}(?:Users|Documents and Settings){SEP}|(?<![\w./:-])/(?:Users|home)/)"
                  r"([^\\/\"'<>|:*?\r\n\t$%{}()\[\]`,; ]+)", re.I)
NOBODY = {"", "public", "default", "user", "username", "name", "you", "yourname", "me", "shared", "all"}

KEY = re.compile(r"-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY-----\s+[A-Za-z0-9+/=]{40}")
BASIC = re.compile(r"\bBasic\s+([A-Za-z0-9+/]{8,}={0,2})")
TOKEN = re.compile(r"\beyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}|\b(?:ghp|gho|github_pat|sk|xox[bp])[_-][A-Za-z0-9_-]{20,}")
USERINFO = re.compile(r"https?://([^\s/:@\"'<>]+):([^\s/@\"'<>]+)@", re.I)
SECRET = re.compile(r"\b(?:password|passw|pwd|token|apipassword|exportpw|proxypass|unzipw)\(\s*\"([^\"\r\n]+)\"\s*\)", re.I)
HOST = re.compile(r"\bhttps?:(?:\\{0,4}/){2}([A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9])", re.I)

# Hosts that anyone may see: documentation, standards, package sites, reserved test names.
PUBLIC = {"github.com", "raw.githubusercontent.com", "api.github.com", "mysurvey.solutions", "docs.mysurvey.solutions",
          "demo.mysurvey.solutions", "support.mysurvey.solutions", "forum.mysurvey.solutions", "designer.mysurvey.solutions",
          "www.w3.org", "www.stata.com", "stata.com", "fmwww.bc.edu", "docs.oracle.com", "docs.python.org", "nodejs.org",
          "registry.npmjs.org", "opencollective.com", "tidelift.com", "www.patreon.com", "playwright.dev", "sites.google.com",
          "www.worldbank.org", "opensource.org", "www.gnu.org", "www.apache.org", "schemas.openxmlformats.org",
          "ns.adobe.com", "purl.org", "json-schema.org", "developer.mozilla.org", "en.wikipedia.org", "doi.org", "repec.org"}
RESERVED = re.compile(r"(?:^|\.)(?:example\.(?:com|org|net)|example|invalid|test|localhost|local)$|^127\.|^0\.0\.0\.0$|^10\.0\.0\.1$", re.I)
SYNTHETIC = re.compile(r"[<$`{}@]|\.\.\.|test|qa|pw|demo|example|sample|synthetic|dummy|fake|secret|password|placeholder|your|wrong|x{3}|\*{2}", re.I)


# A pattern is tried only where one of its literals stands: on suso.ado this is 3 to 80 times
# faster than a search of the whole file.  Same matches, same order.  A new alternative in a
# pattern needs its literal here; tests/release_safety_regression.py checks this.
NAMES = ("users", "documents and settings", "/home/")
SECRETS = ("passw", "pwd(", "token(", "apipassword(", "exportpw(", "proxypass(", "unzipw(")
TOKENS = ("ghp", "gho", "github_pat", "sk_", "sk-", "xox", "eyJ")


def fold(text: str) -> str:
    """Small letters at the same positions, for patterns that ignore case (re.I also takes these four letters)."""
    if not text.isascii():
        for letter, plain in (("\u0130", "i"), ("\u0131", "i"), ("\u017f", "s"), ("\u212a", "k")):
            text = text.replace(letter, plain)
    return text.lower()


def places(text: str, literals: tuple) -> list[int]:
    found = []
    for literal in literals:
        at = text.find(literal)
        while at >= 0:
            found.append(at)
            at = text.find(literal, at + 1)
    return sorted(found)


def matches(pattern: re.Pattern, text: str, literals: tuple, small: str | None = None):
    """pattern.finditer(text) for a pattern whose every match begins with one of the literals."""
    end = 0
    for at in places(text if small is None else small, literals):
        m = pattern.match(text, at) if at >= end else None
        if m:
            end = m.end()
            yield m


def in_lines(pattern: re.Pattern, text: str, literals: tuple, small: str):
    """pattern.finditer(text) for a pattern that stays in one line and holds one of the literals."""
    end = 0
    for at in places(small, literals):
        if at >= end:
            stop = text.find("\n", at)
            stop = len(text) if stop < 0 else stop
            yield from pattern.finditer(text, text.rfind("\n", 0, at) + 1, stop)
            end = stop


def licence_lines(pattern: re.Pattern, text: str) -> list:
    return list(pattern.finditer(text)) if any(x in text for x in ("Stata license:", "Serial number:", "Licensed to:")) else []


class Finding(tuple):
    """(kind, place, hint)"""

    def __new__(cls, kind: str, place: str, hint: str):
        return super().__new__(cls, (kind, place, hint))


def mask(value: str) -> str:
    return value[:2] + "***" if len(value) > 3 else "***"


def is_public(host: str, allowed: set[str]) -> bool:
    host = host.lower().rstrip(".")
    return "." not in host or host in PUBLIC or host in allowed or bool(RESERVED.search(host))


def scan_text(place: str, text: str, allowed: set[str] = frozenset(), code: bool = False) -> list[Finding]:
    """Findings in one text.  code=True: test code, where made-up passwords are normal."""
    found = []

    def add(kind: str, position: int, hint: str) -> None:
        found.append(Finding(kind, f"{place}:{text.count(chr(10), 0, position) + 1}", hint))

    small = fold(text)
    for m in licence_lines(LICENCE, text):
        add("licence line", m.start(), m[1])
    joined = unwrap(text) if "\n> " in text else text
    for m in in_lines(USER, joined, NAMES, small if joined is text else unwrap(small)):
        if m[1].lower().rstrip(".") not in NOBODY:
            found.append(Finding("user name in a path", place if joined is not text else f"{place}:{text.count(chr(10), 0, m.start()) + 1}", mask(m[1])))
    for m in matches(KEY, text, ("-----BEGIN ",)):
        add("private key", m.start(), "PEM block")
    for m in matches(TOKEN, text, TOKENS):
        add("token", m.start(), mask(m[0]))
    for m in matches(BASIC, text, ("Basic",)):
        try:
            pair = base64.b64decode(m[1] + "=" * (-len(m[1]) % 4)).decode("utf-8")
        except (ValueError, UnicodeDecodeError):
            continue
        if ":" in pair and not SYNTHETIC.search(pair) and not code:
            add("credentials", m.start(), "Basic authorization")
    for m in matches(USERINFO, text, ("http",), small):
        if not (SYNTHETIC.search(m[2]) or SYNTHETIC.search(m[1])) and not code:
            add("credentials", m.start(), "name and password in an address")
    if not code:
        for m in matches(SECRET, text, SECRETS, small):
            if re.search("[A-Za-z0-9]{3}", m[1]) and not SYNTHETIC.search(m[1]):
                add("credentials", m.start(1), mask(m[1]))
    for m in matches(HOST, text, ("http",), small):
        if not is_public(m[1], allowed):
            add("server address", m.start(1), mask(m[1]))
    return found


def unwrap(text: str) -> str:
    r"""Join the lines that Stata broke: the same as re.sub(r"\r?\n> ", "", text)."""
    *parts, last = text.split("\n> ")
    return "".join(p[:-1] if p.endswith("\r") else p for p in parts) + last


def decode(data: bytes) -> str:
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return data.decode("utf-16", "replace")
    return data.decode("utf-8", "replace")


def members(place: str, data: bytes, depth: int = 0):
    """The file itself and, for containers, everything inside: (place, bytes, readable)."""
    if data[:4] in (b"PK\x03\x04", b"PK\x05\x06") and depth < 4:
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                yield place + "!names", "\n".join(z.namelist()).encode(), True
                for info in z.infolist():
                    if info.is_dir():
                        continue
                    try:
                        inner = z.read(info)
                    except (RuntimeError, zipfile.BadZipFile, NotImplementedError, zlib.error, EOFError):
                        continue  # encrypted or deliberately damaged test archive
                    yield from members(f"{place}!{info.filename}", inner, depth + 1)
            return
        except zipfile.BadZipFile:
            pass
    if place.endswith("suso_jar_base64.txt"):
        yield from members(place + "!jar", base64.b64decode(data), depth + 1)
        return
    if data[:5] == b"%PDF-":
        parts = [data]
        for m in re.finditer(rb"stream\r?\n(.*?)endstream", data, re.S):
            try:
                parts.append(zlib.decompressobj().decompress(m[1]))
            except zlib.error:
                pass
        data = b"\n".join(parts)
    yield place, data, b"\0" not in data[:4096]


def is_code(place: str) -> bool:
    parts = place.replace("\\", "/").replace("!", "/").split("/")
    return any(p in ("tests", "tools", "build") for p in parts[:-1])


def scan_entries(entries, allowed: set[str] = frozenset()) -> list[Finding]:
    """Scan (name, bytes) pairs.  A serial number seen in one file is searched in all."""
    found, serials, kept, clean = [], set(), [], set()
    for name, data in entries:
        for place, raw, _ in members(name, data):
            kept.append((place, raw))
            if (raw, is_code(place)) in clean:
                continue  # the same file again, such as install/suso.ado: nothing was found in it
            text = decode(raw)
            serials |= {m[1] for m in licence_lines(SERIAL, text)}
            here = scan_text(place, text, allowed, is_code(place))
            found += here
            if not here:
                clean.add((raw, is_code(place)))
    for serial in serials:
        found += [Finding("serial number", place, mask(serial)) for place, raw in kept
                  if serial.encode() in raw or serial.encode("utf-16-le") in raw]
    return found


def scan_path(path: Path, allowed: set[str] = frozenset(), skip: tuple = ("node_modules", ".git", "__pycache__")) -> list[Finding]:
    path = path.resolve()
    # Names count from the package folder, so tests keep their made-up passwords when one folder is scanned.
    root = next((d for d in (path, *path.parents) if (d / "suso.ado").is_file()), path.parent if path.is_file() else path)
    files = [path] if path.is_file() else (p for p in sorted(path.rglob("*")) if p.is_file() and not set(p.relative_to(path).parts) & set(skip))
    return scan_entries(((p.relative_to(root).as_posix(), p.read_bytes()) for p in files), allowed)


def redact_text(text: str) -> str:
    """Remove licence lines and the names of user folders; keep everything else."""
    serials = set(SERIAL.findall(text))
    text = BANNER.sub(rf"\1 {GONE}", text)
    text = LICENCE.sub(lambda m: m[0][:m.start(2) - m.start()] + GONE, text)
    for serial in serials:
        text = text.replace(serial, GONE)
    joined = re.sub(r"\r?\n> ", "", text)
    for name in {m[1] for m in USER.finditer(joined) if m[1].lower().rstrip(".") not in NOBODY}:
        # the name itself or the folder before it can be broken by the end of a log line
        folder = WRAP.join(["(?:U", "s", "e", "r", "s|h", "o", "m", "e)"]) + WRAP + rf"{SEP}{WRAP}"
        text = re.sub(f"({folder}){WRAP.join(map(re.escape, name))}", r"\1<user>", text, flags=re.I)
    return text


def redact_bytes(data: bytes) -> bytes:
    """The same for a file; bytes that are not UTF-8 are returned as they were."""
    if data[:2] == b"\xff\xfe":  # what Windows PowerShell writes with > and *>
        text = data[2:].decode("utf-16-le", "surrogatepass")
        return data[:2] + redact_text(text).encode("utf-16-le", "surrogatepass")
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        text = data.decode("latin-1")
        return redact_text(text).encode("latin-1")
    new = redact_text(text)
    return data if new == text else new.encode("utf-8")


def redact_path(path: Path) -> list[Path]:
    """Rewrite text files in place; returns the files that changed."""
    files = [path] if path.is_file() else [p for p in sorted(path.rglob("*")) if p.is_file()]
    changed = []
    for file in files:
        if file.suffix.lower() not in TEXT or file.stat().st_size > 60_000_000:
            continue
        old = file.read_bytes()
        new = redact_bytes(old)
        if new != old:
            file.write_bytes(new)
            changed.append(file)
    return changed


def report(found: list[Finding], limit: int = 40) -> str:
    lines = [f"{kind}: {place} ({hint})" for kind, place, hint in found[:limit]]
    if len(found) > limit:
        lines.append(f"... and {len(found) - limit} more")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("action", choices=("scan", "redact"))
    parser.add_argument("paths", nargs="+", type=Path)
    parser.add_argument("--allow-host", action="append", default=[], help="a server address that may be shown")
    args = parser.parse_args()
    for path in args.paths:
        if not path.exists():
            print(f"Not found: {path}")
            return 2
    if args.action == "redact":
        changed = [f for path in args.paths for f in redact_path(path)]
        print(f"Private details removed from {len(changed)} file(s).")
        return 0
    found = [f for path in args.paths for f in scan_path(path, {h.lower() for h in args.allow_host})]
    if found:
        print(report(found))
        print(f"FAIL: {len(found)} private detail(s) found.")
        return 1
    print("PASS: no licence lines, serial numbers, user names, credentials or server addresses.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
