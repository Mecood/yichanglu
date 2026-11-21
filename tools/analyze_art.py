"""Read source pixels and write atlas metadata; never modify or export an image."""
from collections import deque
import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEETS = [
    ("slice_props", "slice-props-25d-v1.png", 4, 2, 48),
    ("environment", "environment-25d-v1.png", 4, 4, 48),
    ("investigator", "investigator-25d-v1.png", 4, 4, 96),
    ("investigator_west", "investigator-west-25d-v1.png", 4, 1, 96),
    ("residents", "residents-25d-v1.png", 4, 3, 96),
    ("factory_hoist", "factory-hoist-v1.png", 1, 1, 48),
    ("iron_weight", "iron-weight-v1.png", 1, 1, 48),
    ("weight_rack", "weight-rack-v1.png", 1, 1, 48),
    ("receiver", "receiver-v1.png", 1, 1, 48),
    ("workshop_calibration", "workshop/calibration-kit-v1.png", 2, 2, 48),
    ("workshop_hoist", "workshop/hoist-frame-v1.png", 1, 1, 48),
    ("workshop_controls", "workshop/controls-kit-v1.png", 2, 2, 48),
]


def inspect_sheet(filename, columns, rows, threshold, foot_anchor=False):
    path = ROOT / "assets" / "art" / filename
    image = Image.open(path)
    assert image.mode == "RGBA", f"Missing alpha: {filename}"
    width, height = image.size
    alpha = image.getchannel("A").tobytes()
    assert min(alpha) == 0 and max(alpha) >= 240
    seen = bytearray(width * height)
    slots = {}
    for start, value in enumerate(alpha):
        if value < threshold or seen[start]:
            continue
        queue = deque([start])
        seen[start] = 1
        pixels = []
        while queue:
            point = queue.pop()
            y, x = divmod(point, width)
            pixels.append((x, y))
            for neighbor in (point - 1 if x else -1, point + 1 if x < width - 1 else -1, point - width if y else -1, point + width if y < height - 1 else -1):
                if neighbor >= 0 and not seen[neighbor] and alpha[neighbor] >= threshold:
                    seen[neighbor] = 1
                    queue.append(neighbor)
        if len(pixels) < 1000:
            continue
        center_x = sum(x for x, _ in pixels) / len(pixels)
        center_y = sum(y for _, y in pixels) / len(pixels)
        slot = int(center_y * rows / height) * columns + int(center_x * columns / width)
        if slot in slots and slots[slot][0] >= len(pixels):
            continue
        left = max(0, min(x for x, _ in pixels) - 3)
        top = max(0, min(y for _, y in pixels) - 3)
        right = min(width, max(x for x, _ in pixels) + 4)
        bottom = min(height, max(y for _, y in pixels) + 4)
        head = [x for x, y in pixels if y < top + (bottom - top) * 0.24]
        pivot_x = (sum(head) / len(head) if head else center_x) - left
        feet = [x for x, y in pixels if y >= bottom - (bottom - top) * 0.14]
        foot_x = (sum(feet) / len(feet) if feet else center_x) - left
        slots[slot] = (len(pixels), [left, top, right - left, bottom - top], round(pivot_x, 3), round(foot_x, 3))
    assert set(slots) == set(range(columns * rows)), (filename, sorted(slots))
    result = {
        "path": "assets/art/" + filename,
        "size": [width, height],
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "alpha": [min(alpha), max(alpha)],
        "regions": [slots[index][1] for index in range(columns * rows)],
        "head_pivot_x": [slots[index][2] for index in range(columns * rows)],
        "source": "OpenAI built-in image_gen, original project generation",
        "status": "alpha-and-layout-checked; in-engine review pending",
    }
    if foot_anchor:
        result["foot_pivot_x"] = [slots[index][3] for index in range(columns * rows)]
    return result


manifest = {name: inspect_sheet(filename, columns, rows, threshold, foot_anchor=name in ("residents", "investigator", "investigator_west")) for name, filename, columns, rows, threshold in SHEETS}
# Room kits are composed regions, not uniform sprite grids; preserve source pixels.
room_regions = {
    "room_repair": ("repair-bay-kit-v1.png", [(0, 0, 1000, 1024), (1024, 0, 1536, 550), (1024, 550, 1536, 1024)]),
    "room_repair_low": ("repair-bay-kit-v2.png", [(0, 0, 1000, 1024)]),
    "room_records": ("record-spares-kit-v1.png", [(0, 0, 1080, 1024), (1090, 0, 1536, 1024)]),
    "room_surfaces": ("room-surfaces-kit-v1.png", [(0, 0, 512, 610), (512, 0, 1024, 610), (1024, 0, 1254, 610), (0, 628, 1254, 1254)]),
    "room_architecture": ("workshop-architecture-v2.png", [(0, 0, 1254, 390), (0, 390, 950, 720), (0, 720, 1254, 1254)]),
    "room_workband": ("west-workband-v3.png", [(0, 380, 1536, 970), (0, 380, 475, 970), (475, 380, 1075, 970), (1075, 380, 1536, 970)]),
}
for name, (filename, boxes) in room_regions.items():
    path = ROOT / "assets/art/workshop-room" / filename
    image = Image.open(path)
    assert image.mode == "RGBA" and image.getchannel("A").getextrema()[0] == 0
    regions = []
    for box in boxes:
        crop = image.getchannel("A").crop(box)
        threshold = 100 if name in ("room_architecture", "room_workband") else 15
        bounds = crop.point(lambda value: 255 if value > threshold else 0).getbbox()
        assert bounds, (filename, box)
        left, top, right, bottom = bounds
        left, top = max(box[0], box[0] + left - 3), max(box[1], box[1] + top - 3)
        right, bottom = min(box[2], box[0] + right + 3), min(box[3], box[1] + bottom + 3)
        regions.append([left, top, right - left, bottom - top])
    manifest[name] = {
        "path": str(path.relative_to(ROOT)), "size": list(image.size),
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "alpha": list(image.getchannel("A").getextrema()), "regions": regions,
        "head_pivot_x": [region[2] / 2 for region in regions],
        "prompt": str(path.with_name(path.stem + "-prompt.txt").relative_to(ROOT)),
        "source": "OpenAI built-in image_gen; generated by Codex, 2026-11-14; original PNG unchanged",
        "reference": ["assets/art/environment-25d-v1.png", "assets/art/workshop/calibration-kit-v1.png", "artifacts/workshop-room-2026-11-14/visual-target-v1.png"],
        "status": "alpha-and-region-checked; in-engine review pending",
    }
for name in ("workshop_calibration", "workshop_hoist", "workshop_controls"):
    entry = manifest[name]
    entry["prompt"] = entry["path"].replace(".png", "-prompt.txt")
    entry["reference"] = ["assets/art/environment-25d-v1.png", "assets/art/workshop/calibration-kit-v1.png"] if name != "workshop_calibration" else ["assets/art/environment-25d-v1.png", "assets/art/residents-25d-v1.png"]
    entry["source"] = "OpenAI built-in image_gen; generated by Codex, 2026-11-14; original PNG unchanged"
# The generated resident sheet is S/E/W/N; the game uses S/W/E/N.
order = [row * 4 + column for row in range(3) for column in (0, 2, 1, 3)]
for key in ("regions", "head_pivot_x", "foot_pivot_x"):
    manifest["residents"][key] = [manifest["residents"][key][index] for index in order]
manifest["residents"]["source_column_order"] = ["south", "east", "west", "north"]
for name, filename in (("slice_grass", "slice-grass-25d-v1.png"), ("slice_path", "slice-path-25d-v1.png")):
    path = ROOT / "assets/art" / filename
    image = Image.open(path)
    assert image.width == image.height and image.width <= 2048
    alpha = image.getchannel("A").getextrema() if image.mode == "RGBA" else (255, 255)
    assert alpha == (255, 255), f"Terrain must be opaque: {path}"
    manifest[name] = {"path": str(path.relative_to(ROOT)), "size": list(image.size),
                      "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "alpha": list(alpha),
                      "regions": [[0, 0, image.width, image.height]], "head_pivot_x": [image.width / 2],
                      "source": "OpenAI built-in image_gen; referenced slice visual target",
                      "status": "dimensions-and-opacity-checked; in-engine review pending"}
for person in ("lan", "keeper", "shen"):
    path = ROOT / "assets/art/dialogue" / f"{person}-v1.png"
    image = Image.open(path)
    assert image.mode == "RGBA" and image.size == (1024, 1536)
    alpha = image.getchannel("A").getextrema()
    assert alpha[0] == 0 and alpha[1] >= 240
    manifest["dialogue_" + person] = {
        "path": str(path.relative_to(ROOT)), "size": list(image.size),
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "alpha": list(alpha),
        "prompt": str(path.with_name(f"{person}-v1-prompt.txt").relative_to(ROOT)),
        "reference": "assets/art/residents-25d-v1.png",
        "source": "OpenAI built-in image_gen; generated by Codex, 2026-11-14; original PNG unchanged",
        "status": "alpha-and-layout-checked; in-engine review pending",
    }
path = ROOT / "assets/art/workshop-room/workshop-room-plate-v2.png"
image = Image.open(path)
assert image.mode == "RGB" and image.size == (1536, 1024)
manifest["room_plate"] = {
    "path": str(path.relative_to(ROOT)), "size": list(image.size),
    "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "alpha": [255, 255],
    "regions": [[0, 0, 1536, 1024]], "head_pivot_x": [768],
    "prompt": str(path.with_name(path.stem + "-prompt.txt").relative_to(ROOT)),
    "source": "OpenAI built-in image_gen; Codex original exec-b4703e52-9129-46f0-9a87-523c8eaf0b65.png; original bytes unchanged",
    "reference": "artifacts/workshop-room-2026-11-14/visual-target-v1.png",
    "runtime_rect": [130, 48, 921.6, 614.4],
    "collision_role": "scripts/workshop_room.gd source-UV furniture feet; scripts/district.gd walls/doors; native dynamic mechanisms",
    "status": "in-engine integration reviewed by Codex; user final acceptance pending",
}
previous_path = ROOT / "assets/art/manifest.json"
previous = json.loads(previous_path.read_text()) if previous_path.exists() else {}
if "courtyard_gate" in previous:
    gate = previous["courtyard_gate"]
    source = ROOT / gate["path"]
    assert hashlib.sha256(source.read_bytes()).hexdigest() == gate["sha256"]
    assert list(Image.open(source).size) == gate["size"]
    manifest["courtyard_gate"] = gate

for name, entry in manifest.items():
    old = previous.get(name, {})
    if all(entry.get(key) == old.get(key) for key in ("sha256", "size", "regions", "head_pivot_x", "foot_pivot_x")):
        for key in ("source", "status", "review", "runtime_rect", "collision_role"):
            if key in old:
                entry[key] = old[key]
(ROOT / "assets/art/manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
lines = ["# Generated by tools/analyze_art.py from unchanged source PNGs.", "extends RefCounted", ""]
for name, entry in manifest.items():
    if name.startswith("dialogue_") or name == "courtyard_gate":
        continue
    lines.append(f'const {name.upper()} := preload("res://{entry["path"]}")')
    rects = ", ".join("Rect2(%d, %d, %d, %d)" % tuple(rect) for rect in entry["regions"])
    lines.append(f"const {name.upper()}_REGIONS := [{rects}]")
    lines.append(f"const {name.upper()}_PIVOTS := {entry.get('foot_pivot_x', entry['head_pivot_x'])}")
(ROOT / "scripts/art_regions.gd").write_text("\n".join(lines) + "\n")
for name, entry in manifest.items():
    print(name, entry["size"], len(entry.get("regions", [])), "regions", "alpha", entry["alpha"])
