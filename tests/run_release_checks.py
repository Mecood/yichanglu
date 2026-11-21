"""Run embedded release replays without desktop input; --graphical also saves engine-rendered frames."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("suites", nargs="*", default=["map"], choices=["chapter_one", "experience_polish", "mainline_release", "mainline_opening", "map", "journal", "aftermath", "campaign", "marker_edges", "camera_frame", "road_restore", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "service_event", "factory_event", "ui", "modal_flow", "district_scene", "trees", "residents", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "art_preview", "representative_slice", "dialogue_ui", "scene_layout", "workshop_layout", "workshop_plate", "courtyard_access"])
parser.add_argument("--graphical", action="store_true")
parser.add_argument("--opening", action="store_true", help="Check the current-version mainline-opening replay")
parser.add_argument("--resume-file", help="Independent mainline_release continue, restricted to its isolated QA files")
parser.add_argument("--attempt", help="Read the opening replay from attempts/<name>")
args = parser.parse_args()
if args.attempt and (not args.opening or not re.fullmatch(r"[a-z0-9][a-z0-9-]{0,47}", args.attempt)):
    parser.error("--attempt requires --opening and a short lowercase name")
if args.opening and args.suites not in (["mainline_opening"], ["mainline_release"], ["experience_polish"], ["chapter_one"]):
    parser.error("--opening requires mainline_opening, mainline_release, experience_polish or chapter_one")
if args.resume_file and (not args.opening or args.suites not in (["mainline_release"], ["experience_polish"], ["chapter_one"]) or not re.fullmatch(r"user://tests/mainline_release_[A-Za-z0-9_-]+\.json", args.resume_file)):
    parser.error("--resume-file requires an isolated mainline_release QA file")
if args.resume_file and args.suites == ["chapter_one"] and not args.resume_file.endswith("-chapter-one-closed.json"):
    parser.error("chapter_one requires the actual final chapter checkpoint")
if any(s in args.suites for s in ["mainline_opening", "mainline_release", "experience_polish", "chapter_one"]) and not args.opening:
    parser.error("mainline_opening requires --opening")
root = Path(__file__).resolve().parent.parent
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
base = Path.home() / "Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样"
protected = [base / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]
protected += [base / "tests" / name for name in ("release_playtest_v09.json", "release_playtest_v09.json.bak", "release_playtest_v09.prefs.cfg")]
if args.opening:
    for app_name in ("异域调查录 · 山口片段", "异域调查录 · 主线开篇候选"):
        protected += [base.parent / app_name / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]
    base = base.parent / "异域调查录 · 主线开篇回放"

def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None

before = [fingerprint(path) for path in protected]
resume_source = base / args.resume_file.removeprefix("user://") if args.resume_file else None
resume_before = fingerprint(resume_source) if resume_source else None
if resume_source:
    assert resume_before is not None, "Explicit QA checkpoint must exist before launch"
try:
    for suite in args.suites:
        folder = root / f"exports/replay/{suite}"
        if args.opening:
            folder = root / f"exports/opening-v{version}-candidate/replay/{suite}"
        if args.attempt:
            folder = root / f"exports/opening-v{version}-candidate/attempts/{args.attempt}/replay/{suite}"
        app = folder / "macOS" / ("异域调查录 · 主线开篇回放.app" if args.opening else "异域调查录 · 规则小样.app")
        info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
        assert info["CFBundleIdentifier"] == ("org.yichanglu.investigation.opening.replay.mainline-opening" if args.opening else f"org.yichanglu.investigation.qa.replay.{suite.replace('_', '-')}")
        assert info["CFBundleShortVersionString"] == info["CFBundleVersion"] == version
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
        mode = ("cold-" if args.resume_file else "") + ("graphical" if args.graphical else "headless")
        log = folder / f"replay-{mode}.log"
        if args.opening:
            assert not log.exists() and not (folder / f"report-{mode}.json").exists(), "Preserve existing candidate evidence; choose a new candidate directory before rerunning"
        command = [str(app / "Contents/MacOS" / info["CFBundleExecutable"]), "--fixed-fps", "60", "--log-file", str(log)]
        command += ["--audio-driver", "Dummy"] if args.graphical else ["--headless"]
        if args.resume_file:
            command += (["--", "--checkpoint-file=" + args.resume_file, "--checkpoint-state=chapter-one-closed"]
                        if suite == "chapter_one" else ["--", "--resume-file=" + args.resume_file])
        with tempfile.TemporaryDirectory(prefix="yichanglu_release_launch_") as launch:
            result = subprocess.run(command, cwd=launch if args.opening else None, capture_output=True, text=True, timeout=1000 if suite == "chapter_one" else 650 if suite == "experience_polish" else 400)
        output = result.stdout + result.stderr
        log.write_text(output)
        print(output, end="", flush=True)
        assert result.returncode == 0, f"Replay failed: {suite}, exit {result.returncode}"
        assert f"QA_REPLAY_SUITE={suite}" in output, "Embedded replay did not start"
        assert not re.search(r"(?:SCRIPT ERROR|ERROR):|ObjectDB instances were leaked|Leaked instance:", output), "Engine error in replay"
        summary = re.search((r"Chapter one cold chapter-one-closed: (\d+) checks, (\d+) failures" if args.resume_file else
                             r"Chapter one full newgame: (\d+) checks, (\d+) failures") if suite == "chapter_one" else
                            r"(\d+) checks, (\d+) failures", output)
        assert summary and int(summary[1]) > 0 and int(summary[2]) == 0, "Missing successful replay summary"
        captures = []
        for path in re.findall(r"^QA_CAPTURE=(.+)$", output, re.M):
            source = Path(path)
            assert source.is_relative_to(base / "tests") and source.is_file(), "Capture must be in the isolated test directory"
            target = folder / "captures" / source.name
            target.parent.mkdir(exist_ok=True)
            assert not args.opening or not target.exists(), "Preserve prior capture evidence"
            shutil.copy2(source, target)
            if source.with_suffix(".json").is_file():
                shutil.copy2(source.with_suffix(".json"), target.with_suffix(".json"))
            captures.append(str(target.relative_to(root)))
        assert not args.graphical or captures, "Graphical replay produced no frames"
        checkpoints = []
        checkpoint_marker = "CHAPTER_CHECKPOINT" if suite == "chapter_one" else "QA_CHECKPOINT"
        for value in re.findall(r"^" + checkpoint_marker + r"=(.+)$", output, re.M):
            source = Path(value)
            assert source.is_relative_to(base / "tests") and source.name.startswith("mainline_release_") and source.is_file()
            assert suite != "chapter_one" or source.name.endswith("-chapter-one-closed.json"), "Must use actual chapter completion"
            target = folder / "checkpoints" / source.name
            target.parent.mkdir(exist_ok=True)
            assert not target.exists(), "Preserve prior checkpoint evidence"
            shutil.copy2(source, target)
            checkpoints.append({"qa_path": "user://" + source.relative_to(base).as_posix(), "copy": str(target.relative_to(root)), "sha256": fingerprint(source)})
        if suite == "chapter_one":
            assert len(checkpoints) == (0 if args.resume_file else 1), "Exactly one final chapter checkpoint from the fresh full route"
        (folder / f"report-{mode}.json").write_text(json.dumps({"version": version, "suite": suite, "mode": mode,
            "checks": int(summary[1]), "failures": int(summary[2]), "captures": captures, "checkpoints": checkpoints,
            "outside_project_working_directory": bool(args.opening)}, ensure_ascii=False, indent=2))
finally:
    assert before == [fingerprint(path) for path in protected], "Default or manual QA progress/settings changed"
    if resume_source:
        assert fingerprint(resume_source) == resume_before, "Original completed QA source changed"
print("Release replay passed; default and manual QA progress/settings preserved.")
