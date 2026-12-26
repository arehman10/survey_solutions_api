#!/usr/bin/env python3
"""The privacy scan of tools/release_safety.py must find what a plain search finds.

The tool tries a pattern only where one of its literals stands. This test searches the whole
text with every pattern (the simple, slow way) and compares the findings, on random texts that
are made from the patterns themselves. So a pattern that gets a new alternative without its
literal fails here. Run: python tests/release_safety_regression.py   (no Stata, no server)
"""
import base64
import functools
import importlib.util
import io
import random
import re
import sys
import zipfile
from pathlib import Path

try:
    from re import _constants as C, _parser as parser
except ImportError:  # Python 3.10 and older
    import sre_constants as C, sre_parse as parser

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("release_safety", ROOT / "tools" / "release_safety.py")
tool = importlib.util.module_from_spec(spec)
sys.modules["release_safety"] = tool
spec.loader.exec_module(tool)
pick = random.Random(190).choice
ALLOWED = frozenset({"allowed.gov"})


# ---- the simple way: every pattern on the whole text ----
def plain_text(place, text, allowed, code):
    found = []
    line = lambda at: f"{place}:{text.count(chr(10), 0, at) + 1}"
    for m in tool.LICENCE.finditer(text):
        found.append(("licence line", line(m.start()), m[1]))
    joined = re.sub(r"\r?\n> ", "", text)
    for m in tool.USER.finditer(joined):
        if m[1].lower().rstrip(".") not in tool.NOBODY:
            found.append(("user name in a path", place if joined != text else line(m.start()), tool.mask(m[1])))
    found += [("private key", line(m.start()), "PEM block") for m in tool.KEY.finditer(text)]
    found += [("token", line(m.start()), tool.mask(m[0])) for m in tool.TOKEN.finditer(text)]
    if not code:
        for m in tool.BASIC.finditer(text):
            try:
                pair = base64.b64decode(m[1] + "=" * (-len(m[1]) % 4)).decode("utf-8")
            except ValueError:
                continue
            if ":" in pair and not tool.SYNTHETIC.search(pair):
                found.append(("credentials", line(m.start()), "Basic authorization"))
        for m in tool.USERINFO.finditer(text):
            if not (tool.SYNTHETIC.search(m[1]) or tool.SYNTHETIC.search(m[2])):
                found.append(("credentials", line(m.start()), "name and password in an address"))
        for m in tool.SECRET.finditer(text):
            if re.search("[A-Za-z0-9]{3}", m[1]) and not tool.SYNTHETIC.search(m[1]):
                found.append(("credentials", line(m.start(1)), tool.mask(m[1])))
    found += [("server address", line(m.start(1)), tool.mask(m[1])) for m in tool.HOST.finditer(text) if not tool.is_public(m[1], allowed)]
    return found


def plain_entries(entries, allowed):
    found, serials, kept = [], set(), []
    for name, data in entries:
        for place, raw, _ in tool.members(name, data):
            text = tool.decode(raw)
            serials |= set(tool.SERIAL.findall(text))
            found += plain_text(place, text, allowed, tool.is_code(place))
            kept.append((place, raw))
    for serial in serials:
        found += [("serial number", place, tool.mask(serial)) for place, raw in kept
                  if serial.encode() in raw or serial.encode("utf-16-le") in raw]
    return found


# ---- random texts that a pattern accepts, with some characters changed ----
CASE = {"s": "sS\u017f", "k": "kK\u212a", "i": "iI\u0130\u0131"}  # re.I takes these letters too
SIGNS = "abcXYZ0189_-+/=. \t:@\"'\\<>|%\n\r\u00e9\u017f"
ODD = list("\n\r\t >:/\\-_.\"'(<@b9Z") + ["\n> ", "\r\n> ", "\r\n", "\u00e9", "\u0130", "\u017f", "\u212a", "\U0001F600"]
CLASS = {C.CATEGORY_SPACE: str.isspace, C.CATEGORY_NOT_SPACE: lambda c: not c.isspace(), C.CATEGORY_DIGIT: str.isdigit,
         C.CATEGORY_WORD: lambda c: c.isalnum() or c == "_"}


def in_class(items, char):
    hit = any(op is C.LITERAL and value == ord(char) or op is C.RANGE and value[0] <= ord(char) <= value[1]
              or op is C.CATEGORY and CLASS[value](char) for op, value in items)
    return hit != (items[0][0] is C.NEGATE)


@functools.lru_cache(None)
def signs(items):
    return [c for c in SIGNS if in_class(items, c)]


def sample(tree, fold):
    out = ""
    for op, value in tree:
        if op is C.LITERAL:
            out += pick(CASE.get(chr(value).lower(), chr(value).lower() + chr(value).upper())) if fold and pick((0, 1)) else chr(value)
        elif op is C.IN:
            out += pick(signs(tuple(value)))
        elif op is C.BRANCH:
            out += sample(pick(value[1]), fold)
        elif op is C.SUBPATTERN:
            out += sample(value[-1], fold)
        elif op is C.MAX_REPEAT:
            least, most = value[0], min(value[0] + 9, value[1] if value[1] is not C.MAXREPEAT else 10 ** 6)
            out += "".join(sample(value[2], fold) for _ in range(pick((least, least, most, max(0, least - pick((0, 0, 0, 1)))))))
        elif op not in (C.AT, C.ASSERT, C.ASSERT_NOT):
            raise AssertionError(f"This test does not know {op} in a pattern of release_safety.py")
    return out


PATTERNS = [tool.LICENCE, tool.SERIAL, tool.USER, tool.KEY, tool.BASIC, tool.TOKEN, tool.USERINFO, tool.SECRET, tool.HOST]
TREES = [(parser.parse(p.pattern, p.flags & re.M), bool(p.flags & re.I)) for p in PATTERNS]
KNOWN = ["Basic " + base64.b64encode(b"field:Monsoon9").decode(), "http" + "s://field:Monsoon9@stat.gov.xy", "http" + "://allowed.gov/x",
         "Token" + '("Monsoon9")', "C:" + "\\Users\\" + "someone", "\n  Serial " + "number: 40150609\n", "/home/", "users", "http"]


def random_text():
    parts = []
    for _ in range(pick((1, 2, 3, 4, 6))):
        part = list(pick(KNOWN) if pick(range(5)) == 0 else sample(*pick(TREES)))
        for _ in range(pick((0, 0, 0, 1, 2))):
            part[pick(range(len(part) + 1)):][:1] = []
            part.insert(pick(range(len(part) + 1)), pick(ODD))
        parts += ["".join(part), pick(ODD + ["\n", " ", "", ""])]
    return "".join(parts)


def pairs(found):
    return [tuple(x) for x in found]


kinds = {}
for _ in range(2500):
    text = random_text()
    for code in (False, True):
        want, got = plain_text("a.txt", text, ALLOWED, code), pairs(tool.scan_text("a.txt", text, ALLOWED, code))
        assert got == want, f"scan_text differs: text {text!r}\n  plain search {want}\n  tool         {got}"
        for kind, _, _ in want:
            kinds[kind] = kinds.get(kind, 0) + 1
assert len(kinds) == 6 and min(kinds.values()) > 60, f"the random texts test too little: {kinds}"

# Every character that re.I takes for a letter of a literal must become that letter, at the same position.
every = "".join(chr(c) for c in range(0x110000) if not 0xD800 <= c < 0xE000)
small = tool.fold(every)
assert len(small) == len(every), "fold() changes positions"
for letter in sorted({c for p in PATTERNS if p.flags & re.I for c in p.pattern.lower() if "a" <= c <= "z"}):
    assert [m.start() for m in re.finditer(letter, every, re.I)] == [m.start() for m in re.finditer(letter, small)], f"fold() and re.I differ for {letter}"


# ---- files: archives in archives, UTF-16, and the same bytes again under other names ----
def packed(files):
    box = io.BytesIO()
    with zipfile.ZipFile(box, "w") as z:
        for name, data in files:
            z.writestr(name, data)
    return box.getvalue()


def compare(files):
    want, got = plain_entries(files, ALLOWED), pairs(tool.scan_entries(files, ALLOWED))
    assert sorted(got) == sorted(want), f"scan_entries differs for {[n for n, _ in files]}\n  plain search {want}\n  tool         {got}"
    return got


secret = ('set pass' + 'word("Monsoon9")\n').encode()
serial, copy = ("Serial " + "number: 40150609\n").encode(), b"id 40150609\n"
both = compare([("tests/a.do", secret), ("wiki/a.do", secret)])  # normal in a test, private in another folder
assert len(both) == 1 and both[0][1] == "wiki/a.do:1", both
late = compare([("a.txt", copy), ("b.txt", copy), ("c.log", serial), ("x.zip", packed([("d.txt", copy)]))])
assert sum(kind == "serial number" for kind, _, _ in late) == 4, late  # also in the copies that are not scanned again
for _ in range(150):
    pool = [random_text().encode("utf-8", "replace") for _ in range(2)] + [b"\xff\xfe" + random_text().encode("utf-16-le"), secret, copy, pick((serial, b"clean"))]
    files = [(pick(("", "tests/", "wiki/", "tools/")) + f"{i}.txt", pick(pool)) for i in range(5)]
    compare(files + [("x.zip", packed(files[:2] + [("y.zip", packed(files[1:4]))]))])

print("PASS: privacy scan equals a plain search with every pattern: " + ", ".join(f"{n} {k}" for k, n in sorted(kinds.items())))
