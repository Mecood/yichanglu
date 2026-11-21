# task-018 — 山口切片验收返工：扫频锚点修复 + 铜片可读性 + 覆盖缺口断言

**类型**：缺陷修复 + 定向测试补强（按本 spec 执行，未覆盖处停下来上报）
**背景**：task-017 独立验收结论"不通过"——43 套件全绿但 stage_one_slice 缺少对数项已交付机制的直接断言，且铜片拾取在真机上难发现。本任务修两处真实缺陷并把断言补齐。
**工作目录**：`/Users/products/code/yichanglu/yiyu_diaochalu_project_pack`，Godot 4.7.2（`godot` 在 PATH）。

---

## 改动一（真实缺陷）：探测仪扫频到不了脉络/暗线

**问题**：`scripts/perception_system.gd` `scan()` 用 `node.global_position.distance_to(origin) <= radius` 门控 `scan_reveal`。`RoadAnomaly` 与 `District` 两个节点都在原点 (0,0)（见 `scenes/main.tscn`），任何扫频原点到 (0,0) 的距离都超过 360，导致 `road.scan_left` / `district.scan_left` 永远为 0——扫频永远照不出道路相位脉络和车间暗线，只有 `ThreatEntity`（有真实位置）能被揭示。探测仪的核心用途实际失效。

**修法（锚点机制，约 20–30 行）**：

1. `scripts/perception_system.gd` `scan()` 中，对每个 `occult_reveal` 组成员：若它有 `occult_anchor_points()` 方法（返回 `Array[Vector2]`），改为"任一锚点到 origin 距离 ≤ radius 即调用 `scan_reveal`"；没有该方法的成员保持原有的 `global_position` 距离判定（`ThreatEntity` 不改）。
2. `scripts/road_anomaly.gd` 新增：
   ```gdscript
   func occult_anchor_points() -> Array[Vector2]:
       var points: Array[Vector2] = []
       points.assign(MOUTHS.values())
       return points
   ```
3. `scripts/district.gd` 新增 `occult_anchor_points()`，锚点取 `POINTS.factory_A`、`POINTS.factory_B`、`POINTS.factory_lamp`、`hoist.winch.global_position`（绞盘实际位置，东间）。
4. 不要改 `scans.append` 波纹表现、`scan_cooldown`、半径与 `reveal_seconds` 数值。

## 改动二（UX 缺陷）：铜片拾取提示被信标回收遮挡

**问题**：`scripts/main.gd::_interaction_target()` 先查 `markers.nearest_marker()` 再查 `_nearby_activity()`。压制裂隙后玩家站在锚定信标旁，`E` 提示永远显示"回收标记 N"而看不到"拾取石槽裂缝中的青铜残片"；回放里 `_interact_at` 靠"连按两次 E"绕过，真实玩家可能直接收回信标走人、漏掉首件奇物。

**修法**：在 `markers.nearest_marker()` 早退之前插入优先分支——仅当 `world.nearby_activity(player.position) == "copper_shard"` 时直接返回该活动目标（形状与现有 activity 分支一致：`{"kind": "activity", "id": ..., "label": _activity_name(id), "bounds": _activity_bounds(id)}`）。
- `EnvironmentProp.can_interact` 本身按 `present` 门控，未压制时不会命中，无需再查 `present`。
- 只给 `copper_shard` 这个一次性奇物拾取让路，其他活动与标记的原有顺序一律不动。

## 改动三（可读性）：压制后铜片在暗地面看不清

`scripts/world.gd`：

1. `_draw_prop` 的 `"copper_shard"` 分支：把 `SHARD_ICON` 绘制矩形从 `Rect2(-11, -13, 22, 22)` 放大到约 `Rect2(-14, -16, 28, 28)`（中心与脚点不变）。
2. 图标背后加柔和的冷青光晕：1–2 圈低透明度青色（建议 `#7fd6d0`，alpha 约 0.10–0.18）`draw_circle`，半径约 18–26，透明度随相位缓慢呼吸。
3. 呼吸相位：在 world 现有的 `_process`/`fog_phase` 模式旁加 `shard_phase += delta`；`props.copper_shard.present` 为真时对该 prop 每帧 `queue_redraw()`。`Art.reduced_motion` 为真时不推进相位也不重绘（光晕常亮静止）。
4. 光晕只为可读性服务，不加碰撞、不改 bounds、不改 `ACTIVITIES.copper_shard` 坐标与 `ACTIVITY_NAMES` 文案。

## 改动四（断言补强）：`tests/stage_one_slice.gd` 沿现有路线插入

在现有回放的自然节点追加 `_check`，不改路线顺序、不瞬移：

1. **监测点冷影与灵视脉络**（首次走到监测点、跨线之前，即当前 `_depot_to_monitor()` 之后附近）：
   - `_check(is_instance_valid(game.world.post_shade) and game.world.post_shade.state != "disperse", "监测点东侧林地有徘徊冷影")`
   - `Input.action_press("spirit_sight")`，`await _frames(5)` 后断言 `game.world.post_shade.reveal > 0.9`（灵视显形）且 `game.road.reveal > 0.9`（相位脉络显出）；随后 `Input.action_release("spirit_sight")` 并 `await _frames(3)`。
2. **按 2 键直接扫频**（同在监测点，且 `not game.player_has_spatial_meter` 成立时；先断言该标记为假再按）：
   - `_key(KEY_2)`、`await _frames(3)` 后断言 `game.perception.scan_cooldown > 0.0`（扫频实际放出）且 `game.road.scan_left > 0.0`（改动一生效：锚点在半径内）。若断言 `road.scan_left` 时窗口已过（`reveal_seconds` 默认 2.5 秒 ≈ 150 帧，正常不会过），按实际帧数如实断言。
3. **车间暗线显形**（进入停工车间后、熄灯联动验证期间）：
   - `spirit_sight` 按住数帧，断言 `game.district.reveal > 0.9`；松开。
   - 再按 `KEY_2`（注意与第 2 点的 4 秒冷却间隔，必要时先 `_frames` 等到 `scan_cooldown <= 0`），断言 `game.district.scan_left > 0.0`。
4. **反噬波**：现有"亮 B 强行绞盘触发反噬且不提升"处，追加 `_check(game.district.backlash_left > 0.0, ...)` 与 `_check(not game.perception.scans.is_empty(), ...)`（`_on_backlash` 会压入一条 140 半径波纹）。
5. **林岚三阶段**（吊箱取件后、存档往返段之前新增一小段真实走位）：
   - 走到 `game.district.resident_body.global_position` 旁（参照 `tests/slice.gd::_interact_at` 对 `resident_bodies` 组的让位逻辑），按 E 打开对话；断言 `game.dialogue.visible`。
   - 此时路线状态：`met_lan` 刚置真、`archive_found` 为假、`document_1` 未读（切片不读路牌）→ 断言 `game.district.lan_stage() == "A"`，且 `game.dialogue.topics` 里存在"问问老陈是怎么出事的"选项（找按钮用 `slice.gd::_activity_button(prefix)`）。
   - 关闭对话后走到 `game.district.POINTS.factory_archive`(868,177) 按 E 读值班簿（断言 `game.district.archive_found`），回到林岚处再开对话 → 断言 `lan_stage() == "B"`，且选项含"说清老陈在铁门里的呼救与异常路线"。
   - 选择"把老陈的怀表交给林岚"选项（`_activity_button` + `_click_button`），断言 `game.district.watch_returned` 与 `lan_stage() == "C"`，且选项含"转述老陈最后叮嘱的话"。对话结束用 Esc/继续键如实退出。
   - 若实现中发现此时 `document_1` 已存在或 `archive_found` 已真导致首谈就是 "B"，如实断言实际阶段并在 report.md 说明；不得为凑阶段改路线外状态。
6. **HUD 线索与路牌文案**：
   - 离开清点间抵达据点时断言 `game._current_lead().short` 非空（具体措辞以 `main.gd::_current_lead` 现状为准，可参照 `tests/lead_guidance.gd` 的期望）；裂隙压制并拾取铜片后再断言一次 lead 非空且指向下一目标。
   - 路牌：读取 `world.SIGN_TEXT[1]`（监测点侧路牌，坐标 (1970,570)，顺路可按 E 读或直接断言常量文本），断言其中是重构后新文案（参照 `docs/narrative-redesign-2026-11-21/04_HINTS_AND_INTUITION.md` 的措辞），且不含旧版"请记录/请使用工具"式任务指令剧透措辞——以实际文本如实断言，不写死整句。
7. **铜片提示优先**（改动二的断言）：裂隙压制后信标仍在 95px 内、走到 `world.ACTIVITIES.copper_shard` 时，先断言 `game._interaction_target().get("id") == "copper_shard"` 再按 E 拾取。

## 验收自证（worker 必跑）

```bash
cd /Users/products/code/yichanglu/yiyu_diaochalu_project_pack
python3 tests/run_checks.py stage_one_slice district redesign_core factory_event smoke
```

报每条套件的 N/失败数；`stage_one_slice` 必须 0 失败。若断言补强牵动了其他套件的预期（如 `_interact_at` 的 marker_first 分支变化），如实更新并在报告说明。

## 边界与纪律

- 不改存档格式与字段、不改机关规则与数值（PUSH_RANGE、cooldown、半径等）、不改 `scenes/main.tscn`。
- 除 `tests/stage_one_slice.gd` 外不动其他测试文件；除 spec 点名的四个脚本外不动生产代码。
- 不 `git commit`、不碰 `exports/`、不导出。
- spec 未覆盖的判断点（如文案措辞分歧、阶段机与路线事实冲突）**停下来上报**，写进 report.md「遗留坑」，不自行脑补。

## 交付物

`tasks/018-scan-shard-fixes/report.md`，四段必填：改了什么 / 决策理由 / 失败路径（试过不行的方案）/ 遗留坑。
