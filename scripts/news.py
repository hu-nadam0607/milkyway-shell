#!/usr/bin/env python3
"""Is there a newer version of the shell? Asks the repository it came from; downloads the history only, changes no file."""
import json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def git(*args, wait=8):
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", SSH_ASKPASS_REQUIRE="never", LC_ALL="C.UTF-8")
    try:
        r = subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True, timeout=wait, stdin=subprocess.DEVNULL, env=env, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout.strip() if r.returncode == 0 else None


def look():
    # A repository further up (dotfiles, say) isn't ours
    if not os.path.exists(os.path.join(ROOT, ".git")) or not git("rev-parse", "--abbrev-ref", "@{u}"):
        return {"state": "none"}
    if git("fetch", "--quiet", wait=25) is None:
        return {"state": "offline"}
    titles = git("log", "--format=%s", "HEAD..@{u}")
    if titles is None:
        return {"state": "offline"}
    titles = titles.splitlines()
    return {"state": "new" if titles else "same", "count": len(titles), "titles": titles[:5]}


if __name__ == "__main__":
    print(json.dumps(look(), ensure_ascii=False))
    sys.exit(0)
