"""Build an isolated playtest app. Run separately from other same-name macOS exports."""
from pathlib import Path
import argparse
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--replay", choices=["map", "journal", "aftermath", "campaign", "marker_edges", "camera_frame", "road_restore", "transit", "documents", "report_evidence", "typography", "prompts", "weight_visual", "gate_visual", "service_event", "factory_event", "ui", "modal_flow", "district_scene", "trees", "residents", "props", "buildings", "exploration_hints", "tool_preview", "interaction_focus", "art_preview", "read_snapshot"], help="Embed a test suite as the release app's main loop")
args = parser.parse_args()
output = root / (f"exports/replay/{args.replay}" if args.replay else "exports/qa")
output.mkdir(parents=True, exist_ok=True)
package = output / "YiyuInvestigation-QA-macOS.zip"
log_path = output / "export.log"

with tempfile.TemporaryDirectory(prefix="yichanglu_qa_") as temp:
    stage = Path(temp) / "project"
    staged_package = Path(temp) / "QA.zip"
    excluded = [".git", ".godot", "exports", "artifacts", "tools", "docs", ".DS_Store"]
    if not args.replay:
        excluded.append("tests")
    shutil.copytree(root, stage, ignore=shutil.ignore_patterns(*excluded))
    preset = stage / "export_presets.cfg"
    text = preset.read_text()
    version = re.search(r'^config/version="([^"]+)"$', (stage / "project.godot").read_text(), re.M)
    assert version is not None, "Project version must be visible in the app"
    for field in ("short_version", "version"):
        assert f'application/{field}="{version[1]}"' in text, "Project and bundle versions differ"
    assert text.count('custom_features=""') == 1
    assert text.count('application/bundle_identifier="org.yichanglu.investigation.prototype"') == 1
    text = text.replace('custom_features=""', 'custom_features="qa_profile"')
    bundle_id = "org.yichanglu.investigation.qa" + (f".replay.{args.replay.replace('_', '-')}" if args.replay else "")
    text = text.replace('application/bundle_identifier="org.yichanglu.investigation.prototype"',
                        f'application/bundle_identifier="{bundle_id}"')
    if args.replay:
        text = text.replace('exclude_filter="tests/*,', 'exclude_filter="')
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
        (stage / "tests/qa_replay_entry.gd").write_text(runner)
    preset.write_text(text)
    with log_path.open("w") as log:
        # macOS 导出器按项目名共用系统临时目录；须与普通发行串行执行。
        for arguments in (("--import",), ("--export-release", "macOS", str(staged_package))):
            subprocess.run(["godot", "--headless", "--path", str(stage), *arguments],
                           stdout=log, stderr=subprocess.STDOUT, check=True, timeout=180)
    content = log_path.read_text()
    assert "ERROR:" not in content and "SCRIPT ERROR:" not in content, content[-3000:]
    shutil.copy2(staged_package, package)

subprocess.run(["ditto", "-x", "-k", str(package), str(output / "macOS")], check=True)
print(f"QA app: {output / 'macOS/异域调查录 · 规则小样.app'}")
print(f"Embedded release replay: {args.replay}; unique user://tests/ fixtures" if args.replay else
      "Feature qa_profile; saves only to user://tests/release_playtest_v09.json")
