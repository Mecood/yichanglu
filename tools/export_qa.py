"""Build an isolated playtest app. Run separately from other same-name macOS exports."""
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
output = root / "exports/qa"
output.mkdir(parents=True, exist_ok=True)
package = output / "YiyuInvestigation-QA-macOS.zip"
log_path = output / "export.log"

with tempfile.TemporaryDirectory(prefix="yichanglu_qa_") as temp:
    stage = Path(temp) / "project"
    staged_package = Path(temp) / "QA.zip"
    shutil.copytree(root, stage, ignore=shutil.ignore_patterns(
        ".git", ".godot", "exports", "artifacts", "tests", "tools", "docs", ".DS_Store"
    ))
    preset = stage / "export_presets.cfg"
    text = preset.read_text()
    version = re.search(r'^config/version="([^"]+)"$', (stage / "project.godot").read_text(), re.M)
    assert version is not None, "Project version must be visible in the app"
    for field in ("short_version", "version"):
        assert f'application/{field}="{version[1]}"' in text, "Project and bundle versions differ"
    assert text.count('custom_features=""') == 1
    assert text.count('application/bundle_identifier="org.yichanglu.investigation.prototype"') == 1
    text = text.replace('custom_features=""', 'custom_features="qa_profile"')
    text = text.replace('application/bundle_identifier="org.yichanglu.investigation.prototype"',
                        'application/bundle_identifier="org.yichanglu.investigation.qa"')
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
print("Feature qa_profile; saves only to user://tests/release_playtest_v09.json")
