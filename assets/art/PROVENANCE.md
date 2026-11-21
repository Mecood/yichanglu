# 美术来源与接入记录

## 停工车间整屋底图候选（2026-11-15 / v0.49.0）

`workshop-room/workshop-room-plate-v2.png` 由 Codex 的内置 image_gen 以 `visual-target-v1.png` 为底稿制作，移除全部人物、活动机关、闸门、坑、吊装和可取纸本；实体灯具保留但不烘焙开启暖光。原输出 `exec-b4703e52-9129-46f0-9a87-523c8eaf0b65.png` 的字节原样保留，1536×1024 RGB、不透明（alpha 255），SHA256 `d17d6842e2a9d35d6ea528559c846972bcdfa927bb87b396151a05fc0c23a3b9`。完整初稿及门洞修正提示词在同名 `-prompt.txt`。

世界映射为 `(130,48) + pixel*0.60`，全源框921.6×614.4 world；原生多边形UV沿外周裁切，同一原纹理的家具/前墙轮廓复绘承担前后排序及遮挡减淡，不编辑原图或将整个背景盖到人物上。家具实际脚部、遮挡轮廓及门/墙实体分别见 `scripts/workshop_room.gd`、`scripts/district.gd`；旧拼装墙、隔断、维修台和柜子显示已替换，旧PNG仍保留。机关、钢索、箱、坑、状态灯、纸本和人物由引擎绘制，室内基础色补偿一致，三处实物灯对应本地PointLight并同步原lamp_on，出屋恢复户外色。

早期 repair/record/surfaces/architecture/workband 图集仍保留来源及元数据，最终整屋显示以plate-v2为准；这些探索素材不是最终运行图。实际证据在 `artifacts/workshop-room-2026-11-14/`；总控已审阅整屋连续关系与基础光照，最终用户认可及跨设备体验仍待验证。

2026-11-04 v0.36：水库作业地面、护岸接缝、桥面纹理与检修路线，校准站的分区地面与前院支路，由 Godot 原生几何及 NoiseTexture2D 绘制。未新增/编辑 PNG 或引入外部素材；图集原文件保留。两地区静态地面以独立画布缓存，波纹、脉冲、响应和门态仍由原逻辑驱动；设计与验收见 `docs/20_SCENE_COMPOSITION.md`。

2026-11-04 v0.35：山口作业地面、院内小路、九像素地面过渡及三处贴地测量带由 Godot 原生多边形、噪声纹理和绘制命令组成，使用既有色板。未新增或编辑 PNG、未下载外部素材；既有图集和人物原文件保持。路面标识与原接缝规则绑定，低路钉不作为新障碍。设计、自审及实际步行验收见 `docs/20_SCENE_COMPOSITION.md`。

2026-10-30，内置 OpenAI `image_gen` 工具生成，本项目原始设计。没有下载现成游戏素材，没有引用特定作品或艺术家风格。全部 PNG 保留工具输出原文件；没有用脚本重绘、去背景或改像素。

## 当前 2.5D 片段素材（2026-11-12 / v0.46）

用户选择“圆润立体感 + 异常诡秘、少量克苏鲁气息”。现采用 `environment-25d-v1.png`（16 件）、`investigator-25d-v1.png`（基础动作）、`investigator-west-25d-v1.png`（4 个左向动作）、`residents-25d-v1.png`（12 个站姿）、`slice-props-25d-v1.png`（8 件）、`slice-grass-25d-v1.png` 和 `slice-path-25d-v1.png`。均由内置 image_gen 按同一完整场景目标生成，源 PNG 原样复制；实际尺寸、alpha、区域、脚底锚点和哈希见 manifest，最终提示词为同目录 `*-25d-prompt.txt`。

这些是立体渲染风格位图，使用固定视角接入现有 Godot 2D；没有以生成图声称交付 Blender 模型或实际运行画面。完整目标在 `artifacts/uncanny-slice-2026-11-12/visual-target.png`，同目录其余游戏截图为实际引擎输出。原先偏写实的 v0.45 素材及现代卡通 2D 对比样张保留为历史，旧的未引用图集不再随当前发行包携带。

方向检查发现基础主角图集的第二行重复右向，补生成独立左向四帧，运行时使用独立切片，不镜像替代。居民源图实际列顺序为南/东/西/北，分析器只调整元数据到游戏使用的南/西/东/北，保留原图像素及手持物的左右关系。全部人物统一 66 世界像素并使用脚底中心；原碰撞、朝向查询和保存格式沿用。基础主角图集的错误左向行不参与显示。

冷色环境、据点暖色点光、真实手电与碰撞体投影、柔和接地阴影、噪声 Shader 薄雾及少量光点由引擎原生资源实现。雾使用自管相位，和光点随世界暂停，减少动效时冻结；材质和效果不增加障碍或改变道路条件。镜头默认 1.5 倍，人物在原生窗口约 99 屏幕像素，源 PNG 与 66 世界像素高度保持。字体仍引用系统字体，不分发字体文件。

## 游戏使用的图集

2026-11-12 山口代表性片段：先以本项目旧开场运行截图生成完整视觉目标，再以该目标作风格参考，由内置 image_gen 生成 `slice-grass-v1.png`、`slice-path-v1.png` 和 `slice-props-v1.png`。前两张实际均为 1254×1254、不透明；物件图实际为 1774×887 RGBA、四列两行、alpha 0–255。源 PNG 原样复制；只读轮廓分析生成原生图集区域，未脚本改像素。精确提示词为本目录的 `slice-*-prompt.txt`，视觉目标保存于片段证据目录，不能当作运行图。新增图源及哈希随 manifest 保存。

草地与碎石地以 512 世界像素周期重复，区域轮廓与道路由引擎几何控制，启用 mipmap；工作台、交接板、出发牌、收信箱各有自己的现场形象。柴棚、用品和长凳使用现有 EnvironmentProp 的脚底实体，路桩同样有独立占地。蕨草小图含少量低石块，按低矮可踩踏装饰处理，不暗示高墙或深坑。人物复用原有身份与四向图集，统一到 66 世界像素高；树冠复用原图到 192 像素，脚底与真实小树干保持。其他地区的地面仍沿用原噪声纹理。

| 文件 | 实际尺寸 | 用途 | 提示词 |
|---|---|---|---|
| environment-v1.png | 1254×1254 RGBA | 16 个建筑、植物、道具与设施 | environment-prompt.txt |
| investigator-v1.png | 1254×1254 RGBA | 主角四方向、每方向四姿势的行走循环 | investigator-prompt.txt |
| residents-directions-v1.png | 1254×1254 RGBA | 林岚、周弥、沈砚各四方向站姿 | residents-directions-prompt.txt |
| factory-hoist-v1.png | 1024×1536 RGBA | 工厂检修绞盘固定架；钢索与吊箱由引擎单独绘制 | factory-hoist-prompt.txt |
| iron-weight-v1.png | 1254×1254 RGBA | 同一铁配重在原架/A/B 台及随身携带时的表现 | iron-weight-prompt.txt |
| weight-rack-v1.png | 1536×1024 RGBA | 原配重架的空低托盘，与实际配重分开绘制 | weight-rack-prompt.txt、weight-rack-edit-prompt.txt |
| receiver-v1.png | 1254×1254 RGBA | 水库两岸、检修笼与校准站的贴地接收盘 | receiver-prompt.txt |
| wall-surface-v1.png | 1254×1254 RGB | 旧院、工厂、校准站的矮墙材质 | wall-surface-prompt.txt |
| app-icon-v1.png | 1254×1254 RGBA | 应用与窗口的调查册图标 | app-icon-prompt.txt |

`residents-v1.png` 是保留的初稿；v2 是通过同一内置图像工具清理背景的三人正面图，使用至 v0.40。两张旧图保留在源码，不再随新发行包导出。角色动画是小型 2D 循环，有重复姿势，不宣称逐帧手绘。

2026-11-05 v0.41：内置 image_gen 以 residents-v2.png 作身份、衣着和笔触参考，生成三行四列的十二个站姿，列顺序为南、西、东、北。工具输出原样复制，未编辑像素；实际 1254×1254 RGBA、alpha 0–255，SHA256 `18d9bbbce2aff51cb888e82fe937e45aadb06e66b7df15a26bbc738c128ff62a`。提示词请求约 2048 方图，未将请求当成实际尺寸。原始输出为 `01a1883d-be5c-7f33-b3c8-d61146f8a2f7/exec-a7c78a1c-2640-4d72-8ef5-9e35b88d72d6.png`；精确最终提示词见 residents-directions-prompt.txt。

图集分析器只读像素，按脚部中心生成十二个锚点；每位人物四方向共用缩放、最高 55 世界像素，脚底基线不随呼吸移动。启用引擎 mipmap，原生 55/放大 110 的十二姿势联系图及三地区正背面画面已审阅。待机是引擎轻微伸缩，不宣称新增逐帧站立动画。视线可达时朝向附近玩家，碰撞、交谈门槛和保存格式保持；正式人物/地图美术仍未整体验收。

工厂绞盘使用同一内置工具，以环境图集作为风格参考生成独立透明道具。源 PNG 未改动，透明像素约 76.9%，alpha 范围 0–254；显示为 100×150 世界像素。机架不包含移动钢索或吊箱，避免静态贴图掩盖实际受力变化。固定架为表现层，实体检修坑与实际交互距离仍由代码决定。

请求的源尺寸和规则网格没有直接当成结果：实际文件尺寸、透明通道、内容区域与 SHA-256 见 `manifest.json`。`tools/analyze_art.py` 只读像素，寻找各对象轮廓并生成代码切片区域；原图不变。引擎用原生图集区域、显示比例与脚底/头部锚点接入。少量生成细节差异在小尺寸保留，核心移动、手电条件和碰撞独立于图片。

## 验证

2026-11-04 v0.37 墙面：内置 image_gen 以 environment-v1.png 仅作材质笔触与色板参考，生成不含物件、文字或方向光的单张灰绿风化表面。原 PNG 未改像素，SHA256 `cb5ac7c61f40b2c54b48db99c5c058c039fd38aa9365c21e809e2f1d1e5bf17a`，RGB/完全不透明，实际 1254×1254；请求尺寸未当成实际结果。Godot 原生 mipmap 与 128 世界像素周期重复、分块/侧面/阴影分别绘制；3×3 重复和三类实际墙面审阅通过。最终源提示词与 metadata 在 wall-surface-prompt.txt / wall-surface.json，图集原文件保持。通过独立发行 art_preview 在工程目录外运行验证资源随包；视觉取景样本与实际调查证据分别记录，不额外宣称第三方授权或完整美术验收。

透明通道与非空区域检查通过；实际游戏截图审阅了据点、工厂、水库、校准站与人物；原尺寸及二倍角色联系图检查了剪影、基线和姿势。建筑贴图使用原碰撞占地，树冠延续可穿行装饰设定；没有把装饰图当作新物理障碍。

地面/水面的细微纹理由 Godot 噪声材质生成，状态线、交互提示和 UI 为原生绘制。字体使用 macOS 系统 Songti SC / Hiragino Sans GB / PingFang SC，只引用，不分发字体文件。声音由数学合成与引擎混音生成，没有外部音频素材。

## 许可信息

2026-11-04 应用图标：内置 image_gen 以 receiver-v1.png 仅作材质/笔触参考，生成深松绿调查册、旧黄铜夹与冷青分岔符号。原 PNG 原样复制，未编辑像素；SHA256 `724536868665374d9cb38028c346abbff8181404598d84cd238759c50ef18867`，alpha 0–255，完全透明像素约 40.007%。低 alpha 噪点使全 alpha 包围盒覆盖整图；按 alpha≥48 的可见实体范围为 200/77–1054/1176，没有把此范围冒称原始完整 alpha 包围盒，也未裁剪源图。Godot 原生将同一源图用于窗口和 macOS 导出 ICNS；解码的 10 份表示含 16–1024 像素及 Retina 表示，深/浅背景的 16/32/64/128/256 原尺寸预览已审阅。16 像素仅保留书册轮廓与分岔主形，纹理不作为可读内容；无文字、游戏碰撞或保存状态。独立元数据在 app-icon.json，完整最终提示词在 app-icon-prompt.txt，预览在 artifacts/app-icon-exported-native-preview.png。Finder/Dock 缓存显示属于原生 OS 复核，不以引擎预览代替。

此处记录来源和使用方式，不额外宣称第三方授权。生成图像按所用服务的适用条款处理。Godot 及其第三方组件的原文许可从本机实际引擎 `Engine.get_license_text/get_license_info` 导出至项目 `LICENSES.txt`，与发行包一起提供。


2026-11-03 铁配重：内置 image_gen 以 environment-v1.png 仅作风格参考，生成一件宽厚铸铁底座和低提环的独立透明物件；工具输出 PNG 原样复制，未改像素。alpha 范围 0–255，完全透明像素约 50.1%；原生区域为 114/154/1007/942。地面约 32 像素宽，携带 28 像素宽；人物背向时在身体后画，其余方向在身前/侧面，手持位置不再贴脚。源图及最终提示词在本目录，尺寸/哈希/验收记录见 manifest。原碰撞、唯一配重状态和第三版存档不变。

同日空托盘：以既有环境及铁配重作风格参考生成，再用内置 image_gen 做外围透明清理。输出仍有低 alpha 的外围淡影，原文件原样保留；沿用图集分析器选取实体有效区域 145/186/1246/650，未把外围 padding 绘入游戏，也没有脚本改像素。以原比例显示约 50×26 世界像素，中心沿用原配重架交互点。已审阅有配重和空托盘、移动携带时不留第二块物件。两份 PNG 都经引擎原生导入，完整提示词和工具清理说明在同目录。


2026-11-03 闸门：车间、桥闸、检修笼与校准站共用 Godot 原生分片/条纹/端帽绘制，依据实际门态开合；没有新增或编辑 PNG。打开门片收在原墙端，短箭头标明通道；碰撞仍使用原区域和规则。


2026-11-03 接收盘：内置 image_gen 以 environment-v1.png 仅作风格参考，生成一件无烘焙灯光的低八角金属底座/圆形感应盘。源 PNG 原样保留，未编辑像素；alpha 0–255，完全透明像素约 53.55%，实际有效区域 169/203/911/853，SHA256 `23e371d480aa6f52d1ad69c534b719c87540a6e3f99ed67c46891d4eba65f82d`。默认 44 像素宽等比显示约 41.20 高，检修笼 40、校准站 52 宽；接收芯与剩余窗口弧由引擎依据实际响应分画，无呼吸闪烁。已审阅未响应/响应/过期、防夹及永久固定开门时接收芯保持暗、最低窗口；保持原脉冲终点、测量点和可通行地面，无新碰撞或保存字段。完整最终提示词在 receiver-prompt.txt。

2026-11-04 v0.28：山口前院和支路改为作者明确布置的地面几何；复用引擎原生 NoiseTexture2D 与既有色板，未新增或编辑位图。曲线及多边形由项目代码在 Godot 内绘制，源图、角色、物品和既有来源不变。详见 docs/20_SCENE_COMPOSITION.md。

2026-11-04 v0.29：原环境图集的两种树冠复用为九棵林缘实体。按原图比例以 140 世界像素高显示，脚底锚点统一；树干碰撞、前后层级与遮挡时的树冠减淡由 Godot 节点派生。源 PNG/区域/哈希未变，无新增位图或外部素材；布局与旧档兼容说明见 docs/20_SCENE_COMPOSITION.md。

2026-11-04 v0.30：保留此前已进行的建筑基础调整。六处建筑使用原图集 0–3 区域等比绘制，校准站以两栋屋体组成，保持原碰撞占地；屋顶与下部墙面为同一图像的连续原生区域，只有遮挡人物的屋顶减淡，墙面不透明。未编辑源 PNG、未引入外部素材，也未生成新贴图。用户再次确认玩法交互优先，整体地图/角色美术继续后置。


## 2026-11-14 v0.47.0 人物对话立绘
由 Codex 使用内置 `image_gen`、以 `residents-25d-v1.png` 为角色身份/衣着/圆润立体风格参考，分别生成林岚、周弥、沈砚三张透明膝上立绘。原生成 PNG 字节原样复制，未修图、未改源像素；实际尺寸均为 1024×1536 RGBA，alpha 0–254。请求尺寸不代替实际检查。
立绘由原生 TextureRect 等比显示在对白框外，高度约为视口一半；保持完整膝上主体，不裁成小头像。第三人称现场记录页不显示人物立绘。NPC 地图四向图集、主角原图与实体占地保持。
| 人物 | 源文件 / 精确提示词 | SHA-256 |
|---|---|---|
| 林岚 | `assets/art/dialogue/lan-v1.png` / `assets/art/dialogue/lan-v1-prompt.txt` | `03591d8e96b78167f33c02196c6e39f3e618eaadb94ceeaa91ac64f324355ff3` |
| 周弥 | `assets/art/dialogue/keeper-v1.png` / `assets/art/dialogue/keeper-v1-prompt.txt` | `4e2f19abb7190aca56c471a4dac3a6fe6b224f7adf09db517242e9b4b65e962b` |
| 沈砚 | `assets/art/dialogue/shen-v1.png` / `assets/art/dialogue/shen-v1-prompt.txt` | `ad844b64881c630347974575884bec25f35f0b96f49cac0abdccc09566718e75` |

原始生成输出保留在 `~/.codex/generated_images/01a1883d-be5c-7f33-b3c8-d61146f8a2f7/`：林岚 `exec-093ecfad-b269-4172-b003-e82b2a00f8ba.png`，周弥 `exec-af5c7dda-5d26-463f-af97-9b2197366bb7.png`，沈砚 `exec-5135a229-8945-4074-a987-27c1b10452cb.png`。来源、提示词、透明通道与文件哈希见 manifest；实际引擎运行画面归档于 `artifacts/dialogue-ui-2026-11-14/`，与旧小头像布局及占位运行图分开。视觉自审不是外部玩家验收。


## 2026-11-14 车间设施同族组件（局部安装关系自审通过）
由 Codex 用内置 `image_gen` 制作，参考现有 `environment-25d-v1.png` 及本组校验工位；三份原生成 PNG 字节原样接入，未编辑像素，未另存裁切图。完整最终提示词与各 PNG 同目录、同名前缀 `-prompt.txt`。实际尺寸与 alpha 如下，不以请求尺寸1536代替实际1254。

| 原图 | 实际尺寸 / alpha | SHA-256 |
|---|---|---|
| `assets/art/workshop/calibration-kit-v1.png` | 1254×1254 RGBA / 0–255 | `d57477cf3a55fbeef254a23b8a436072fb65bcd22b8c252a85c4ac844a2d51cb` |
| `assets/art/workshop/hoist-frame-v1.png` | 1024×1536 RGBA / 0–254 | `cae4d4312158d85874814702826bc3f354fa3420b52f9ba886d985817f865d13` |
| `assets/art/workshop/controls-kit-v1.png` | 1254×1254 RGBA / 0–255 | `31cf9b264bb0e23e905b9bfb9b0ec24fe5b2a144bfb9d6b9daa92b55789f49d3` |

Atlas 区域由 `tools/analyze_art.py` 对原始 alpha 连通实体分析，只读像素。机体、床、槽、独立铁配重和壁侧电气、绞盘柱、保险扣、接线盒均按原切片比例缩放；机体82宽约95高、床原图区70宽约27.5高并置于72×40低床边沿内、槽46宽、重量32宽/携带28宽；主角仍66高、脚底13。吊架保持200高，像素出绳点866/397精确落在世界984/330；脚底像素201/1447用于安装，未按透明画布角猜滑轮。运行框、锚点、碰撞角色记录在 manifest，原旧机关 PNG 保留。

低支承/导杆、厚坑口与内壁、钢索、载荷、表针、灯和 raised 才出现的挂扣由引擎实际状态绘制，未烘焙成功态，也未把 A/B 暗处异常传递改成普通电线。新增机脚/槽/开关/柱体加入已有 prop 碰撞、光遮挡及旧人物/标记安全恢复路径；地面低床和跨越护罩不设阻挡。实际 draft 与判定/脚底叠层在 `artifacts/scene-layout-2026-11-14/`；此处登记来源与技术接入，不表示最终构图或外部玩家验收通过。

2026-11-14 v0.48.0：总控已实际审阅 structural draft02 与真实足迹叠层，接受本轮局部安装/尺寸校准；不是全车间最终美术或用户认可。最终源码和发行证据另存 `artifacts/scene-layout-2026-11-14/finalization/`，早期 draft 和失败日志不覆盖。三张原文件再次与 Codex generated_images 中原输出逐字节 SHA 核对一致；实际框/分区/锚点沿用上表及 manifest。


## 2026-11-15 v0.49.1 山口草土地表衔接

没有新增、生成或编辑 PNG。继续使用 `slice-grass-25d-v1.png` 和 `slice-path-25d-v1.png` 原文件、原导入过滤/mipmap与512世界像素周期 UV；manifest 源哈希不变。Godot 原生多边形填充只在山口六处显式启用14世界像素边缘混合、15层和约2.5像素确定性变化，路中心完全不透明；去除 offset 返回的相邻近重复顶点以保证三角化。其余地区默认绘制原样，无新 shader、依赖、素材或通用地形配置。

首轮24像素带在前院下沿呈模糊光晕，小窗支路偏虚；按总控实际画面反馈收窄后，draft02的前院/弯路/960大字支路局部自审通过。before、draft01、draft02与源代码基线、真实运行日志在 `artifacts/ground-integration-2026-11-15/`，最终发行图仍待核对。此处记录引擎接入方法，不表示全图最终美术或真人体验通过。

## 2026-11-15 旧院可选检修门

总控 Codex 用内置 image_gen 以原 environment-25d-v1 为同族参考制作 closed/open 透明门态，两轮精确提示词见 courtyard/service-gate-v2-prompt.txt。最终 service-gate-v2.png 原字节未编辑，1536×1024 RGBA、alpha 0–254，SHA256 `408d768e196d9d409aac48b525750adf1b3daa55ca57f5395f10f052f1220ecf`；253/254材质alpha是工具输出，未改像素或补实心背景。原始输出位于 /Users/leeqy/.codex/generated_images/01a1dcec-f359-7f11-95ac-d6271e96dab6/exec-dcd2a9ee-9d5c-41b3-adb3-046ca069c9ef.png。

两态按同一0.278世界比例及各自脚底锚点接入，闭约157×95、开约209×95；closed源Rect2(112,344,564,343)、锚点(395,687)，open源Rect2(760,344,751,343)、锚点(1137,687)。净门洞80，世界门中心(2260,1202)、脚底(2260,1214)，开扇收到柱外，墙/柱真实实体保持，未把不同裁切硬拉成同宽。

首轮拒绝图原样在 artifacts/courtyard-access-2026-11-15/asset-exploration/；门态/alpha本身可用，但旧树冠遮住门前人物，首轮视觉未最终接受。总控仅批准树(2320,1305)迁到院外(2495,1245)，保留树原PNG/形状/脚底/遮挡。draft01源码/patch/八图冻结；draft02的门态、人物/柱扇和960大字反馈经总控实际图独立审阅接受，310项图形检查与严格错误扫描通过。原PNG再次核对与原始输出相同，来源/锚点/scale不变；0.50.0发行包画面仍待验收，不宣称全院最终美术或真人体验通过。


## 2026-11-15 序章清点间正式原画接入（图形待验收）

总控 Codex 通过内置 image_gen 生成两张1536×1024原始PNG，按原字节复制；精确提示词同目录同名前缀，未修图、未程序编辑PNG，原始输出路径见 manifest 的 original_output。房间RGB不透明，图集RGBA alpha0–254。

| 原图 | SHA-256 |
|---|---|
| `assets/art/opening/clearing-room-v2.png` | `87ab7aaf8f8d1cd9a9254e9a86edddfc7942900584a415094a797155a7ec2655` |
| `assets/art/opening/clearing-objects-v1.png` | `8c99c8e00234420ee50123c3aae81c4de952a87aee8e6e8855722336da6733d8` |

房间整图按0.46875等比绘于(0,-80)，实际北墙下沿65、南槛378/门洞底400，门洞中心约560。图集按真实alpha>8主体边界加6像素边距（冷手影10像素）原生UV裁切，外围alpha1极淡残留不带入；未另存裁切图、无程序替代道具。主桌235/712、留言板柜115/389、右柜0.32分别等比绘制；按实际脚底和台面定位，未把偏高右柜/含高留言板的左柜强拉成请求尺寸。凭条取走后消失；纸与盘接触/分开为真实状态，冷影在觉醒后保留。

复用EnvironmentProp实体与前后遮挡；台面物件跟随同一家具绘制，避免被桌面覆盖。房间与物件保留烘焙光色，以unshaded材质显示；主角继续响应现有室内局部暖光。镜头按HUD可用区域适配整张原画。旧序章位置仍按旧范围验收，再对新增墙/家具阻挡安全恢复，不补写或清除剧情历史。

本条仅登记原始来源与源码接入，不表示总控已批准实际游戏画面；本阶段未升版或导出。证据与精确补丁在`artifacts/mainline-opening-2026-11-15/integration-art-01/`。


## 2026-11-15 序章比例修正候选（此前实图未通过）

用户及总控拒绝integration-art-01家具/纸盘相对66高人物过大的实际画面；旧证据保留。本轮原房间、三家具的世界尺度统一乘0.54，房间图等比比例0.253125，绘制Rect2(0,-43.2,388.8,259.2)；家具UV/原脚底锚点不变，主桌图框约129×67，主体宽约127。留言板柜向下移18、右柜向右移16世界像素，为未缩放的13半径人物留出两侧与背后通道。小物另用盘28、纸16、凭条12、口信16、冷手影10世界像素宽，按各自UV等比绘于真实台面；接触态纸中心(162,78.84)，分开态(227.34,79.38)。

墙体、灯范围、家具脚底、交互前缘、门洞同步缩放，节点和人物保持原scale1；镜头上限沿用山口正常倍率，不以额外放大人物掩盖比例。存档opening.player始终使用旧720×480设计坐标，写入除0.54、载入乘0.54，新实体阻挡时仅恢复位置。未改PNG/导入设置/原剧情/其他地区；未升版、未导出。此次只提交单轮候选与专项，人物桌边/柜边/门口和960大字同场图仍须总控及用户审阅；源码补丁与新证据在integration-scale-01。


## 2026-11-15 序章可见脚底接触与局部E提示（候选待审）

integration-scale-01总控原引擎headless opening_art179/0、mainline187/0，graphical opening_art193/0严格通过；尺寸方向暂保留。但table-front/cabinet-front仍有约25世界像素可见脚底空隙，且通用E徽章遮小物/门口，本轮仅校准这两处，不再缩图/改地图或生图。原图、UV、家具脚底锚点、房间、镜头和人物66高/13半径不变。

人物两套朝向以center.y+12为图像可见脚底，圆碰撞半径13。序章三家具碰撞前缘置于各自原绘制落地线向上25，真实向前碰撞后脚底约等于家具落地线；桌/右柜北侧原实体保留，留言板柜保留12世界像素正深度实体。专用OpeningProp仅调整本序章的前后排序到可见脚底；共享EnvironmentProp与户外表现不变。walkable与旧存档安全恢复读同一新足迹，碰撞一直启用。

序章小物目标框按实际屏幕1px外扩、短角不超过3px；E徽章正常18×20屏幕像素、大字22.5×25，含viewport stretch校正，分别放家具上方或门外留白。真实目标bounds和E动作不变，底部键盘/大字提示保留，户外通用徽章仍24×22世界像素。证据/相对WIP补丁另存integration-contact-01，所有integration-scale-01图保留作before。未经本轮图形批准不升版/导出。


## 2026-11-15 序章局部源码视觉通过（非发行/真人体验批准）

总控最终定向验证integration-projection-01：headless298/0、graphical313/0，exit0且严格无ERROR/泄漏。实际1280/960窗口、正常E18×20/大字22.5×25前提成立。总控独立审阅captures/opening_art-36175-2158936中的table-front、cabinet-front、notice-front、doorway-960-large与separated-960-large，接受66高人物对应家具/盘纸的比例、可见脚底贴边与小徽章避让。本轮尺寸方向冻结，不再无依据调图；原PNG、UV和已批准接入字节保持。

上方待审/拒绝段落是原阶段历史，全部失败证据保留；以此条说明当前局部状态。0.51.0只准备独立主线开篇候选与发行验收，不代表全场景最终美术或用户/真人理解与乐趣通过；组织后段/战斗/经营不在本轮。最终连续流程及发行证据见mainline-opening-2026-11-15/finalization-01。


## 2026-11-15 序章整体墙边清点设施（方向入选，场景待审）

用户否定散点布局；environment-workband-01虽经总控严格headless opening_art313/0、mainline189/0及graphical328/0，实图仍因三旧家具台面/深度/落地线接缝像拼贴而被否决。旧PNG、旧条目与ROOT_ACCEPTANCE均保留为历史，不表示用户接受环境布局。

总控以内置image_gen参考原clearing-objects-v1制作sorting-workband-v1.png，原字节1774×887 RGBA alpha0–255，SHA256 `a6dcf5d526bb25d9ac3b5fb62fe21d3a1014bfc52957cb87898276a7ff29766b`。精确提示词同目录；original_output见manifest新opening_sorting_workband条目及environment-workband-01/root-workband-art-delivery.json。原图不编辑、不拉伸、不重绘位图。

只读测得alpha>8主体边界(18,112)–(1756,841)，四边留4px原生UV Rect2(14,108,1746,737)；极淡alpha1上方孤点不绘。统一0.106等比绘制，可见主体宽184.228；视觉柜体正面y500–809约32.754世界像素，未按提示词224硬放。脚底锚点(887,839)落世界(127,90.22)，后沿源y319对应北墙地交界35.1；登记板内框源Rect2(125,145,340,183)落左墙梁之间。主角仍66高/13半径、手持小物原宽度保持。

一个OpeningProp绘制整个统一台面、框架、登记板/书本/来货箱和右内置收纳；一个真实连续台面足迹Rect2(36,35.1,181,30.12)，不为旧测试制造三家具。原图自带来货/账本/布包均真实支撑在整体架内，未另加散点。原盘纸/凭条/口信/手影UV仍动态绘制：中央旧盘对应原暖灯，分开放置和凭条利用连续右段；领取凭条后消失，旧历史保留。盘沿有高度，图像矩形不等于底面承托区；其小范围投影与台面贴合仍须同场实图审阅。

本条是来源与接入记录，不是视觉批准。新证据、相对完整WIP补丁与总控串行命令见artifacts/mainline-opening-2026-11-15/integrated-workband-01；未升版、未导出，所有旧0.50/0.51包保留。


## 2026-11-15 整体工作带方向接受与0.51.1候选收口

总控核对最新358文件冻结，严格opening_art headless311/0、graphical327/0，mainline189/0，exit0且无引擎错误/泄漏。实际墙边两分支偏差约1e-6，在原0.01世界像素容差内；先前精确比较失败日志保留。总控审阅integrated-workband-01/captures/opening_art-57595-632963中7张实图，接受单一台面/框架消除三家具拼贴、墙灯安装、承托、人物操作和小窗方向；用户看预览后明确授权继续流程。根代理预览原记录与后续用户授权消息分开，不能把用户授权追写成此前已发生。

0.51.1只将此已接受方向收口为稳定候选，PNG/UV/锚点/尺寸和生产布局无新改动；手动/回放输出为新的opening-v0.51.1-candidate，沿用0.51应用数据身份。此前0.51.0旧包及被拒绝图保留，不冒充本轮成果。发行/真人体验仍待相应验收；原7项存档/日志/Finder历史差异未完整归因，本轮不回滚真实档。冻结、累计补丁、保护比较与命令见release-workband-0.51.1。


## 2026-11-15 许澄与首次核验封套（接入候选，未获同场验收）

总控使用内置image_gen交付三张原字节PNG：dialogue/xu-cheng-v1.png（1024×1536，SHA92fabc3b9914baaa94b4a052c04dbbe563395baa6a4b15e61d1b74060391d5eb）、characters/xu-cheng-directions-v1.png（实际1774×887，SHAe1965281c4724b45227e47fb28487ff62d82528de48a66a90a42ef7ac2597e79）、opening/isolation-sleeve-v2.png（实际1254方图，SHA9fee5997ff208a45a89dbced34bc91312b6f91cdb1989587408d1f57f2c4aee0）。精确七段提示词、生成来源和alpha量测见first-verification-01/generated-art-01/ROOT_ART_DELIVERY.md、ASSET_REPORT.json；失败封套v1保留在not-selected，本源码不引用。

新人物正/西/东/背分别按实测UV绘制，统一66/770等比，实测脚底落在实体圆心+12。仅新增第四人物分支，旧主角/三NPC不变。封套UV(32,363,1190,527)，按alpha>8主体1184源像素宽绘为36世界像素，轮廓高约15.84；顶面y366..815与前唇815..887分开量测。沿用原盘28/湿纸16/手影10宽及已接受工作带，以同一封套两次绘制做遮蔽对照，不烘焙动态状态。低alpha<=8边缘/远处噪点仍保留；未程序编辑、去底、拉伸、重绘正式位图。

只读采样确认封套可遮住原盘高alpha轮廓，不能替代实际承托/前唇/遮挡审图。integration-01保留导入严格失败日志，运行与同场状态见该阶段报告；不把源图方向入选写成最终素材通过，不升版/导出。


## 2026-11-15 首次核验素材局部接受，0.52.0发行准备

上节保留当时接入候选状态。总控已实际审阅许澄四向/立绘、同场承托封套与工作带及两轮观察/换位：最新observation-visibility-01/ROOT_ACCEPTANCE.md严格239/0、357/0，普通1280和960大字减弱动态均可辨残痕，揭示后人物恢复；此前完整核验与五cold/保存结果仍有效。本条将三张新图当前状态记为已获本轮源码同场/可读性验收，不扩为真人理解、全游戏美术或发行批准。

原PNG/SHA、实际UV、统一人物66和盘28/纸16/手影10尺度、封套36宽均不改。本轮0.52.0只准备新版两包与代表发行回放，原0.51.1/0.51/0.50包及失败素材/实图保留；尚未实际导出或取得发行实图批准。

## 2026-11-18 UI restyle paper texture (candidate)

`assets/art/ui/journal-paper-grain-v1.png` is the controller-provided original built-in image generation output (SHA256 `91714c75233fb6940aed7939caf1343d5d6dcf7f3ae72bd80bea2e67fdec26a6`). Its accompanying provenance/prompt is `assets/art/ui/journal-paper-grain-v1.provenance.json`. The PNG is unchanged and contains no text or controls; the candidate uses it as a low-opacity journal/ordinary-paper background behind real Godot controls. It is not used for exploration, dialogue, or organization-source documents.

## Ordinary document parchment — 2026-11-18

`assets/art/ui/parchment-scroll-v1.png` is the controller-provided built-in image generation original (1448×1086 RGBA, SHA256 `87fa68fcf106268b56b5fbeb9591befbf1b0455dbcc8896f77a9ab5b787601fa`). Its provenance/prompt is `assets/art/ui/parchment-scroll-v1.provenance.json`. Original pixels are unchanged; only ordinary document panels use the scroll, with transparent outer edges and inset live text. The journal grain and C organization documents retain their existing styles. In-game graphical review pending.

## Ordinary document parchment v2 — 2026-11-19

`assets/art/ui/parchment-scroll-v2.png` is the controller-provided original built-in `image_gen.imagegen` output (1526×1031 RGBA, SHA256 `1a5ca9acfb77665bfac658bd832b88cc044bccf93aa543cc9478eb8992e07757`). Its provenance/prompt is `assets/art/ui/parchment-scroll-v2.provenance.json`. Pale ivory vellum has narrow near-straight edges and shallow corner curls; original pixels are unchanged, including 1–2/255 residual alpha at the left corner pixels. Candidate04 uses local texture/content margins of 64/32px for ordinary documents only. v1 remains unchanged; A journal and C organization themes retain their existing styles. Controller reviewed 01/02/06/07 at captures/1795022302110042000: v2, fixed title, 18px text gap, 6px scrollbar, outside footer and HUD hiding accepted (strict exit0; parchment153/0, documents34/0). 0.54.2 independent release validation remains pending.

## 2026-11-19 据点前院地图试做（源码接入，待验收）

Codex 按总控 `artifacts/map-trial-2026-11-19/BRIEF.md` 使用内置 imagegen 生成，原样复制入库，未改像素：

- `slice-yard-ground-v1.png`（2200×1300 RGB，SHA256 `cacb73440938402d7aa3578e1666e894754c155b7351b3059e466abcbecea75b`）：生成原件 `sources/ground-raw.png` 为 1627×967，Lanczos 归一化到 2 px/世界像素，外缘 80 px 渐变到原草地/土路的真实世界 UV 采样（`sources/compose.py`）。提示词 `sources/prompt-ground.txt`。仅在世界矩形 x40–1140、y690–1340 覆盖原程序地面与土路。
- `slice-yard-tree-a-v1.png`（234×384，SHA256 `6c9bd04d…6189b`）、`slice-yard-tree-b-v1.png`（342×384，SHA256 `6ce9698c…62b3`）：alpha>8 包围盒加 3 px 留边裁切、等比缩放到 384 高；只替换脚点 (90,1060)、(900,1180)（A）与 (280,1160)、(948,1245)（B）四棵树的外观。
- `slice-yard-fern-v1.png`（112×67，SHA256 `77ab22a7…0ca5`）、`slice-yard-shrub-v1.png`（136×71，SHA256 `0cc78daa…a21`）、`slice-yard-moss-rock-v1.png`（136×73，SHA256 `b289778a…7586`）：同法裁切缩放的装饰中间层，无碰撞。

完整提示词、原始输出与 alpha 量测见 `artifacts/map-trial-2026-11-19/README.md`、`sources/prompt-*.txt` 与 `sources/manifest.json`；完整 SHA256 记录于 `manifest.json`。新图未作为已通过的生产资产，待用户与总控在引擎实图中验收。

## 2026-11-20 A 家族界面素材与字体（源码接入，待验收）

Codex 按用户选定的 R3 A“陈旧灰褐纸”方向交付 `artifacts/ui-unify-2026-11-19/production/`，主开发原样复制、未改像素：`assets/art/ui/a-*.png`（面板与羊皮纸九宫格边框、两张 1024×800 纸纹、羽毛笔、来函抬头与印章、HUD 零件）与 `assets/art/ui/icons/a-*.png`（9 枚 64px 图标）。生成来源（G1/G2/G3 内置 imagegen 后脚本归一，其余脚本几何绘制）、完整提示词与逐文件哈希见该目录 `PROVENANCE.md`、`MANIFEST.json`、`sources/prompt-*.txt`；本仓库 `manifest.json` 记录入库 SHA256。

字体 `assets/fonts/NotoSerifSC.ttf`、`NotoSansSC.ttf`、`LXGWWenKai-Regular.ttf` 与三份 OFL 1.1 全文一同入库，来源为 Google Fonts 与 LXGW 官方仓库，未做子集。本轮 HUD 图标（物品格、键帽、交互框、新菱形/箭头）已入库但未接入，等新 HUD 规格。

## 2026-11-20 据点前院第二轮正式素材（源码接入，待验收）

Codex 交付 `artifacts/map-polish-2026-11-20/`，主开发原样复制到 `assets/art/yard-v2/`，未改像素，共 37 张 PNG：
- 地面底图 v2（`ground-v2.png`，3600×2700，2 px/世界像素，未调制固有色）；
- 门廊、工作台、路口、林缘四组道具；
- 四种新树和灌木、蕨丛、高草；
- B 口测量地贴、测量桩与标带；
- 烟、窗内人影遮罩、飞虫光点、落叶四张静帧。

生成方式为内置 imagegen 逐件生成后，由脚本归一尺寸和脚点；完整提示词在 `sources/prompt-*.txt`，原始输出在 `sources/*-raw.png`，脚点与哈希在该目录 `MANIFEST.json`，入库 SHA256 记录在本仓库 `manifest.json`。第一轮试做图（`slice-yard-*`）保留在仓库里，但源码已不再引用。

## 2026-11-20 HUD v2 素材（源码接入，待验收）

Codex HUD v2 r2 交付 `artifacts/ui-unify-2026-11-19/production/hud-v2/`，主开发原样复制，未改像素：
- 8 张 `assets/art/ui/hud2-*.png`：线索签、消息、交互标签九宫格，键帽，工具格及其选中态，快捷按钮，数量角标；
- 7 枚 `assets/art/ui/icons/hud2-*.png`：记录本、地图、帮助、羽毛笔保存图标，以及加清的手电、标记带、文件袋。

这批素材由已批准的 A 纸纹加脚本几何合成，没有新生成模型图；参数见该目录 `SPEC-HUD-v2.md`，哈希见 `MANIFEST.json`，入库 SHA256 在本仓库 `manifest.json`。

## 2026-11-20 回声水库美术包（源码接入，待验收）

Codex 交付 `artifacts/reservoir-art-2026-11-20/`，主开发原样复制到 `assets/art/reservoir/`，未改像素，共 19 张：
- 水库整景地面（`ground.png`，3900×2700，1.5 px/世界像素）；
- 14 件专属道具：芦苇、湿石、系船柱、水位尺、油桶、排水管、阀组、警示桩、工业灯、铁栏、货板、补给箱等；
- 4 件结构：桥面、检修笼横栏、检修笼竖栏长件与短件。

生成方式为内置 imagegen 逐件生成后，由脚本归一尺寸和脚点；提示词在 `sources/*-prompt.txt`，原始输出在 `sources/*-raw.png`，哈希在该目录 `MANIFEST.json`，入库 SHA256 记录在本仓库 `manifest.json`。场景里另有 61 处直接复用已入库的 `assets/art/yard-v2/`，没有重复复制。

## 2026-11-20 山顶校准站美术包（源码接入，待验收）

Codex 交付 `artifacts/station-art-2026-11-20/`，主开发原样复制到 `assets/art/station/`，未改像素，共 12 张：
- 校准站整景地面（`ground.png`，3900×2700，1.5 px/世界像素）；
- 9 件山顶专属道具：岩石、风松、测量三脚架、气象杆、器材箱、线缆检修口、栈道桩；
- 南北两段静态屏障墙。

生成方式为内置 imagegen 生成后由脚本归一；提示词在 `sources/*-prompt.txt`，哈希在该目录 `MANIFEST.json`，入库 SHA256 记录在本仓库 `manifest.json`。场景里另有 32 处复用 `assets/art/yard-v2/`、10 处复用 `assets/art/reservoir/`，没有重复复制。

## 2026-11-20 山口剩余区域补齐（源码接入，待验收）

Codex 交付 `artifacts/district-rest-art-2026-11-20/`，主开发原样复制到 `assets/art/district-rest/`，未改像素，共 11 张：
- 北带、东带两张地面（2 px/世界像素，与前院地面有 40 px 叠接过渡）；
- 旧院围墙 4 段；
- 5 类专属道具：管道堆、仪器箱、告示框、信号杆、藤蔓石墩。

生成方式为内置 imagegen 生成后由脚本归一；提示词在 `sources/*-prompt.txt`，哈希在该目录 `MANIFEST.json`，入库 SHA256 记录在本仓库 `manifest.json`。场景摆设另复用 `yard-v2`、`reservoir`、`station` 的已入库素材，没有重复复制。

## 2026-11-21 第一阶段玩法美术 1A（源码接入，待验收）

Codex 交付 `artifacts/stage1-gameplay-art-2026-11-21/`，主开发原样复制到 `assets/art/stage1/`，未改像素，共 19 张：
- 冷影 4 帧；
- 锚定信标开、关两态与锚定圈；
- 扫频波纹；
- 实体推箱；
- 水塔裂隙激活与压制两态；
- 残缺定影铜片检视大图；
- `icons/` 下 7 枚 64px 图标。

来源与提示词见该目录 `PROVENANCE.md` 与 `sources/`，入库 SHA256 记录在本仓库 `manifest.json`。
