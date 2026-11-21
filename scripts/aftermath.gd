extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const BOARDS := {"district": Vector2(600, 1320), "reservoir": Vector2(3590, 1320), "station": Vector2(6690, 1320)}
const TITLES := {"published": "公开记录 · 协作接驳", "research": "现场研究 · 实验交接", "sealed": "集中校准器 · 封存交接"}
signal props_activated
var props: Dictionary = {}

@onready var game: Node = get_parent().get_parent()
@onready var station: Node2D = get_parent().get_node("Station")

func _ready() -> void:
	for region: String in BOARDS:
		var prop := EnvironmentProp.new(BOARDS[region], Rect2(-44, -71, 94, 52), Rect2(-32, -39, 64, 16), get_parent().get_node("Player"), _draw_board)
		prop.set_present(false)
		props[region] = prop
		add_child(prop)
	station.disposition_changed.connect(_sync_outcome)
	_sync_outcome()

func _sync_outcome(_outcome: String = "") -> void:
	var activated := false
	for prop: StaticBody2D in props.values():
		if not prop.present and station.disposition != "unresolved":
			activated = true
		prop.set_present(station.disposition != "unresolved")
		prop.queue_redraw()
	for body: StaticBody2D in get_tree().get_nodes_in_group("resident_bodies"):
		body.cooperation_available = station.disposition == "published"
		body.queue_redraw()
	queue_redraw()
	if activated:
		props_activated.emit()

func nearby_activity(point: Vector2) -> String:
	return "aftermath" if props[game.region].can_interact(point, 70.0) else ""

func report_evidence() -> String:
	var reference: String = station.REPORT_REFERENCE
	var received: bool = reference in str(game.investigation.facts.get("archive_endpoint", ""))
	var sent: bool = reference in str(game.investigation.facts.get("station_record", ""))
	if received and sent:
		return "报告对照：已核对两端纸本，" + reference + " 的端号与批次相符。旧箱收到报告却未转寄；抵达章不等于机构签收。这支持报告滞留旧端的解释，不能替代其他现场的实验。"
	if received:
		if station.met_shen:
			return "报告对照：已读旧箱留存袋，也已亲自找到沈砚；尚未核对发送簿中的端号和批次。"
		return "报告对照：已读旧箱留存袋，尚未核对发送簿中的端号和批次。旧信不能证明写信人此刻仍在站内，可继续寻找原始纸本。"
	if sent:
		return "报告对照：已读发送簿中的 " + reference + "，尚未核对旧接收箱的实物；沈砚的报告去向解释仍待接收端对照。此项核对不限制方案选择。"
	return "报告对照：尚未取得两端可对照的端号和批次。可重读校准纸及旧接收箱的留存袋，不影响已有方案与探索。"

func summary() -> String:
	if station.disposition == "unresolved":
		return "尚未配置本站设备。可以继续在现场观察与记录。\n\n" + game._mainline_hint() if game.investigation.facts.has("shen_handover") else "尚未形成调查结论。可以继续在现场观察与记录。"
	var handover := "署名完整附件已实际交接，地方可据原页否决复用摘要。" if game.investigation.facts.has("shen_handover") else "已与沈砚交谈并读过原始校准纸，署名完整附件尚未实际交接。"
	var lines: Array[String] = ["当前选择：" + str(station.OUTCOME_NAMES[station.disposition]), "\n" + handover + "旧报告去向另按两端纸本核对，不混作本次求助。", "\n" + report_evidence(), "\n原页与求助交接\n" + game._mainline_hint(), "\n现在可以做什么\n" + str(station.OUTCOME_TEXT[station.disposition]), "\n现场交接"]
	if game.investigation.total_passages > 0:
		lines.append("道路：" + {"natural": "保持原状，仍由实际手电条件选择去向。", "stabilized": "入口已固定；原返回口与普通山路保留。", "sealed": "监测点入口有围挡；普通山路与已有记录保留。"}[game.road.entrance_mode])
	else:
		lines.append("道路：尚无亲历通行记录，本交接单不推断未见出口。")
	if game.district.archive_found or game.district.met_lan or game.district.hoist.enabled or game.district.hoist.raised:
		lines.append("车间：" + ("已吊起记录器，保险扣固定。" if game.district.hoist.raised else "检修绞盘仍可在 B 台负载下操作。"))
	else:
		lines.append("车间：尚无现场交接记录，可自行调查。")
	lines.append("据点：" + ("现场监测台已接好。" if game.monitor_installed else ("已取回载荷记录器，可安装监测台。" if game.district.hoist.module_taken else "可继续调查工厂，已有工具与资料保留。")))
	if game.investigation.facts.has("region_reservoir"):
		lines.append("水库：桥" + ("已用闸钩固定" if game.reservoir.bridge_latched else "仍随回声窗口开关") + "；声路" + ("已消音。" if game.reservoir.silenced else "保持开放。"))
		lines.append("检修笼：撑杆" + ("挂起" if game.reservoir.service.latched else "释放") + "，接收头" + ("已取回。" if game.reservoir.service.cache_taken else "仍在笼内。"))
	lines.append("\n这些是当前现场的状态，不是评分清单。可继续探索，或重访校准站终端重新配置记录。")
	return "\n".join(lines)

func resident_response(id: String) -> String:
	match station.disposition:
		"published":
			return {"resident": "林岚：路和车间的对照有了纸本副本，讨论起来踏实些。要去其他现场，我可以跟你同行。", "keeper": "周弥：设备方案副本放在出发台旁。你处理过的桥和检修笼仍照原样，需要去别处就跟我走。", "shen": "沈砚：本站设备方案可以给各处对照，署名附件和求助仍须分别交接。需要回现场核对，我们可以同行。"}.get(id, "")
		"research":
			return {"resident": "林岚：便携发射器和车间灯不是一套开关。车间仍按实际负载工作，拿新工具回来也该一次只改一个条件。", "keeper": "周弥：带着发射器就不用反复跑回钟口了。不过消音闸合着时，新回声一样送不出去。", "shen": "沈砚：你可以带走发射器继续比对。它记录的是发出时的条件，不会因为你之后切灯就追回脉冲。"}.get(id, "")
		"sealed":
			return {"resident": "林岚：你停下的是山顶的集中发射，不是这里每一台机器。车间和那条路，仍照你在现场留下的状态工作。", "keeper": "周弥：山顶贴了封存签，水库的桥、分线器和笼门仍由这里的装置控制。需要检修时还可以来。", "shen": "沈砚：集中发射器停止接受新发送。已经离开的作用仍会抵达，北侧检修栈道也还在；封存没有替各地改接线。"}.get(id, "")
	return ""

func _draw_board(canvas: CanvasItem) -> void:
	if station.disposition == "unresolved":
		return
	var tint: Color = {"published": Color("dac58e"), "research": Color("9dbfb4"), "sealed": Color("b2b49e")}[station.disposition]
	var top := Vector2(0, -45)
	Art.prop(canvas, 14, Rect2(top - Vector2(42, 24), Vector2(84, 48)))
	match station.disposition:
		"published":
			for offset in 3:
				canvas.draw_rect(Rect2(top + Vector2(-15 + offset * 5, -16 + offset * 4), Vector2(21, 28)), Color("e1d6b6"))
				canvas.draw_line(top + Vector2(-10 + offset * 5, -8 + offset * 4), top + Vector2(1 + offset * 5, -8 + offset * 4), Color("7b8069"), 1.5)
		"research":
			Art.prop(canvas, 10, Rect2(top + Vector2(15, -22), Vector2(25, 42)))
			canvas.draw_arc(top + Vector2(25, -9), 9, 0, TAU, 24, tint, 2.0, true)
		"sealed":
			Art.prop(canvas, 9, Rect2(top + Vector2(5, -16), Vector2(42, 34)), Color("9ba59a"))
			canvas.draw_line(top + Vector2(6, -12), top + Vector2(41, 15), Color("d4caaa"), 5.0, true)
			canvas.draw_line(top + Vector2(41, -12), top + Vector2(6, 15), Color("d4caaa"), 5.0, true)

func _draw() -> void:
	if station.disposition == "unresolved":
		return
	var tint: Color = {"published": Color("dac58e"), "research": Color("9dbfb4"), "sealed": Color("b2b49e")}[station.disposition]
	for point: Vector2 in BOARDS.values():
		var title: String = TITLES[station.disposition]
		var width := Art.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(Art.font(), point + Vector2(-width / 2.0, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, tint)
