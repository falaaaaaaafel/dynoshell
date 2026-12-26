#!/usr/bin/env python3
"""Runs the real plugins/hyprglass/hyprglass.sh in a temporary home folder, with a stand-in hyprctl
and a stand-in for the folder where hyprpm keeps what it built. usage: hyprglass_script_test.py

Checked: only looking changes nothing; HyprGlass is loaded at a login and when a person asks, never
at another start; a copy is loaded, new when hyprpm built a new one, and old ones go; a plugin that
is missing, was not built, was built for another Hyprland, is refused or is paused by itself is told
apart; one that the person's own config loaded is known as theirs; after a crash soon after loading,
or one with HyprGlass in its report, it is not loaded until a person asks; an ordinary logout is no
crash; a Hyprland that answers late is asked again."""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
SCRIPT = PROJECT / "plugins" / "hyprglass" / "hyprglass.sh"

problems: list[str] = []
passed = 0


def check(label: str, ok: bool, detail: object = "") -> None:
    global passed
    if ok:
        passed += 1
    else:
        problems.append(f"{label} ({detail})")


HYPRCTL = """#!/bin/sh
echo "$*" >> "$FAKE/calls"
[ -f "$FAKE/gone" ] && exit 1
if [ -f "$FAKE/busy" ]; then
    rm -f "$FAKE/busy"
    echo "Hyprland IPC didn't respond in time"
    exit 6
fi
case "$1 $2" in
    "version -j") cat "$FAKE/version.json" ;;
    "plugin load")
        if [ -f "$FAKE/late" ]; then rm -f "$FAKE/late"; printf '%s' "$3" > "$FAKE/plugin"; echo "Hyprland IPC didn't respond in time"; exit 6; fi
        if [ -f "$FAKE/lost" ]; then rm -f "$FAKE/lost"; echo "Hyprland IPC didn't respond in time"; exit 6; fi
        if [ -f "$FAKE/refuse" ]; then cat "$FAKE/refuse"; exit 0; fi
        printf '%s' "$3" > "$FAKE/plugin"
        echo ok ;;
    "plugin list")
        printf '\\nPlugin other by Someone:\\n\\tHandle: 1\\n\\tVersion: 1\\n\\tDescription: hyprglass is not here\\n\\n'
        if [ -f "$FAKE/plugin" ]; then
            printf 'Plugin hyprglass by Hyprnux:\\n\\tHandle: 2\\n\\tVersion: 1.3.0\\n\\tDescription: %s\\n\\n' "$(cat "$FAKE/words" 2>/dev/null || echo 'Liquid Glass effect')"
        fi ;;
esac
exit 0
"""


class Home:
    def __init__(self, folder: Path) -> None:
        self.home, self.fake, self.bin, self.hyprpm, self.run_dir = (folder / n for n in ("home", "fake", "bin", "hyprpm", "run"))
        for path in (self.home, self.fake, self.bin, self.hyprpm, self.run_dir):
            path.mkdir()
        (self.bin / "hyprctl").write_text(HYPRCTL)
        (self.bin / "hyprctl").chmod(0o755)
        self.state = self.home / ".local/state/dynoshell/hyprglass"
        self.reports = self.home / ".cache/hyprland"
        self.reports.mkdir(parents=True)
        self.hyprland("aaaa")
        self.login()

    def set(self, name: str, text: str = "") -> None:
        (self.fake / name).write_text(text)

    def drop(self, *names: str) -> None:
        for name in names:
            (self.fake / name).unlink(missing_ok=True)

    def hyprland(self, commit: str) -> None:
        self.abi = f"{commit}_aq_0.16"
        self.set("version.json", json.dumps({"commit": commit, "version": "0.57.2", "abiHash": self.abi}, indent=4))

    # What "hyprpm add" and "hyprpm update" leave.
    def install(self, text: str = "code", for_abi: str | None = None) -> None:
        folder = self.hyprpm / "HyprGlass"
        folder.mkdir(exist_ok=True)
        (folder / "hyprglass.so").write_text(text)
        (folder / "state.toml").write_text("[hyprglass]\nfailed = false\nenabled = false\nfilename = 'hyprglass.so'\n\n[repository]\nhash = 'x'\n")
        (self.hyprpm / "state.toml").write_text(f"[state]\nhash = '{for_abi or self.abi}'\nheaders_version = '1'\n")

    # A new session that started so many seconds ago; Hyprland holds a lock file while it runs.
    def login(self, ago: int = 5) -> None:
        self.session = f"{self.abi.split('_')[0]}_{int(time.time()) - ago}_{time.monotonic_ns()}"
        (self.run_dir / "hypr" / self.session).mkdir(parents=True)
        self.lock = self.run_dir / "hypr" / self.session / "hyprland.lock"
        self.lock.write_text("")
        self.drop("plugin", "words")

    def run(self, *args: str, **env: str) -> list[str]:
        done = subprocess.run(["sh", str(SCRIPT), *args], capture_output=True, text=True, timeout=30, env=self.env(**env))
        if done.stderr:
            problems.append(f"hyprglass.sh {' '.join(args)} wrote to stderr: {done.stderr[:200]}")
        return done.stdout.splitlines()

    def env(self, **more: str) -> dict[str, str]:
        return {"PATH": f"{self.bin}:/usr/bin:/bin", "HOME": str(self.home), "FAKE": str(self.fake), "HYPRLAND_INSTANCE_SIGNATURE": self.session,
                "XDG_RUNTIME_DIR": str(self.run_dir), "DYNOSHELL_HYPRPM": str(self.hyprpm), "DYNOSHELL_PLUGIN_SETTLE": "0", **more}

    def calls(self) -> list[str]:
        path = self.fake / "calls"
        return path.read_text().splitlines() if path.exists() else []

    def loaded(self) -> Path | None:
        path = self.fake / "plugin"
        return Path(path.read_text()) if path.exists() else None

    def copies(self) -> list[Path]:
        return sorted(self.state.glob("*/hyprglass.so"))


def plugin(h: Home) -> None:
    said = h.run("look")
    check("hyprpm has none: missing", said == ["missing"], said)
    check("also at a login and for a person", h.run("login") == ["missing"] and h.run("up") == ["missing"])
    check("nothing is written for who does not have it", not h.state.exists(), list(h.home.rglob("*")))

    h.install()
    said = h.run("look")
    check("there, but not loaded: waiting", said == ["waiting"], said)
    check("looking changes nothing", not h.state.exists() and not any(c.startswith("plugin load") for c in h.calls()), h.calls())

    said = h.run("login")
    check("right after a login it is loaded", said == ["loading", "ready ours"], said)
    check("a copy, not hyprpm's own file", h.loaded() == h.copies()[0] and h.loaded().read_text() == "code" and h.state in h.loaded().parents, h.loaded())
    check("the marker is gone after a while", not (h.state / "trying").exists())
    before = len(h.calls())
    check("loaded already: nothing to do", h.run("login") == ["ready ours"] and h.run("look") == ["ready ours"] and h.run("up") == ["ready ours"])
    check("and not loaded twice", not any(c.startswith("plugin load") for c in h.calls()[before:]), h.calls()[before:])

    h.login(ago=4000)
    said = h.run("login")
    check("DynoShell starts in a session that has been there for long: it waits", said == ["waiting"] and h.loaded() is None, said)
    said = h.run("up")
    check("a person asks: loaded", said == ["loading", "ready ours"], said)

    # hyprpm built a new one, and later one for another Hyprland.
    old = h.loaded()
    inode = old.stat().st_ino
    h.login()
    h.install("newer code")
    h.run("login")
    check("a new one from hyprpm is copied as a new file", h.loaded() == old and old.read_text() == "newer code" and old.stat().st_ino != inode)
    h.login()
    h.hyprland("bbbb")
    said = h.run("login")
    check("Hyprland was updated, hyprpm not yet: said, and nothing is loaded", said == ["problem version"] and h.loaded() is None, said)
    h.install("code for bbbb")
    said = h.run("login")
    check("after hyprpm update it is loaded", said == ["loading", "ready ours"] and h.loaded().read_text() == "code for bbbb", said)
    check("the copy for the old Hyprland is gone", len(h.copies()) == 1, h.copies())

    # hyprpm could not build it.
    h.login()
    (h.hyprpm / "HyprGlass" / "hyprglass.so").unlink()
    (h.hyprpm / "HyprGlass" / "state.toml").write_text("[other]\nfailed = true\n\n[hyprglass]\nfailed = false\n")
    check("another plugin of the same place failed: not ours", h.run("look") == ["missing"])
    (h.hyprpm / "HyprGlass" / "state.toml").write_text("[hyprglass]\nfailed = true\n")
    said = h.run("look")
    check("it was not built: said", said == ["problem failed"], said)
    h.install()

    # Loaded by the person's own config.
    h.login()
    h.set("plugin", "/var/cache/hyprpm/x/HyprGlass/hyprglass.so")
    said = h.run("login")
    check("the person's own is used as it is", said == ["ready own"], said)
    check("and told apart from ours", h.run("look") == ["ready own"])


def trouble(h: Home) -> None:
    h.install()
    h.set("refuse", "Plugin could not be loaded:\nno such symbol")
    said = h.run("up")
    check("refused: Hyprland's words, in one line", said == ["loading", "problem load Plugin could not be loaded: no such symbol"], said)
    check("that is no crash", not (h.state / "trying").exists())
    h.drop("refuse")

    h.set("words", "Paused (version_mismatch): built for Hyprland 0.56")
    said = h.run("up")
    check("it is in Hyprland, but does nothing: its own words", said == ["loading", "problem paused built for Hyprland 0.56"], said)
    check("that is no crash either", not (h.state / "trying").exists())
    check("and it is seen again", h.run("look") == ["problem paused built for Hyprland 0.56"])

    h.login()
    h.set("late")
    said = h.run("up")
    check("Hyprland took it and answered late", said == ["loading", "ready ours"], said)
    h.login()
    h.set("lost")
    said = h.run("up")
    check("Hyprland did not hear it: asked again", said == ["loading", "ready ours"], said)
    h.login()
    h.set("busy")
    said = h.run("look")
    check("too busy for a question: asked again", said == ["waiting"], said)

    # It went down soon after: the marker of that session is still there, and so is its lock file.
    h.login()
    (h.state / "trying").write_text(h.session + "\n")
    h.login()
    said = h.run("login")
    check("after a crash it is not loaded", said == ["problem crashed"] and h.loaded() is None, said)
    check("looking says so too", h.run("look") == ["problem crashed"])
    said = h.run("up")
    check("until a person asks", said == ["loading", "ready ours"] and h.run("look") == ["ready ours"], said)

    # The person logged out within the first half minute.
    (h.state / "trying").write_text(h.session + "\n")
    h.lock.unlink()
    h.login()
    said = h.run("login")
    check("an ordinary logout is no crash", said == ["loading", "ready ours"], said)

    # Hyprland crashed later on, in the plugin or in something else.
    report = h.reports / "hyprlandCrashReport1.txt"
    later = time.time() + 5
    report.write_text("Backtrace:\n # 1 | Hyprland(main)\nLog tail:\nloading ~/.local/state/dynoshell/hyprglass/x/hyprglass.so\n")
    os.utime(report, (later, later))
    h.login()
    check("a crash of something else does not count", h.run("look") == ["waiting"])
    report.write_text("Backtrace:\n # 1 | /home/x/.local/state/dynoshell/hyprglass/x/hyprglass.so(_ZN+0x1)\n # 2 | Hyprland\nLog tail:\n")
    os.utime(report, (later, later))
    check("a crash in the plugin does", h.run("login") == ["problem crashed"])

    # Stopped while it waits, with Hyprland still there: the marker stays, nobody knows yet.
    os.utime(report, (0, 0))
    h.login()
    job = subprocess.Popen(["sh", str(SCRIPT), "up"], stdout=subprocess.PIPE, text=True, env=h.env(DYNOSHELL_PLUGIN_SETTLE="20"))
    first = [job.stdout.readline().strip() for _ in range(2)]
    job.terminate()
    begun = time.monotonic()
    job.wait(timeout=10)
    check("it stays for half a minute, and stops at once when told", first == ["loading", "ready ours"] and time.monotonic() - begun < 3, first)
    check("the marker is left for the next start in the same session", (h.state / "trying").exists() and h.run("login") == ["ready ours"] and not (h.state / "trying").exists())

    # Logged out meanwhile, and the script outlives the session: the marker goes at once, since by the
    # next login that session's folder may be gone, and with it the sign that it was no crash.
    h.login()
    job = subprocess.Popen(["sh", str(SCRIPT), "up"], stdout=subprocess.PIPE, text=True, env=h.env(DYNOSHELL_PLUGIN_SETTLE="20"))
    first = [job.stdout.readline().strip() for _ in range(2)]
    marked = (h.state / "trying").exists()
    h.lock.unlink()
    job.wait(timeout=10)
    shutil.rmtree(h.lock.parent)
    h.login()
    said = h.run("login")
    check("a logout that takes the session's folder away is no crash", marked and said == ["loading", "ready ours"], (first, marked, said))

    # The same after a crash: the lock file was there to the end, so it stays a crash.
    h.login()
    job = subprocess.Popen(["sh", str(SCRIPT), "up"], stdout=subprocess.PIPE, text=True, env=h.env(DYNOSHELL_PLUGIN_SETTLE="2"))
    first = [job.stdout.readline().strip() for _ in range(2)]
    h.set("gone")
    shutil.rmtree(h.lock.parent)
    job.wait(timeout=20)
    h.drop("gone")
    h.login()
    said = h.run("login")
    check("a crash whose folder is gone is still one", said == ["problem crashed"], (first, said))

    done = subprocess.run(["sh", str(SCRIPT), "nonsense"], capture_output=True, text=True, env=h.env())
    check("a word it does not know", done.returncode == 2 and done.stdout == "", done)


def main() -> int:
    for part in (plugin, trouble):
        with tempfile.TemporaryDirectory(prefix="dynoshell-hyprglass-") as folder:
            part(Home(Path(folder)))

    print(f"{'FAIL' if problems else 'ok  '} hyprglass script: {passed} checks, {len(problems)} problems")
    for problem in problems:
        print("   ", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
