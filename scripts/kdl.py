"""Changes single settings in a KDL file (Niri's configuration). Everything else in it stays as it was, comments too.
A path leads to a block: "mouse" is the block of that name, ("output \\"DP-1\\"", test) the one whose first argument passes the test;
the first of the pair is what the block is called if it has to be made.
"""
import os
import re
import subprocess
import tempfile
from collections import namedtuple

# word, the statement from start to end, its block from a to b (None without one), its first argument
Node = namedtuple("Node", "word start end a b arg")
BLANK = [(re.compile(p, re.S), q) for p, q in (
    (r"//[^\n]*", " "), (r"/\*.*?\*/", " "), (r'(#+)".*?"\1', "_"), (r'r(#*)".*?"\1', "_"), (r'"(?:\\.|[^"\\])*"', "_"))]


def code_only(s):
    """The text with comments and strings blanked out, letter for letter"""
    out, i = list(s), 0
    while i < len(s):
        for p, c in BLANK:
            m = p.match(s, i)
            if m:
                for j in range(i, m.end()):
                    if s[j] != "\n":
                        out[j] = c
                i = m.end()
                break
        else:
            i += 1
    return "".join(out)


def nodes(text, a=0, b=None):
    """The statements between a and b, without what is inside their blocks"""
    b = len(text) if b is None else b
    code, depth, start, opened = code_only(text[a:b]) + "\n", 0, 0, None
    for i, c in enumerate(code):
        if c == "{":
            depth += 1
            if depth == 1:
                opened = i
        elif c == "}":
            depth -= 1
        if depth or c not in ";\n":
            continue
        m = re.match(r"\s*([^\s{;]+)", code[start:i])
        if m:
            end = start + len(code[start:i].rstrip())
            head = text[a + start + m.end(1):a + (opened if opened is not None else end)]
            arg = re.match(r'\s*(?:"((?:\\.|[^"\\])*)"|([^\s{;"=]+)(?=[\s{;]|$))', head)
            inner = (a + opened + 1, a + end - 1) if opened is not None else (None, None)
            yield Node(m.group(1), a + start + m.start(1), a + end, *inner, (arg.group(1) if arg.group(1) is not None else arg.group(2)) if arg else None)
        start, opened = i + 1, None


def included(text, node):
    """The file an include names; "optional=true" may stand before it"""
    m = re.search(r'"((?:\\.|[^"\\])*)"', text[node.start:node.end]) if node.word == "include" else None
    return os.path.expanduser(m[1]) if m else None


def holder(path, word, test=None, seen=None):
    """The last file with such a statement, from a configuration and everything it includes; None if there isn't one"""
    seen = set() if seen is None else seen
    path = os.path.realpath(path)
    if path in seen:
        return None
    seen.add(path)
    text, found = read(path), None
    for n in nodes(text):
        if name := included(text, n):
            found = holder(os.path.join(os.path.dirname(path), name), word, test, seen) or found
        elif n.word == word and (test is None or test(n.arg)):
            found = path
    return found


def follow(text, path):
    """The span of the block at the end of a path, or None"""
    a, b = 0, len(text)
    for p in path:
        word, test = (p[0].split()[0], p[1]) if isinstance(p, tuple) else (p, None)
        n = next((n for n in nodes(text, a, b) if n.word == word and n.a is not None and (test is None or test(n.arg))), None)
        if n is None:
            return None
        a, b = n.a, n.b
    return a, b


def get(text, path):
    """word -> its first argument (True if it has none) for the statements of a block"""
    span = follow(text, path)
    return {n.word: True if n.arg is None else n.arg for n in nodes(text, *span)} if span else {}


def put(text, path, want):
    """want: word -> its new line, or None to take it out"""
    if not follow(text, path):
        lines = [v for v in want.values() if v]
        if not lines:
            return text
        have = next(i for i in range(len(path), -1, -1) if i == 0 or follow(text, path[:i]))
        for depth in range(have, len(path)):
            p = path[depth]
            text = _append(text, path[:depth], [(p[0] if isinstance(p, tuple) else p) + " {\n" + "    " * depth + "}"])
    a, b = follow(text, path)
    body, seen = text[a:b], set()
    for n in reversed(list(nodes(body))):
        if n.word not in want:
            continue
        line, s, e = want[n.word] if n.word not in seen else None, n.start, n.end
        seen.add(n.word)
        if line is None:      # take the whole line along
            e += len(body[e:]) - len(body[e:].lstrip(" \t;"))
            first = len(body[:s].rstrip(" \t"))
            if body[e:e + 1] == "\n" and body[first - 1:first] == "\n":
                s, e = first, e + 1
        body = body[:s] + (line or "") + body[e:]
    text = text[:a] + body + text[b:]
    return _append(text, path, [v for k, v in want.items() if v and k not in seen])


def _append(text, path, lines):
    if not lines:
        return text
    a, b = follow(text, path) if path else (0, len(text))
    # A comment at the end would swallow what follows it, so new lines always start on their own
    body, pad = text[a:b].rstrip(), "    " * len(path)
    body += "".join(("\n" if body or path else "") + pad + v for v in lines) + "\n" + ("    " * (len(path) - 1) if path else "")
    return text[:a] + body + text[b:]


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except FileNotFoundError:
        return ""


def save(path, text):
    """Only if Niri accepts it; the file is replaced in one go"""
    real = os.path.realpath(path)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(real), prefix=".milkyway-", suffix=".kdl")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        res = subprocess.run(["niri", "validate", "-c", tmp], capture_output=True, text=True, timeout=10, check=False)
        if res.returncode:
            raise RuntimeError("niri validate: " + res.stderr.strip()[-300:])
        os.chmod(tmp, os.stat(real).st_mode & 0o777 if os.path.exists(real) else 0o644)
        os.replace(tmp, real)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)
