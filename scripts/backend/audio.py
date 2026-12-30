"""Sound devices and running streams, through pactl (or wpctl if that is all there is)."""
import json
import re
import shutil

from .common import run
from lang import t as tr


def parse_pactl_vol(vol_dict):
    if not isinstance(vol_dict, dict):
        return 0
    vals = []
    for ch in vol_dict.values():
        if isinstance(ch, dict):
            m = re.search(r"(\d+)%", str(ch.get("value_percent", "")))
            if m:
                vals.append(int(m.group(1)))
    return int(round(sum(vals) / len(vals))) if vals else 0


def pactl_list(what):
    rc, out, _ = run(["pactl", "-f", "json", "list", what])
    try:
        return json.loads(out) if rc == 0 and out.strip() else []
    except ValueError:
        return []


def device(d, default):
    name = d.get("name", "")
    return {
        "id": str(d.get("index", "")),
        "name": name,
        "description": d.get("description") or (d.get("properties") or {}).get("device.description") or name,
        "volume": parse_pactl_vol(d.get("volume")),
        "mute": bool(d.get("mute", False)),
        "active": name == default,
    }


def stream(d):
    props = d.get("properties") or {}
    app = props.get("application.name") or props.get("application.process.binary") or "Stream"
    media = props.get("media.name") or ""
    return {
        "id": str(d.get("index", "")),
        "name": app,
        "media": "" if media == app else media,
        "volume": parse_pactl_vol(d.get("volume")),
        "mute": bool(d.get("mute", False)),
    }


def audio_info():
    if shutil.which("pactl"):
        sink = run(["pactl", "get-default-sink"])[1].strip()
        source = run(["pactl", "get-default-source"])[1].strip()
        return {
            "ok": True,
            "backend": "pactl",
            "defaultSink": sink,
            "defaultSource": source,
            "sinks": [device(d, sink) for d in pactl_list("sinks")],
            "sources": [device(d, source) for d in pactl_list("sources") if not d.get("name", "").endswith(".monitor")],
            "streams": [stream(d) for d in pactl_list("sink-inputs")],
        }

    if shutil.which("wpctl"):
        _, out, _ = run(["wpctl", "status"])
        sinks, sources = [], []
        section = ""
        in_audio = False
        for line in out.splitlines():
            if line.strip() == "Audio":
                in_audio = True
                continue
            if line.strip() in ("Video", "Settings"):
                in_audio = False
                continue
            if not in_audio:
                continue
            if "Sinks:" in line:
                section = "sinks"
                continue
            if "Sources:" in line:
                section = "sources"
                continue
            if "Filters:" in line or "Streams:" in line:
                section = ""
                continue
            m = re.search(r"(\*)?\s*(\d+)\.\s+(.+?)\s*(?:\[vol:\s*([\d.]+)(\s*MUTED)?\])?$", line)
            if m and section in ("sinks", "sources"):
                entry = {
                    "id": m.group(2),
                    "name": m.group(2),
                    "description": m.group(3).strip(),
                    "volume": int(round(float(m.group(4)) * 100)) if m.group(4) else 0,
                    "mute": bool(m.group(5)),
                    "active": bool(m.group(1)),
                }
                (sinks if section == "sinks" else sources).append(entry)
        return {"ok": True, "backend": "wpctl", "sinks": sinks, "sources": sources, "streams": []}

    return {"ok": False, "error": tr("Sem pactl, sem wpctl nem található."), "sinks": [], "sources": [], "streams": []}


def set_default(kind, ident):
    """Make a device the default and move whatever is already playing or recording over to it."""
    if not shutil.which("pactl"):
        rc, _, err = run(["wpctl", "set-default", ident])
        return {"ok": rc == 0, "error": err.strip()}
    rc, _, err = run(["pactl", f"set-default-{kind}", ident])
    if rc == 0:
        streams = "sink-input" if kind == "sink" else "source-output"
        for d in pactl_list(streams + "s"):
            run(["pactl", f"move-{streams}", str(d.get("index")), ident])
    return {"ok": rc == 0, "error": err.strip()}


def set_volume(kind, ident, pct_str):
    pct = max(0, min(150, int(round(float(pct_str)))))
    if shutil.which("pactl"):
        sub = {"sink": "set-sink-volume", "source": "set-source-volume", "stream": "set-sink-input-volume"}[kind]
        rc, _, err = run(["pactl", sub, ident, f"{pct}%"])
        return {"ok": rc == 0, "error": err.strip()}
    rc, _, err = run(["wpctl", "set-volume", ident, f"{pct / 100.0:.2f}"])
    return {"ok": rc == 0, "error": err.strip()}


def toggle_mute(kind, ident):
    if shutil.which("pactl"):
        sub = {"sink": "set-sink-mute", "source": "set-source-mute", "stream": "set-sink-input-mute"}[kind]
        rc, _, err = run(["pactl", sub, ident, "toggle"])
        return {"ok": rc == 0, "error": err.strip()}
    rc, _, err = run(["wpctl", "set-mute", ident, "toggle"])
    return {"ok": rc == 0, "error": err.strip()}


def handle(cmd, args):
    if cmd == "audio":
        return audio_info()
    m = re.fullmatch(r"audio-set-(sink|source)", cmd)
    if m and args:
        return set_default(m.group(1), args[0])
    m = re.fullmatch(r"audio-set-(sink|source|stream)-vol", cmd)
    if m and len(args) > 1:
        return set_volume(m.group(1), args[0], args[1])
    m = re.fullmatch(r"audio-toggle-(sink|source|stream)-mute", cmd)
    if m and args:
        return toggle_mute(m.group(1), args[0])
    return None
