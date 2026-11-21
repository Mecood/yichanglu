"""Run source regressions, failing on Godot errors even when the engine exits 0."""
import argparse
import os
import pathlib
import re
import select
import signal
import subprocess
import sys
import time

parser = argparse.ArgumentParser()
# Aftermath runs the complete station journey plus the conclusion/revisit checks.
parser.add_argument("suites", nargs="*", default=["mainline_opening", "opening_art", "smoke", "stage_one_slice", "representative_slice", "courtyard_access", "marker_edges", "camera_frame", "road_restore", "playthrough", "slice", "district", "reservoir", "aftermath", "campaign", "dialogue_ui", "ui", "journal", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "preferences", "modal_flow", "lighting", "audio", "map", "residents", "trees", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "service_event", "factory_event", "start_menu_quit", "shutdown", "lead_guidance", "redesign_core"])
parser.add_argument("--graphical", action="store_true")
parser.add_argument("--sent-file", type=pathlib.Path, help="accepted sent-awaiting-reply fixture for contact_reply")
parser.add_argument("--small-window", action="store_true", help="run opening_intro at 960x600 with large text")
args = parser.parse_args()
root = pathlib.Path(__file__).resolve().parent.parent
MAX_OUTPUT_CHARS = 8 * 1024 * 1024
EARLY_STOP = re.compile(r"(?:SCRIPT ERROR|ERROR):|Object was deleted while awaiting a callback\.|ObjectDB instances were leaked|Leaked instance:")
if "contact_reply" in args.suites and (args.sent_file is None or not args.sent_file.is_file()):
    parser.error("contact_reply requires an existing accepted --sent-file checkpoint")
if args.sent_file is not None and "contact_reply" not in args.suites:
    parser.error("--sent-file is only valid with the contact_reply suite")
if args.small_window and args.suites != ["opening_intro"]:
    parser.error("--small-window is only valid with opening_intro")
for suite in args.suites:
    if not re.fullmatch(r"[a-z_]+", suite) or not (root / "tests" / f"{suite}.gd").is_file():
        parser.error(f"Unknown test suite: {suite}")
    contrast = suite == "ui_contrast"
    command = ["godot"] + ([] if args.graphical and not contrast else ["--headless"])
    command += ["--path", str(root), "--script", f"res://tests/{suite}.gd"]
    if suite != "performance":
        command += ["--fixed-fps", "60"]
    if suite == "contact_reply":
        command += ["--", f"--sent-file={args.sent_file.resolve()}"]
    elif suite == "opening_intro" and args.small_window:
        command += ["--", "--small"]
    timeout = 120 if contrast else 400
    process = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
        start_new_session=True,
    )
    output_parts = []
    output_size = 0
    stop_reason = ""

    def stop_process() -> None:
        if process.poll() is not None:
            return
        try:
            os.killpg(process.pid, signal.SIGTERM)
            process.wait(timeout=2)
        except (ProcessLookupError, subprocess.TimeoutExpired):
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass

    started = time.monotonic()
    while True:
        if time.monotonic() - started > timeout:
            stop_reason = f"{suite} timed out"
            stop_process()
            break
        ready, _, _ = select.select([process.stdout], [], [], 0.2)
        if ready:
            line = process.stdout.readline()
            if not line and process.poll() is not None:
                break
            if line:
                print(line, end="", flush=True)
                output_parts.append(line)
                output_size += len(line)
                if EARLY_STOP.search(line):
                    stop_reason = f"{suite} stopped on engine error"
                    stop_process()
                    break
                if output_size > MAX_OUTPUT_CHARS:
                    stop_reason = f"{suite} exceeded {MAX_OUTPUT_CHARS} output characters"
                    stop_process()
                    break
        elif process.poll() is not None:
            break

    if process.stdout is not None:
        remainder = process.stdout.read()
        if remainder:
            print(remainder, end="", flush=True)
            output_parts.append(remainder)
    returncode = process.wait()
    output = "".join(output_parts)
    if stop_reason:
        print(stop_reason, file=sys.stderr)
        sys.exit(124 if "timed out" in stop_reason else 1)
    if returncode or EARLY_STOP.search(output):
        sys.exit(returncode or 1)
