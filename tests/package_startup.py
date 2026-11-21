"""Check the isolated QA release app; never replace or reset a progress file."""
import hashlib
import json
from pathlib import Path
import plistlib
import re
import subprocess
import argparse
import tempfile
import stat

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--slice", action="store_true", help="Check the separately saved mountain-slice app")
parser.add_argument("--opening", action="store_true", help="Check the isolated mainline-opening candidate")
parser.add_argument("--graphical", action="store_true", help="Check a real window from outside the project (opening only)")
parser.add_argument("--evidence-dir", help="Write new opening startup logs under this project artifacts directory")
parser.add_argument("--preserve-existing", action="store_true", help="Opening only: refuse to create a player save; compare save/settings metadata too")
args = parser.parse_args()
evidence = Path(args.evidence_dir).resolve() if args.evidence_dir else None
if evidence and (not args.opening or not evidence.is_relative_to(root / "artifacts")):
    parser.error("--evidence-dir requires --opening and a project artifacts path")
if args.opening and args.slice or args.graphical and not args.opening:
    parser.error("--opening and --slice are separate; --graphical requires --opening")
if args.preserve_existing and not args.opening:
    parser.error("--preserve-existing requires --opening")
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
folder = root / ("exports/slice" if args.slice else "exports/qa")
app = folder / "macOS" / ("异域调查录 · 山口片段.app" if args.slice else "异域调查录 · 规则小样.app")
if args.opening:
    folder = root / f"exports/opening-v{version}-candidate/manual"
    app = folder / "macOS/异域调查录 · 主线开篇候选.app"
info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
assert info["CFBundleIdentifier"] == ("org.yichanglu.investigation.opening.candidate" if args.opening else "org.yichanglu.investigation.slice" if args.slice else "org.yichanglu.investigation.qa")
assert info["CFBundleShortVersionString"] == info["CFBundleVersion"] == version
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
base = Path.home() / "Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样"
protected = [base / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]
protected += [base / "tests" / name for name in ("release_playtest_v09.json", "release_playtest_v09.json.bak", "release_playtest_v09.prefs.cfg")]
if args.opening:
    protected += [base.parent / "异域调查录 · 山口片段" / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]

def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None

before = [fingerprint(path) for path in protected]
qa = (base.parent / "异域调查录 · 山口片段" / "investigation.json") if args.slice else base / "tests/release_playtest_v09.json"
if args.opening:
    qa = base.parent / "异域调查录 · 主线开篇候选/investigation.json"
previous = qa.read_bytes() if qa.exists() else None
guarded = [qa, qa.with_name(qa.name + ".bak"), qa.with_suffix(".prefs.cfg")]
def unchanged_record(path):
    return (fingerprint(path), stat.S_IMODE(path.stat().st_mode), path.stat().st_mtime_ns) if path.exists() else None
if args.preserve_existing:
    assert previous is not None, "No existing opening save: stop before launch; do not create or seed player data"
    wrapper = json.loads(previous)
    assert hashlib.sha256(wrapper["payload"].encode()).hexdigest() == wrapper["checksum"], "Existing opening save checksum must be valid before launch"
    existing = [unchanged_record(path) for path in guarded]
launch = tempfile.TemporaryDirectory(prefix="yichanglu_opening_launch_") if args.opening else None
try:
    for frames in ((5,) if args.graphical else (4, 120)):
        if evidence:
            evidence.mkdir(parents=True, exist_ok=True)
        log = (evidence or folder) / ("startup-external-graphical.log" if args.graphical else f"startup-{frames}.log")
        if args.opening:
            assert not log.exists(), "Preserve prior candidate startup evidence"
        result = subprocess.run([str(app / "Contents/MacOS" / info["CFBundleExecutable"]),
                                 *(["--audio-driver", "Dummy"] if args.graphical else ["--headless"]), "--verbose", "--quit-after", str(frames)],
                                cwd=launch.name if launch else None, capture_output=True, text=True, timeout=30)
        output = result.stdout + result.stderr
        log.write_text(output)
        assert result.returncode == 0, output[-3000:]
        assert not re.search(r"(?:SCRIPT ERROR|ERROR|WARNING):|ObjectDB instances were leaked|Leaked instance:", output), output[-3000:]
        wrapper = json.loads(qa.read_text())
        assert hashlib.sha256(wrapper["payload"].encode()).hexdigest() == wrapper["checksum"]
        if previous is not None:
            assert qa.read_bytes() == previous, "Startup must not change existing QA progress"
        else:
            data = json.loads(wrapper["payload"])
            if args.opening:
                assert data["opening"] == {"awakened": False, "contact": True, "departed": False, "receipt_taken": False, "request_read": False, "player": data["opening"]["player"]}, "Fresh candidate must begin before awakening"
            else:
                assert (data["player"]["x"], data["player"]["y"]) == (480, 1050)
            assert data["investigation"]["total_passages"] == 0
        previous = qa.read_bytes()
finally:
    if launch:
        launch.cleanup()
    assert before == [fingerprint(path) for path in protected], "Default progress/settings changed"
    if args.preserve_existing:
        assert existing == [unchanged_record(path) for path in guarded], "Player save/settings bytes, modes or mtime changed"
print(f"{'Opening candidate' if args.opening else 'Slice' if args.slice else 'QA'} v{version}: signature, bundle, {'external graphical 5' if args.graphical else '4/120'}-frame startup and checksums passed; existing progress preserved.")
