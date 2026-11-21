"""Build an isolated playtest app. Run separately from other same-name macOS exports."""
from pathlib import Path
import argparse
import re
import shutil
import subprocess
import tempfile
import hashlib
import json

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--replay", choices=["chapter_one", "experience_polish", "mainline_release", "mainline_opening", "map", "journal", "aftermath", "campaign", "marker_edges", "camera_frame", "road_restore", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "service_event", "factory_event", "ui", "modal_flow", "district_scene", "trees", "residents", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "art_preview", "read_snapshot", "representative_slice", "dialogue_ui", "scene_layout", "workshop_layout", "workshop_plate", "courtyard_access"], help="Embed a test suite as the release app's main loop")
parser.add_argument("--slice", action="store_true", help="Build the playable mountain slice with a separate app name and save directory")
parser.add_argument("--opening", action="store_true", help="Build the isolated mainline-opening candidate; optionally embed its continuous replay")
parser.add_argument("--attempt", help="New opening replay output below attempts/<name>; never overwrite a prior attempt")
args = parser.parse_args()
if args.attempt and (not args.opening or not args.replay or not re.fullmatch(r"[a-z0-9][a-z0-9-]{0,47}", args.attempt)):
    parser.error("--attempt requires an opening replay and a short lowercase name")
if args.slice and args.replay:
    parser.error("--slice builds the manual app; use --replay representative_slice for the isolated release replay")
if args.opening and args.slice:
    parser.error("--opening and --slice are separate apps")
if args.opening and args.replay not in (None, "mainline_opening", "mainline_release", "experience_polish", "chapter_one"):
    parser.error("--opening only embeds mainline_opening / mainline_release / experience_polish / chapter_one")
if args.replay in ("mainline_opening", "mainline_release", "experience_polish", "chapter_one") and not args.opening:
    parser.error("mainline replays require --opening")
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
output = root / (f"exports/replay/{args.replay}" if args.replay else ("exports/slice" if args.slice else "exports/qa"))
if args.opening:
    output = root / f"exports/opening-v{version}-candidate" / (f"replay/{args.replay}" if args.replay else "manual")
if args.attempt:
    output = root / f"exports/opening-v{version}-candidate/attempts/{args.attempt}/replay/{args.replay}"
output.mkdir(parents=True, exist_ok=not args.opening)
package = output / ("YiyuInvestigation-Slice-macOS.zip" if args.slice else "YiyuInvestigation-QA-macOS.zip")
if args.opening:
    package = output / ("YiyuInvestigation-Opening-Replay-macOS.zip" if args.replay else "YiyuInvestigation-Opening-macOS.zip")
log_path = output / "export.log"

with tempfile.TemporaryDirectory(prefix="yichanglu_qa_") as temp:
    stage = Path(temp) / "project"
    staged_package = Path(temp) / "QA.zip"
    excluded = [".git", ".godot", "exports", "artifacts", "tools", "docs", ".DS_Store"]
    if not args.replay:
        excluded.append("tests")
    shutil.copytree(root, stage, ignore=shutil.ignore_patterns(*excluded))
    if args.replay in ("experience_polish", "chapter_one"):
        # The full replay inherits a checkpoint reader but starts empty; staging must contain no fixtures.
        shutil.rmtree(stage / "tests/fixtures")
    if args.opening:
        files = [root / "project.godot", root / "export_presets.cfg", *sorted((root / "scripts").glob("*.gd"))]
        files += [root / "assets/art/manifest.json", root / "assets/art/PROVENANCE.md", *sorted((root / "assets/art/opening").glob("*.png"))]
        files += [root / "assets/art/dialogue/xu-cheng-v1.png", root / "assets/art/characters/xu-cheng-directions-v1.png"]
        files += [root / "assets/art/ui" / name for name in ("journal-paper-grain-v1.png", "journal-paper-grain-v1.provenance.json", "parchment-scroll-v1.png", "parchment-scroll-v1.provenance.json", "parchment-scroll-v2.png", "parchment-scroll-v2.provenance.json")]
        (output / "source-fingerprints.json").write_text(json.dumps({str(path.relative_to(root)): hashlib.sha256(path.read_bytes()).hexdigest() for path in files}, indent=2) + "\n")
    preset = stage / "export_presets.cfg"
    text = preset.read_text()
    version = re.search(r'^config/version="([^"]+)"$', (stage / "project.godot").read_text(), re.M)
    assert version is not None, "Project version must be visible in the app"
    for field in ("short_version", "version"):
        assert f'application/{field}="{version[1]}"' in text, "Project and bundle versions differ"
    assert text.count('custom_features=""') == 1
    source_bundle = re.search(r'^application/bundle_identifier="([^"]+)"$', text, re.M)[1]
    app_name = "异域调查录 · 山口片段" if args.slice else "异域调查录 · 规则小样"
    if args.opening:
        app_name = "异域调查录 · 主线开篇回放" if args.replay else "异域调查录 · 主线开篇候选"
    project = stage / "project.godot"
    config, count = re.subn(r'^config/name="[^"]+"$', f'config/name="{app_name}"', project.read_text(), flags=re.M)
    assert count == 1
    project.write_text(config)
    if args.opening:
        addon = stage / "addons/retain_parchment_original"
        addon.mkdir(parents=True)
        shutil.copy2(root / "tools/retain_parchment_original.gd", addon / "plugin.gd")
        (addon / "plugin.cfg").write_text('[plugin]\nname="OriginalPaper"\ndescription="Retain accepted parchment original"\nauthor="Yiyu"\nversion="1"\nscript="plugin.gd"\n')
        assert "[editor_plugins]" not in config, "Staging must preserve any existing editor plugins"
        project.write_text(config + '\n[editor_plugins]\nenabled=PackedStringArray("res://addons/retain_parchment_original/plugin.cfg")\n')
        text = text.replace('custom_features=""', 'custom_features="opening_candidate' + (',qa_profile' if args.replay else '') + '"')
    elif not args.slice:
        text = text.replace('custom_features=""', 'custom_features="qa_profile"')
    bundle_id = "org.yichanglu.investigation.slice" if args.slice else "org.yichanglu.investigation.qa" + (f".replay.{args.replay.replace('_', '-')}" if args.replay else "")
    if args.opening:
        bundle_id = "org.yichanglu.investigation.opening." + ("replay.mainline-opening" if args.replay else "candidate")
    text = text.replace(f'application/bundle_identifier="{source_bundle}"',
                        f'application/bundle_identifier="{bundle_id}"')
    if args.replay:
        text = text.replace('exclude_filter="tests/*,', 'exclude_filter="')
        if args.replay in ("experience_polish", "chapter_one"):
            text = text.replace('exclude_filter="', 'exclude_filter="tests/fixtures/*,tests/*.json,tests/*.cfg,tests/*.log,tests/*.bak,')
        if args.replay == "mainline_release":
            text = text.replace('include_filter="', 'include_filter="tests/fixtures/mainline-v052-before-handover.json,')
        project = stage / "project.godot"
        config = project.read_text()
        assert config.count('run/main_scene="res://scenes/main.tscn"') == 1
        config = config.replace('run/main_scene="res://scenes/main.tscn"',
                                'run/main_scene="res://tests/qa_boot.tscn"\nrun/main_loop_type="QAReplay"')
        project.write_text(config)
        (stage / "tests/qa_boot.tscn").write_text('[gd_scene format=3]\n[node name="ReplayBootstrap" type="Node"]\n')
        runner = f'''class_name QAReplay
extends "res://tests/{args.replay}.gd"

func _initialize() -> void:
\tsuper._initialize()
\t_check(not OS.is_debug_build() and not OS.has_feature("editor") and OS.has_feature("qa_profile"), "回放运行在隔离 release 模板中")
\tprint("QA_REPLAY_SUITE={args.replay}")

func _capture(name: String) -> void:
\tif DisplayServer.get_name() == "headless":
\t\treturn
\tplayer.get_node("Camera2D").reset_smoothing()
\tawait process_frame
\tRenderingServer.force_draw(false)
\tvar folder := "user://tests/replay_{args.replay}_%d" % OS.get_process_id()
\tvar error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
\tvar path := folder + "/" + name + ".png"
\t_check(error == OK and root.get_texture().get_image().save_png(path) == OK, "回放截图保存：" + name)
\tprint("QA_CAPTURE=" + ProjectSettings.globalize_path(path))
'''
        if args.replay == "map":
            runner += '''
func _check_detour(area: Node2D, title: String) -> void:
\tawait _capture("route-reservoir-start" if area == game.reservoir else "route-station-start")
\tawait super._check_detour(area, title)
\tawait _capture("route-reservoir" if area == game.reservoir else "route-station")
'''
        if args.replay == "aftermath":
            runner = runner.replace('func _capture(name: String) -> void:\n', 'func _capture(name: String) -> void:\n\tcapture_pending = name\n')
            runner = runner.replace('\tprint("QA_CAPTURE=" + ProjectSettings.globalize_path(path))', '\tprint("QA_CAPTURE=" + ProjectSettings.globalize_path(path))\n\tcapture_pending = ""')
            runner += '''
func _walk_to(target: Vector2, enter_road: bool = false) -> bool:
\tprint("QA_WALK_START=%s from=%s paused=%s" % [target, player.position, paused])
\tvar result: bool = await super._walk_to(target, enter_road)
\tprint("QA_WALK_DONE=%s position=%s ok=%s" % [target, player.position, result])
\treturn result
'''
        if args.replay == "mainline_release":
            runner = runner.replace("await process_frame", "await _frames(3)")
            runner = runner.replace('"user://tests/replay_mainline_release_%d" % OS.get_process_id()', 'fixture_path.get_basename() + "-captures"')
        if args.replay in ("experience_polish", "chapter_one"):
            # Keep the accepted capture assertions/numbered sidecars, including nested choices.
            runner = runner.split("func _capture(name: String) -> void:", 1)[0]
            runner = runner.replace('\tprint("QA_REPLAY_SUITE=', '\tevidence_path = fixture_path.get_basename() + "-captures/"\n\tprint("QA_REPLAY_SUITE=')
        if args.replay == "chapter_one":
            # Rename only the staged cold entry so both accepted routes share one replay app.
            cold = stage / "tests/chapter_one_resume.gd"
            cold_text = cold.read_text()
            assert cold_text.count("func _run() -> void:") == 1
            cold.write_text(cold_text.replace("func _run() -> void:", "func _run_checkpoint() -> void:"))
            runner = runner.replace('extends "res://tests/chapter_one.gd"', 'extends "res://tests/chapter_one_resume.gd"')
            runner += '''
func _run() -> void:
\tif OS.get_cmdline_user_args().has("--checkpoint-state=chapter-one-closed"):
\t\tawait _run_checkpoint()
\telse:
\t\tawait super._run()
'''
        (stage / "tests/qa_replay_entry.gd").write_text(runner)
    if args.opening:
        text = text.replace('exclude_filter="', 'exclude_filter="addons/retain_parchment_original/*,')
    preset.write_text(text)
    with log_path.open("w") as log:
        # macOS 导出器按项目名共用系统临时目录；须与普通发行串行执行。
        for arguments in (("--import",), ("--export-release", "macOS", str(staged_package))):
            subprocess.run(["/opt/homebrew/bin/godot" if args.opening else "godot", "--headless", "--path", str(stage), *arguments],
                           stdout=log, stderr=subprocess.STDOUT, check=True, timeout=180)
            log.flush()
            assert not re.search(r"(?:SCRIPT ERROR|ERROR):|ObjectDB instances were leaked|Leaked instance:", log_path.read_text()), log_path.read_text()[-3000:]
    content = log_path.read_text()
    assert "ERROR:" not in content and "SCRIPT ERROR:" not in content, content[-3000:]
    shutil.copy2(staged_package, package)

subprocess.run(["ditto", "-x", "-k", str(package), str(output / "macOS")], check=True)
print(f"App: {output / 'macOS' / (app_name + '.app')}")
print(f"Embedded release replay: {args.replay}; unique user://tests/ fixtures" if args.replay else
      ("Separate mainline-opening app data; old packages and player saves preserved" if args.opening else
       "Separate mountain-slice app data; existing prototype and manual QA progress preserved" if args.slice else
       "Feature qa_profile; saves only to user://tests/release_playtest_v09.json"))
