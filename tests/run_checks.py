"""Run source regressions, failing on Godot errors even when the engine exits 0."""
import argparse
import pathlib
import re
import subprocess
import sys

parser = argparse.ArgumentParser()
# Aftermath runs the complete station journey plus the conclusion/revisit checks.
parser.add_argument("suites", nargs="*", default=["smoke", "marker_edges", "camera_frame", "road_restore", "playthrough", "slice", "district", "reservoir", "aftermath", "campaign", "ui", "journal", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "preferences", "modal_flow", "lighting", "audio", "map", "residents", "trees", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "service_event", "factory_event", "start_menu_quit", "shutdown"])
parser.add_argument("--graphical", action="store_true")
args = parser.parse_args()
root = pathlib.Path(__file__).resolve().parent.parent
for suite in args.suites:
    if not re.fullmatch(r"[a-z_]+", suite) or not (root / "tests" / f"{suite}.gd").is_file():
        parser.error(f"Unknown test suite: {suite}")
    command = ["godot"] + ([] if args.graphical else ["--headless"])
    command += ["--path", str(root), "--script", f"res://tests/{suite}.gd"]
    if suite != "performance":
        command += ["--fixed-fps", "60"]
    result = subprocess.run(command, capture_output=True, text=True, timeout=400)
    output = result.stdout + result.stderr
    print(output, end="", flush=True)
    if result.returncode or re.search(r"(?:SCRIPT ERROR|ERROR):|ObjectDB instances were leaked|Leaked instance:", output):
        sys.exit(result.returncode or 1)
