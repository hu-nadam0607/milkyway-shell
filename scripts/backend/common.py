"""Shared by the backend modules."""
import os
import re
import subprocess
from lang import english

ANSI_RE = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


# In English mode the tools should also answer in English
ENV = dict(os.environ, LC_ALL="C.UTF-8") if english() else None


def run(cmd, timeout=6, text=None):
    try:
        p = subprocess.run(cmd, input=text, capture_output=True, text=True, timeout=timeout, env=ENV)
        return p.returncode, ANSI_RE.sub("", p.stdout or ""), ANSI_RE.sub("", p.stderr or "")
    except Exception as e:
        return 1, "", str(e)
