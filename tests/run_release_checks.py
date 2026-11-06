"""Run embedded release replays without desktop input; --graphical also saves engine-rendered frames."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("suites", nargs="*", default=["map"], choices=["map", "journal", "aftermath", "campaign", "marker_edges", "camera_frame", "road_restore", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "service_event", "factory_event", "ui", "modal_flow", "district_scene", "trees", "residents", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "art_preview"])
parser.add_argument("--graphical", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
base = Path.home() / "Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样"
protected = [base / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]
protected += [base / "tests" / name for name in ("release_playtest_v09.json", "release_playtest_v09.json.bak", "release_playtest_v09.prefs.cfg")]

def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None

before = [fingerprint(path) for path in protected]
try:
    for suite in args.suites:
        folder = root / f"exports/replay/{suite}"
        app = folder / "macOS/异域调查录 · 规则小样.app"
        info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
        assert info["CFBundleIdentifier"] == f"org.yichanglu.investigation.qa.replay.{suite.replace('_', '-')}"
        assert info["CFBundleShortVersionString"] == info["CFBundleVersion"] == version
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
        mode = "graphical" if args.graphical else "headless"
        log = folder / f"replay-{mode}.log"
        command = [str(app / "Contents/MacOS" / info["CFBundleExecutable"]), "--fixed-fps", "60", "--log-file", str(log)]
        command += ["--audio-driver", "Dummy"] if args.graphical else ["--headless"]
        result = subprocess.run(command, capture_output=True, text=True, timeout=400)
        output = result.stdout + result.stderr
        log.write_text(output)
        print(output, end="", flush=True)
        assert result.returncode == 0, f"Replay failed: {suite}, exit {result.returncode}"
        assert f"QA_REPLAY_SUITE={suite}" in output, "Embedded replay did not start"
        assert not re.search(r"(?:SCRIPT ERROR|ERROR):|ObjectDB instances were leaked|Leaked instance:", output), "Engine error in replay"
        summary = re.search(r"(\d+) checks, (\d+) failures", output)
        assert summary and int(summary[1]) > 0 and int(summary[2]) == 0, "Missing successful replay summary"
        captures = []
        for path in re.findall(r"^QA_CAPTURE=(.+)$", output, re.M):
            source = Path(path)
            assert source.is_relative_to(base / "tests") and source.is_file(), "Capture must be in the isolated test directory"
            target = folder / "captures" / source.name
            target.parent.mkdir(exist_ok=True)
            shutil.copy2(source, target)
            captures.append(str(target.relative_to(root)))
        assert not args.graphical or captures, "Graphical replay produced no frames"
        (folder / f"report-{mode}.json").write_text(json.dumps({"version": version, "suite": suite, "mode": mode,
            "checks": int(summary[1]), "failures": int(summary[2]), "captures": captures}, ensure_ascii=False, indent=2))
finally:
    assert before == [fingerprint(path) for path in protected], "Default or manual QA progress/settings changed"
print("Release replay passed; default and manual QA progress/settings preserved.")
