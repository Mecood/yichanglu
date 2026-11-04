# 锁屏时继续开发与自动试玩

2026-10-30，在本机 Godot 4.7.2 / macOS / Apple M4 实测。

## 验证方式
锁屏阻止 CUA 的原生桌面输入，但不阻止本机 Godot 运行游戏内输入回放和导出视口画面。电脑需保持开机、未进入睡眠；不用关闭锁屏或修改认证保护。

- 无图形回归：运行真实场景和物理步进，检查规则、碰撞、数据与保存。
- 图形回归：游戏自己向视口发送输入，GPU 绘制画面，由引擎保存 PNG，再离线审阅。
- 发行模板回放：在临时项目副本中，把既有测试套件设为自定义 SceneTree 主循环，使用空启动场景，编译进单独 release 测试包；测试自行实例化当前游戏场景。不会依赖编辑器的 `--script` 覆盖能力。

各阶段可据上述自动试玩与画面复查继续推进。原生 OS 键鼠分发、窗口管理、输入法及主观音箱/耳机听感，解锁后再集中复查；不能把引擎输入回放冒称为真人试玩或 OS 输入实测。

## 运行
在项目目录依次构建，避免 Godot 同名 macOS 导出共享临时目录发生冲突；图形回放也按套件顺序运行，便于定位等待点：

```sh
python3 tools/export_qa.py --replay map
python3 tools/export_qa.py --replay journal
python3 tools/export_qa.py --replay aftermath
python3 tools/export_qa.py --replay campaign
python3 tools/export_qa.py --replay marker_edges
python3 tools/export_qa.py --replay camera_frame
python3 tools/export_qa.py --replay transit
python3 tools/export_qa.py --replay documents
python3 tools/export_qa.py --replay report_evidence
python3 tools/export_qa.py --replay typography
python3 tools/export_qa.py --replay prompts
python3 tools/export_qa.py --replay weight_visual
python3 tools/export_qa.py --replay gate_visual

# 三套发行模板图形回放，自动结束并保存画面
python3 tests/run_release_checks.py map journal aftermath --graphical
python3 tests/run_release_checks.py campaign --graphical
python3 tests/run_release_checks.py marker_edges camera_frame --graphical

# 无图形发行模板回放（默认 map）
python3 tests/run_release_checks.py map

# 原有源码全套回归
python3 tests/run_checks.py
```

当前发行回放支持 map、journal、aftermath、transit（道路转场与暂停/字号恢复）、documents（现场纸本阅读）、report_evidence（先读接收端到终章、旧正文重读与两端对照）、typography（发行模板中文断行、正常/大字与两种窗口的实际字符位置）、prompts（新开局两地区设备提示/实际操作/重载）、weight_visual（配重取放/四方向移动/重载/重开及画面）、gate_visual（三地区四处闸门开闭/防夹/永久固定及画面）。普通交付应用保持原启动入口；自动主循环和测试脚本仅进入临时构建的 replay 包。未带 `--replay` 时，`tools/export_qa.py` 仍生成普通可手动试玩的 QA 包。

## 证据与保护

独立进程续玩另用 `python3 tools/export_qa.py --replay read_snapshot` 构建，再运行 `python3 tests/run_release_resume.py --graphical`。运行器先通过七个既有真实流程取得 11 组存档，只复制原文件，不合并状态；每份副本在工程目录外启动两次发行程序，实际点击继续、移动、切换手电和选择工具，通过窗口关闭信号保存，再由下一进程继续。研究方案另实际发送脉冲后立即退出，确认没有补写尚未抵达的结果。报告和 22 张画面在 `exports/cold_start/`；原流程存档、偏好及六份玩家/手动 QA 文件均检查前后指纹。发行版不依赖外部 `--script`；引擎窗口关闭信号仍不等于原生窗口管理测试。

- `exports/replay/<suite>/replay-graphical.log`：输入流程、断言结果和截图路径。
- `exports/replay/<suite>/report-graphical.json`：版本、套件、检查数和本次画面清单。
- `exports/replay/<suite>/captures/`：当前回放的引擎画面。
- 启动时检查 bundle ID、两处版本、本地签名；测试额外断言自身处于非编辑器的 release 模板。退出码、脚本错误和 ObjectDB 泄漏均会使运行失败，图形回放没有画面也会失败。
- 逻辑测试用唯一 `user://tests/run_<pid>_<ticks>.json`，截图也在 `user://tests/`，不写只读 PCK。运行器比较默认调查、备份、设置及原手动 QA 进度的前后指纹。

地图回放包含显式准备的路线状态，再以游戏输入实际走完闭闸绕行；排版回放有合成长文本。剧情回放包含完整路线和独立边界布置。campaign 则从全新调查连续取得工厂/检修笼奖励、制作与安装工具，走道路和两端报告、三地区及三方案，不合并存档、不调用状态布置。它会正常保存并重新创建场景继续，不冒称每次继续都重启了操作系统进程。这些检查不能累加当作不同玩家，也不把布置状态说成实际取得奖励。

## 本次实测
CUA 在回放前后仍报告 Mac 锁屏；同一期间源码地图图形检查 28 项通过，发行模板地图无图形 25 项、最终图形 33 项通过。最终地图图形回放保存 8 张画面，包含两条闭闸绕行的出发/到达现场；记录页图形回放 25 项、2 张画面，三地区结论图形回放 253 项、19 张画面，均通过。29 张 PNG 尺寸和非空画面检查通过，并抽看了地图、绕行指示、记录页与小字交接单的实际像素。

本方法不证明外部玩家理解率、乐趣、真实帧率或主观听感；固定帧回放也不用于性能承诺。


## 2026-11-03 静止界面截图修正
原实现等待 `RenderingServer.frame_post_draw`；本次源码图形回放在暂停的人物对话处复现超时，发行模板也在水库阶段超时（早期重写截图方法未保留 pending 名称，定位信息较弱）。改为等待布局帧后调用 `RenderingServer.force_draw(false)`，主动绘制视口再读 PNG；不等待锁屏/遮挡时可能停止的窗口重绘。源码完整结论图形回放随后 258 项通过。回放包保留截图等待名及步行起止日志，供超时诊断；不通过提高时限或跳过画面判通过。

修正后的最终 release 结论图形 259、无图形 240，文档图形 35 项全部通过；22 张图片有效并审阅关键像素。普通 v0.13 应用另输出五帧启动图。图形等待问题未再阻断这两套完整回放；原生 OS 输入和主观听感的边界保持。


回放套件含下划线时，目录和套件名维持原名，macOS bundle ID 用连字符（例如 weight_visual 对应 `.replay.weight-visual`）。原先直接把下划线放入 bundle ID 会被 Godot 拒绝导出，已在构建及验包两端统一规范；不改普通游戏和手动 QA 的标识。


2026-11-03 v0.18 扩展 gate_visual：同一三地区实际输入路线另走过贴地接收盘，以真实视口中心像素核对五处未响应/响应/过期，并区分门被固定、防夹与撑杆时接收盘仍然熄灭。最新源码 82/134、release 图形 135 项与 16 张画面通过；测试统计包含原门态用例。两岸西台新观察路线先回桥面，再水平走，避开实际桥下水域，不绕过水域碰撞。原生 OS 复核另记 TEST_REPORT，不混入回放计数。


2026-11-03 v0.19：report_evidence 新开局先读旧接收箱，走长堤与校准站绕行取得发送簿，覆盖仅有旧信/亲自见人/两端纸本核对、重读/保存继续、旧版正文不自动获得新端号；最终 77/81、release 82 项和 4 张图通过。aftermath 保留原三个方案，再实际回访旧建筑和据点交接，262/283、release 284 项和 21 张图通过。25 张最终发行图与原生键鼠回访的证据分开记录，不累计为玩家样本。


2026-11-03 v0.20：增加 typography。它明确准备排版正文和对话样本，不当作完整故事路线；直接读取实际 Label 字符边界和 RichTextLabel 行范围，检查闭合标点行首、可容纳编号同一行、原文/保存内容不变及返回可见性。源码 41 项通过，但原导出设置的 release 42 项中复现 12 项失败。启用引擎随包断行数据后，release 无图形 42 / 图形 52 项、10 张图通过；日志 PACKED_DATA=true 证明 PCK 内存在数据文件。CJK_SUPPORT_REQUIRED 表示该语言需要支持数据，并非数据已加载的标志。完整 aftermath release 284 项、21 张图再次通过，普通应用与原生 QA 的复核另记 TEST_REPORT。


2026-11-03 v0.20 campaign：从新调查连续取得工厂记录器/监测台与检修笼接收头/远距仪器，再实际走道路、两端报告、三个方案和三位换岗居民便车、封存后回访及保存继续。源码 183/190、release 184/191 项通过，7 张最终发行图有效。该套件没有边界状态布置或分段样本合并；继续由真实存档重建场景，原生 OS 重启另有历史测试，不能混称。普通与手动 QA 进度/设置指纹保留。


2026-11-04 v0.22 marker_edges：新开局实际步行复现西边，其他地区/边界为明确的独立布置。每次布置后同步摄像机，断言目标仍在真实视口内，再以鼠标放置并保存/回收。原 70 项用例复现 26 失败，修复并增加 13 项视口坐标检查后，源码 83/86、release 84/87 与三张图通过。拒绝不可行走窄空隙，正常邻位不受影响；未修改 SaveStore 的校验。HUD 在最南边遮住人物另记待修，不把保存回归当画面全部合格。


2026-11-04 v0.23 camera_frame：通过实际视口/Control 矩形检验人物与鼠标目标无遮挡，覆盖三地、两窗口、两字号、四角和远距标记，实际放置并走近回收；另有新开局步行至南边及连续移动，边角组合为明确布置。源码 446/450、release 447/451 与四张图通过。固定模拟帧步 30/120 仅验证时步变化下的相同行为，不作为真实 FPS。当前 campaign release 184/191 与七图再次通过，默认与手动 QA 文件指纹保留；这些不新增原生 OS 输入或听感证据。
