"""Cold-start a release reader twice per actual-play save, preserving all original files."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import uuid

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--graphical", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
base = Path.home() / "Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样"
folder = root / "exports/cold_start"
folder.mkdir(parents=True, exist_ok=True)
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
app = root / "exports/replay/read_snapshot/macOS/异域调查录 · 规则小样.app"
info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
assert info["CFBundleVersion"] == info["CFBundleShortVersionString"] == version
assert info["CFBundleIdentifier"] == "org.yichanglu.investigation.qa.replay.read-snapshot"
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
binary = app / "Contents/MacOS" / info["CFBundleExecutable"]


def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None


protected = [base / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg",
    "tests/release_playtest_v09.json", "tests/release_playtest_v09.json.bak", "tests/release_playtest_v09.prefs.cfg")]
before = [fingerprint(path) for path in protected]
launch = tempfile.TemporaryDirectory(prefix="yichanglu_cold_launch_")


def run(command, name, rejected=False):
    result = subprocess.run(command, cwd=launch.name, capture_output=True, text=True, timeout=400)
    output = result.stdout + result.stderr
    (folder / f"{name}.log").write_text(output)
    if rejected:
        assert result.returncode != 0 and "仅限冷启动测试副本" in output, output[-3000:]
    else:
        assert result.returncode == 0, output[-4000:]
        assert not re.search(r"(?:SCRIPT ERROR|ERROR):|ObjectDB instances were leaked|Leaked instance:", output), output[-4000:]
        summary = re.search(r"(\d+) checks, (\d+) failures", output)
        assert summary and int(summary[1]) > 0 and int(summary[2]) == 0, output[-3000:]
    return output


cases = []
originals = {}
report = {"version": version, "mode": "graphical" if args.graphical else "headless", "cases": [],
    "reader_binary_sha256": fingerprint(binary), "reader_packs": {p.name: fingerprint(p) for p in (app / "Contents/Resources").glob("*.pck")},
    "outside_project_working_directory": True, "limits": "Engine input/window-close signals; separate OS processes, not native mouse or human playtests."}
try:
    output = run([str(binary), "--headless", "--", "user://investigation.json"], "reject-default", rejected=True)
    assert "QA_REPLAY_SUITE=read_snapshot" in output
    report["default_path_rejected"] = True
    for suite in ("quit_save", "slice", "reservoir", "factory_event", "service_event", "aftermath", "campaign"):
        print("WRITE " + suite, flush=True)
        output = run(["godot", "--headless", "--path", str(root), "--script", f"res://tests/{suite}.gd", "--fixed-fps", "60"], "write-" + suite)
        match = re.search(r"fixture: user://(tests/[^\r\n]+)", output)
        assert match, "Writer did not identify its actual-play fixture: " + suite
        path = base / match[1]
        assert path.resolve().is_relative_to((base / "tests").resolve())
        if suite == "slice":
            cases += [(mode, Path(str(path) + "." + mode + ".json"), path) for mode in ("natural", "stabilized", "sealed")]
        elif suite == "reservoir":
            cases.append(("reservoir", Path(str(path) + ".reservoir.json"), path))
        elif suite == "factory_event":
            cases.append(("monitor", Path(str(path) + ".monitor.json"), path))
        elif suite == "aftermath":
            cases += [(mode, Path(str(path) + "." + mode + ".json"), path) for mode in ("published", "research", "sealed")]
        else:
            cases.append((suite, path, path))
    nonce = uuid.uuid4().hex
    for index, (name, source, writer) in enumerate(cases):
        label = f"{index:02d}-{name}"
        assert source.is_file()
        originals.setdefault(source, fingerprint(source))
        target = base / "tests" / f"cold_start_{nonce}_{index}.json"
        shutil.copy2(source, target)
        original_preferences = writer.with_suffix(".prefs.cfg")
        if original_preferences.exists():
            originals.setdefault(original_preferences, fingerprint(original_preferences))
            shutil.copy2(original_preferences, target.with_suffix(".prefs.cfg"))
        entry = {"case": name, "source": str(source), "source_sha256": originals[source], "runs": []}
        for attempt in (1, 2):
            print(f"READ {label} process {attempt}", flush=True)
            original = json.loads(target.read_text())
            payload = json.loads(original["payload"])
            output = run([str(binary), "--fixed-fps", "60", *( ["--audio-driver", "Dummy"] if args.graphical else ["--headless"]),
                "--", "user://tests/" + target.name], f"read-{label}-{attempt}")
            assert "QA_REPLAY_SUITE=read_snapshot" in output and "Read snapshot:" in output
            pid = int(re.search(r"^COLD_START_PID=(\d+)$", output, re.M)[1])
            saved = json.loads(target.read_text())
            assert hashlib.sha256(saved["payload"].encode()).hexdigest() == saved["checksum"]
            data = json.loads(saved["payload"])
            assert data["player"]["x"] > payload["player"]["x"] + 10, "Normal exit did not save actual movement"
            captures = []
            for value in re.findall(r"^QA_CAPTURE=(.+)$", output, re.M):
                path = Path(value)
                assert path.resolve().is_relative_to((base / "tests").resolve()) and path.is_file()
                destination = folder / "captures" / f"{label}-{attempt}.png"
                destination.parent.mkdir(exist_ok=True)
                shutil.copy2(path, destination)
                captures.append(str(destination.relative_to(root)))
            assert not args.graphical or captures
            summary = re.search(r"(\d+) checks, (\d+) failures", output)
            entry["runs"].append({"pid": pid, "checks": int(summary[1]), "captures": captures,
                "saved_position": data["player"], "save_sha256": fingerprint(target)})
        assert entry["runs"][0]["pid"] != entry["runs"][1]["pid"]
        report["cases"].append(entry)
finally:
    launch.cleanup()
    assert before == [fingerprint(path) for path in protected], "Default/manual QA progress or settings changed"
    assert all(fingerprint(path) == value for path, value in originals.items()), "An original writer fixture was modified"
report["protected_files_unchanged"] = True
report["original_fixtures_unchanged"] = True
(folder / f"report-{report['mode']}.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
print(f"Cold starts: {len(cases)} cases, {2 * len(cases)} independent release processes; normal close/reopen and original-file protection passed.")
