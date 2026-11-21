extends RefCounted

const EXIT_NAMES := {"B": "调查据点", "M": "道路监测点", "O": "隐藏旧建筑"}
const HISTORY_LIMIT: int = 12
const COURTYARD_GATE_FACT := "courtyard_gate_opened"
const MATERIAL_FACTS := ["lan_materials", "keeper_materials"]
const CHAPTER_FACTS := preload("res://scripts/chapter_one.gd").PRE
const MAINLINE_FACTS := ["shen_handover", "help_dispatched", "help_courier", "contact_reply", "clearance_register", "meeting_prepared", "meeting_notified", "liaison_met", "object_provenance", "perception_verified"]

var facts: Dictionary = {}
var passages: Array[String] = []
var condition_counts: Dictionary = {true: 0, false: 0}
var returns_seen: Dictionary = {}
var total_passages: int = 0

func add_fact(id: String, text: String) -> void:
	facts[id] = text

func record_passage(source: String, light: bool, destination: String, mode: String = "natural") -> void:
	total_passages += 1
	var text := "%s → %s；跨线时手电%s。" % [EXIT_NAMES[source], EXIT_NAMES[destination], "开启" if light else "关闭"]
	if source != "M":
		text += "（返回口" + ("；监测点已稳定" if mode == "stabilized" else "；监测点已封闭" if mode == "sealed" else "") + "）"
	elif mode != "natural":
		text += "（入口已稳定）" if mode == "stabilized" else "（入口已封闭）"
	passages.append("%d. %s" % [total_passages, text])
	if passages.size() > HISTORY_LIMIT:
		passages.pop_front()
	if source == "M" and mode == "natural":
		condition_counts[light] += 1
	elif destination == "M":
		returns_seen[source] = true

# Facts that copy a paper, slip or letter verbatim; the journal shows them in the handwritten face.
const HAND_FACTS := ["document_1", "document_2", "archive_endpoint", "factory_archive", "reservoir_archive", "station_record", "clearance_register", "shen_handover", "contact_reply", "meeting_prepared", "watch_picked", "copper_shard", "rift_suppressed"]
const HAND_START := "\u0001"
const HAND_END := "\u0002"

func render(section: String = "all", hand_marks: bool = false) -> String:
	var lines := PackedStringArray()
	if section != "passages":
		lines.append("现场实验对照\n同一组条件保留最近结果；旧记录保留原文。\n" if section == "experiments" else "观察事实\n")
		var found := false
		for id: String in facts:
			if section == "experiments" and not _is_experiment(id):
				continue
			found = true
			var fact: String = facts[id]
			if id in ["mode_stabilized", "mode_sealed"]:
				fact = fact.replace("监测点入口当前已", "曾观察到监测点入口已")
			lines.append((HAND_START + fact + HAND_END if hand_marks and id in HAND_FACTS else fact) + "\n")
		if not found:
			lines.append("暂无现场实验记录。改变一个条件并观察结果后，可在这里对照。" if section == "experiments" else "暂无现场发现。记录只收录你实际见到、读到或做过的事。")
	if section not in ["facts", "experiments"]:
		lines.append("\n通行实验（最近 %d 次，累计 %d 次）\n" % [passages.size(), total_passages])
		if passages.is_empty():
			lines.append("尚无通行记录；每次实际到达后自动记下条件和结果。")
		else:
			for passage: String in passages:
				# 旧版已保存完整字符串，仅修正显示，保留原始调查数据。
				if "调查据点 → 道路监测点；" in passage or "隐藏旧建筑 → 道路监测点；" in passage:
					passage = passage.replace("（入口已稳定）", "（返回口；监测点已稳定）").replace("（入口已封闭）", "（返回口；监测点已封闭）")
				lines.append(passage)
		lines.append("\n已观察规律\n")
		if condition_counts[true] > 0 and condition_counts[false] > 0:
			lines.append("从监测点跨线：开灯时回到据点，关灯时抵达隐藏旧建筑。")
			lines.append("已分别观察：开灯 %d 次，关灯 %d 次。可继续重复验证。" % [condition_counts[true], condition_counts[false]])
		else:
			lines.append("尚无足够的对照结果。记录不会替你补上未经历的答案。")
		for source: String in returns_seen:
			lines.append("已亲自走过：%s的返回口通向道路监测点。" % EXIT_NAMES[source])
	lines.append("\n未验证假设\n观察事实未必等于解释。可返回现场改变一个条件，再比较结果。")
	return "\n".join(lines)

static func _is_experiment(id: String) -> bool:
	for prefix: String in ["experiment_", "echo_", "calibration_", "factory_foot_", "factory_weight_", "measurement_", "site_measurement_", "reservoir_measurement"]:
		if id.begins_with(prefix):
			return true
	return false

func to_data() -> Dictionary:
	return {"facts": facts.duplicate(), "passages": passages.duplicate(), "condition_counts": {"on": condition_counts[true], "off": condition_counts[false]}, "returns_seen": returns_seen.keys(), "total_passages": total_passages}

func from_data(data: Dictionary) -> void:
	facts = data.facts.duplicate()
	passages.assign(data.passages)
	condition_counts = {true: int(data.condition_counts.on), false: int(data.condition_counts.off)}
	returns_seen.clear()
	for source: String in data.returns_seen:
		returns_seen[source] = true
	total_passages = int(data.total_passages)
