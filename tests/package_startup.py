"""Check the isolated QA release app; never replace or reset a progress file."""
import hashlib
import json
from pathlib import Path
import plistlib
import re
import subprocess

root = Path(__file__).resolve().parent.parent
app = root / "exports/qa/macOS/异域调查录 · 规则小样.app"
info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
version = re.search(r'^config/version="([^"]+)"$', (root / "project.godot").read_text(), re.M)[1]
assert info["CFBundleIdentifier"] == "org.yichanglu.investigation.qa"
assert info["CFBundleShortVersionString"] == info["CFBundleVersion"] == version
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
base = Path.home() / "Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样"
protected = [base / name for name in ("investigation.json", "investigation.json.bak", "investigation.prefs.cfg")]

def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None

before = [fingerprint(path) for path in protected]
qa = base / "tests/release_playtest_v09.json"
previous = qa.read_bytes() if qa.exists() else None
try:
    for frames in (4, 120):
        result = subprocess.run([str(app / "Contents/MacOS" / info["CFBundleExecutable"]),
                                 "--headless", "--verbose", "--quit-after", str(frames)],
                                capture_output=True, text=True, timeout=30)
        output = result.stdout + result.stderr
        (root / f"exports/qa/startup-{frames}.log").write_text(output)
        assert result.returncode == 0, output[-3000:]
        assert not re.search(r"(?:SCRIPT ERROR|ERROR|WARNING):|Leaked instance:", output), output[-3000:]
        wrapper = json.loads(qa.read_text())
        assert hashlib.sha256(wrapper["payload"].encode()).hexdigest() == wrapper["checksum"]
        if previous is not None:
            assert qa.read_bytes() == previous, "Startup must not change existing QA progress"
        else:
            data = json.loads(wrapper["payload"])
            assert (data["player"]["x"], data["player"]["y"]) == (480, 1050)
            assert data["investigation"]["total_passages"] == 0
        previous = qa.read_bytes()
finally:
    assert before == [fingerprint(path) for path in protected], "Default progress/settings changed"
print(f"QA v{version}: signature, bundle, 4/120-frame startup and checksums passed; existing progress preserved.")
