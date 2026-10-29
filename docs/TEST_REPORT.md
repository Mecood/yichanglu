# 短试玩自测报告 v0.3

日期：2026-10-30（Asia/Shanghai）
环境：Godot 4.7.2.stable.official.ed1daf0bf，macOS，Apple M4，Compatibility 渲染。

## 结果
| 检查 | 结果 |
| --- | --- |
| 原有移动、规则、标记、日志、重开回归 | 137 项，0 失败 |
| 直接调查后再探索设备棚、制作 | 无图形 37 项；图形 51 项；均 0 失败 |
| 先制作、再调查、处理切换与存档异常 | 无图形 85 项；图形 91 项；均 0 失败 |
| 独立 Godot 进程读取 natural / stabilized / sealed | 8 / 9 / 8 项；均 0 失败 |
| 正常关闭窗口时保存最后步行位置 | 2 项，0 失败 |
| macOS Release 导出与代码签名校验 | 通过 |
| 导出应用无图形启动 120 帧、图形渲染 5 帧 | 退出码 0，日志无脚本错误；已查看实际渲染图 |

图形检查包含截图保存断言，各轮存在复用，不能累计当作独立玩家样本。技术自测不证明乐趣和目标时长。

## 两条路线
1. 直接路线：出生放标记 → 普通山路到 M → 开灯回 B → 回收原标记 → B 返回 M → 关灯到 O → 读取记录 → 返回 M。此时没有测距器，仍可完成目标。随后走 F 取件、回工作台制作，验证后置制作有效。
2. 仪器路线：先 F 取件 → B 工作台组装 → M 开/关灯测量两种特征 → 关灯到 O → 读取记录 → 返回 M，再开灯回 B。工具在通行前即可提供空间特征，未到访时不显示未知出口地名。
3. 两条路线均使用真实角色移动、键盘事件和按钮点击，未用直接摆位跳过完整路线；独立边界回归另外使用摆位隔离条件。

## 世界处理
- 未取得记录不能领取组件；材料、制作与组件领取重复操作均不重复发放。
- 稳定后 M 开灯也到 O，原 M→B 快捷路消失；B/O 返回不变。
- 封闭后实体围挡阻挡角色跨线，仪器显示通路关闭，普通山路仍能返回据点。
- 拆除返还同一个组件并恢复自然规则。稳定结果不混入自然规则的条件实验计数。
- 在控制箱附近放标记时，E 按现有规则优先回收，再按 E 使用设施；测试按该实际交互执行。

## 存档与继续
- 三种入口状态逐一保存、销毁旧场景、显示继续界面、点击继续并核对状态。
- 再启动独立 Godot 进程读取专门样本，核对入口、组件、工具、已读记录、局部结论、实验明细、手电与位置；稳定样本还含地面标记。
- 非法入口/组件组合、缺材料却有工具、重复标记编号不能覆盖有效文件。
- 主档语法损坏、校验和不符、未知版本会拒绝；有有效备份时提供恢复选项。
- 双档损坏时禁用继续，不静默开始新游戏；取消新游戏不改变坏档，确认后才覆盖。
- 无法写入目录时返回错误；退出保存失败时暂停现场并保留窗口，可取消退出并在修复路径后继续保存。正常运行使用临时文件、写入校验、备份和重命名替换。
- 测试全部使用 `user://tests/` 下独立路径，不读取或覆盖玩家实际存档。

## 修复的问题
- JSON 读回后的数字类型与标记编号校验统一，避免有标记时保存后无法读回。
- 使用可检查错误码的 JSON 解析，不因预期坏档在日志中刷解析错误。
- 改造后的实验标注入口模式，避免把稳定/封闭结果当成原始规则。
- 仍保留先前的输入坐标转换、暂停请求清理、落点防重触发和完整重开回归。

## 打包验证范围
- 使用本机匹配的 macOS 模板导出 Release ZIP，解压成 `.app`，`codesign --verify --deep --strict` 通过。
- 实际导出二进制加载 `.gdc` 与打包场景启动；无图形运行 120 帧后正常退出，图形模式通过 Movie Maker 输出实际画面并检查。
- 发布模板不支持编辑器的外部 `--script` 测试入口，因此没有声称在 Release 包内执行了整套脚本回归；完整交互在源码的真实图形模式中测试，导出包另做启动与渲染检查。
- 导出配置排除了 tests、docs、artifacts；无远程上传、公证或商店发布。跨设备尚未验证。

## 复现
在项目目录：
```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd --fixed-fps 60
godot --headless --path . --script res://tests/playthrough.gd --fixed-fps 60
godot --headless --path . --script res://tests/slice.gd --fixed-fps 60
godot --headless --path . --script res://tests/quit_save.gd --fixed-fps 60
godot --path . --script res://tests/playthrough.gd --fixed-fps 60
godot --path . --script res://tests/slice.gd --fixed-fps 60
```
`slice.gd` 输出 fixture 路径，将其末尾分别加 `.natural.json`、`.stabilized.json`、`.sealed.json`，再运行：
```sh
godot --headless --path . --script res://tests/read_save.gd --fixed-fps 60 -- "user://tests/<fixture>.natural.json" natural
```
导出：
```sh
godot --headless --path . --export-release macOS exports/YiyuInvestigation-macOS.zip
```

## 证据图片
`artifacts/workbench-preview.png`、`meter-preview.png`、`stabilized-choice-preview.png`、`sealed-preview.png`、`continue-stabilized-preview.png`、`corrupt-save-preview.png`、`packaged-preview.png`。

## 未验证
外部玩家的理解率、探索动力、处理偏好、声音听感、正式美术、目标体验时长与其他平台。保存机制只留一份上一状态备份，不能替代长期备份或云同步。
# 2026-10-30 后续增量：水库与跨地区继续

发行包已更新 v0.4.0：导出、`codesign --verify --deep --strict`、实际发布程序的无图形启动与 Movie Maker 五帧渲染均成功，日志无引擎错误。发布版检查只证明启动/渲染；交互覆盖来自源码的图形流程。

水库输入与步行流程：无图形 78、图形 82 项，0 失败。全套回归 smoke 137 / playthrough 37 / slice 85 / district 90 / reservoir 78 项，均 0 失败、无引擎错误。静态项目检查 34 文件，0 错误、0 警告。独立 Godot 进程 `read_campaign.gd` 8 项，0 失败，读取测试专用的水库状态。

实际验证工厂资料单独出发、镜头边界、闭闸碰撞、回声延迟与六秒窗、桥上通行、北岸绕行、收音方向、消音阻止新信号、机械闸钩持久通路、人物状态、两地标记、返程和重进。桥门洞内保存后重载回退码头，档案与标记未丢失。另以显式状态模拟验证已发送信号不受之后消音影响，与实际按键流程分开。图形截图人工检查回声传播、档案与交谈可读性，仍为占位画面。

# 2026-10-30 后续增量：工厂与居民

`python3 tests/run_checks.py`：smoke 137、playthrough 37、slice 85、district 90 项，均 0 失败且无 Godot 错误。`python3 tests/run_checks.py district --graphical`：94 项，0 失败，截图人工检查了工厂、承重台、档案与交谈面板。图形流程仍由输入事件驱动，未冒称外部玩家体验。

验证了亮灯足压/配重不映到 B、关灯响应、手电独立、配重维持开门、本人足压离台失效、实体阻挡、防夹不误开闭门、东口非解谜路线、先工厂后道路、居民记忆/位置随道路处理变化、地区重载和 v0.3 默认补齐。防夹边界通过显式撤销负载模拟，与实际步行流程分开。新增错误日志检查避免引擎脚本错误被零退出码误报为成功。

此阶段先在源码验证；后续水库阶段结束时，发行包一并刷新为 v0.4.0。

