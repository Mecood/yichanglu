extends Node

# These facts extend the existing handoff log; local equipment keeps its own state.
const DEFAULTS := {"plan": "", "escort_step": 0, "escort_start": ""}
const POSTS := {"bank": Vector2(2010, 1150), "cage": Vector2(2340, 1120)}
const ESCORT := [Vector2(2050, 1200), Vector2(2050, 1250), Vector2(2010, 1360), Vector2(1880, 1490)]
const PRE := {
	"remainder_trace": ["perception_verified"],
	"remainder_tags": ["remainder_trace"],
	"release_instruction": ["remainder_trace"],
	"release_testimony": ["remainder_tags", "release_instruction"],
	"local_stop": ["release_testimony"],
	"joint_review": ["local_stop"],
	"site_mandate": ["joint_review"],
	"transfer_stopped": ["site_mandate"],
	"people_safe": ["transfer_stopped"],
	"custody_local": ["people_safe"],
	"custody_origin": ["custody_local"],
	"responsibility_received": ["custody_origin"],
	"cooperation_offer": ["responsibility_received"],
	"chapter_one_closed": ["cooperation_offer"]
}
const ROLES := {"remainder_trace": "liaison", "remainder_tags": "splitter", "release_instruction": "pump", "release_testimony": "shen", "local_stop": "keeper", "joint_review": "liaison", "site_mandate": "keeper", "transfer_stopped": "splitter", "people_safe": "keeper", "custody_local": "keeper", "custody_origin": "origin", "responsibility_received": "keeper", "cooperation_offer": "liaison", "chapter_one_closed": "liaison"}
const TEXT := {
	"remainder_trace": "许澄当面出示独立保管留底：清退04余项乙（分离垫片）、丙（接线压条）转入水库东岸分线器柜，原位装用，不是清点间旧盘的后续提货。原搬运簿的空白栏保留；需到柜前核束签，再核泵房纸夹里的本班调拨联。旧盘和湿纸继续原处分离。",
	"remainder_tags": "分线器原柜束签 / 清退04乙、丙\n\n在东岸原接线工位逐项核到：分离垫片仍夹在两路端子之间，接线压条仍固定旧接线；装用号与许澄独立留底相符。余件并未消失，也不是另一件旧盘。拆走垫片再把裸接头合装，会破坏这里的分离和接线条件。\n\n本班拆运联夹在柜门记录位，要求把这两件与旧盘并为一批；旧盘其实未到水库。尚未拆件。",
	"release_instruction": "泵房纸夹 / 本班放行件与回执联\n\n改造方现场主管原签：上次按简化摘要拆改，本班仍取走东岸分线器内04乙、丙，送回旧物清点间并箱；以‘保持响应，附件可撤’摘要放行。检修人员核联后才开柜拆件，本联未执行。\n\n前联：沈砚补送的分离、接线条件及暂缓请求，已由同一主管签收；本次仍签‘按原摘要办，不另占库位’。联合保管与救援协作处旧筛查栏只勾了批号齐全，没有核现场装用条件。\n\n回执先于本次放行签，原签留底可向沈砚核。同一签名先收风险页、后签继续放行，责任落在签字者；其他经手人是否知情，仍须分别查。",
	"release_testimony": "沈砚当面核对带来的束签抄页与放行件，交出纸夹中暂缓回执的原签副本：主管收件在前，继续拆运签在后。\n\n沈砚：第一次错拆时我也照过摘要。后来知道分离条件不该撤，我补了暂缓页，却没追到执行，还拖着完整附件。这里签的是我的漏项；不能再拿‘在研究’抵过去。水库要不要拆，由周弥看完整条件决定。\n\n持续承重记录的来源是沈砚带来的维护附件；是否亲历工厂，另按原调查记录核对。",
	"local_stop": "我在东岸向周弥出示柜内束签、放行件和沈砚的原签回执。周弥核对后拒绝执行本班拆件：‘这张新单还拿缺条件的摘要催拆。原页我早已收着，不能装没看见。我先停我的手；你们那边谁盖章，都不能替我说这里安全。’\n\n周弥把拆件单压回夹板：‘先不动，等你带完整意见回来。’许澄尚须当面收到这些材料。",
	"joint_review": "向许澄当面出示双重依据与周弥的拒拆记录。她对独立留底、回执先后和旧筛查栏逐项核过，承认组织审查只查批号、漏查实际维持条件。\n\n许澄：这不是地方人不肯配合，是我们漏查了。我把漏项具名送复核，不用我的来访身份压过周弥。先在柜前停本班拆运、带他离开作业线；旧盘暂不搬。已知的只是这批改动的责任链，源头仍要查。",
	"site_mandate": "与周弥约定现场处理：先到分线器原工位逐项核件、摘下本班拆运联，留具名停拆副本；不拆分离垫片，不将余件与旧盘并箱。之后沿东岸外侧检修路共同离开作业线。\n\n我选择的具体声路安排另记在本页末。已发出的回声不能用停新发送追回；没有要求改动桥闸、检修笼或校准站方案。",
	"transfer_stopped": "我在分线器柜前核对乙、丙仍在装用位，摘下本班拆运联，将周弥拒拆和许澄联合暂停副本留在原记录位。拆件没有开始，旧盘没有被搬来并箱。\n\n这次转运已停，余件维持原位分离及接线。周弥尚在作业区，须沿东岸外侧路陪他走到南侧安全停步点；他还没有离开，须到南侧再相互确认。",
	"people_safe": "我沿东岸外侧检修路实际接应周弥走出拆运作业线，在南侧停步点当面确认。他带着本班原联离开，未拆动柜内件，未受再次接触。\n\n周弥：外侧这段路不靠桥闸和检修笼。以后再碰上缺页的单子，我也先从这里退出去，等原页。",
	"custody_local": "南侧现场交接 / 周弥\n\n04乙、丙留在原分线器柜内，保持分离垫片和接线，不与旧盘合箱；这次拆运联由我收回。后续任何拆接先给我完整条件，我可拒绝。下一班先核在途响应，再决定是否检修。桥、声路、笼的实际状态分别留记，不随山顶方案重置。\n\n我留在南侧接应位，不回拆运线候命。协作处承担隔离用品与额外检修费用，须经人工回执确认，不转嫁给临时帮忙的人。旧盘仍需你与许澄回原处交代，我不替那里签收。",
	"custody_origin": "原清点间 / 主角与许澄共同保管核对\n\n我向许澄出示周弥的原位留置安排，并在原工作带亲近核对：旧盘与湿纸仍分开放置，无重复纸活动；原凭条、两轮指认及接触前后记录保留。本次不转移原物，也不与水库余件合箱。\n\n许澄具名承担隔离复核与下一班保管接应；未经地方保管人和持件人共同确认，不得搬运。主角不必独自承担未知接触，也不得以能力证据替别人判断可接触。她收下本次核物记录，与你同程回南侧。地方副本由你亲手交周弥，组织回执仍走检修袋，不代任何人签收。",
	"responsibility_received": "责任安排接收 / 周弥\n\n原清点间分离保管记录、两地停拆安排和沈砚漏项签认，已经你亲手带给我。我留地方副本，复核与费用承担件进入下一班检修袋，由协作处值守签收；另备同号留底，由你亲手交许澄，让她追收回执。仍走人工检修袋，旧D-04箱不再接件。\n\n地方可否决再拆，组织须补做现场复核与费用答复，沈砚须补全其余维护页。我会在南侧接应位等确切回件，不把‘已送出’说成费用已到账。",
	"cooperation_offer": "联合保管与救援协作处 / 许澄具名的有限合作邀请\n\n你把原页带给当事人，让他能拒绝不安全的拆运，也亲自停拆、陪人离开并收好两处保管安排。我愿正式邀请你参与清退04联合复核，因为这一次你把该做的事做到了人面前。\n\n范围只到共同调查、观察与保管接应；未知接触须双方同意，可中止、拒绝单独执行，不承担强制战斗或垫付。你须如实区分亲历与转述，告知干预可能改变的条件；不能用感知压过地方人的决定。组织须提供同伴、隔离条件及费用答复，并接受地方异议与漏审追责。\n\n接受后，下一阶段从整理完整维护页与核回执开始；不立即安排新案，不说明力量终极来源。也可暂缓回答，现有救援、原页和保管承诺不撤回。",
	"chapter_one_closed": "第一章 / 被拆开的保护\n\n我当面接受许澄提出的有限合作，保留中止未知接触和拒绝单独执行的权利，也承担如实记录、说明干预后果的责任。组织承诺同伴与隔离支持，地方保有拆接否决权；沈砚的拖交、主管收到风险仍放行、组织旧筛查的漏项分别留案，不互相抵销。\n\n我的异常感知有初步现场证据；旧盘与湿纸接触是本次觉醒的直接暴露条件，但力量终极来源仍未知。同批拆改破坏了各处不同的保护，不能用统一消除器处理。这次再转运已停，人员已离作业线，余件原位留置、纸盘原处分离。\n\n下一阶段入口：许澄与地方联系人共同复核维护页和保管回执。此处可自由复查旧地或保存离开；新的调查尚未开始。"
}

var game: Node2D
var state: Dictionary = DEFAULTS.duplicate()

func has_fact(id: String) -> bool:
	return game.investigation.facts.has(id)

func started() -> bool:
	return has_fact("remainder_trace")

func _at(role: String) -> bool:
	if role == "origin":
		return not game.get_tree().paused and game.verification.active() and game.verification.target().get("id", "") == "plate" and game.player.position.distance_to(game.prologue.position + Vector2(140, 80.22)) <= 30.0
	if role in ["splitter", "pump"]:
		var key: String = "reservoir_service_route" if role == "splitter" else "reservoir_archive"
		var props: Dictionary = game.reservoir.service.props if role == "splitter" else game.reservoir.props
		return not game.prologue.active and game.region == "reservoir" and props[key].can_interact(game.player.position, 70.0)
	var actor: Node2D = {"liaison": game.verification.actor, "keeper": game.reservoir.resident_body, "shen": game.station.resident_body}.get(role)
	return is_instance_valid(actor) and actor.visible and actor.can_interact(game.player.position, 70.0)

func can_record(id: String) -> bool:
	if has_fact(id):
		return false
	for requirement: String in PRE[id]:
		if not has_fact(requirement):
			return false
	return true

func can_act(action: String) -> bool:
	if action == "site_mandate":
		return false
	var id: String = "site_mandate" if action in ["plan_bank", "plan_quiet"] else action
	if not PRE.has(id) or not can_record(id):
		return false
	var role: String = ROLES[id]
	if not _at(role):
		return false
	if id == "transfer_stopped" and state.plan == "quiet" and (not game.reservoir.silenced or not game.reservoir.pulses.is_empty() or game.reservoir.echo_remaining > 0.0 or game.reservoir.service.remaining > 0.0):
		return false
	return id != "people_safe" or state.escort_step == ESCORT.size()

func act(action: String) -> String:
	if not can_act(action):
		return ""
	var id: String = "site_mandate" if action in ["plan_bank", "plan_quiet"] else action
	var role: String = ROLES[id]
	if role in ["splitter", "pump"]:
		if not game.activity_panel.visible or game.activity_id != ("chapter_splitter" if role == "splitter" else "chapter_pump"):
			return ""
	elif role != "origin" and (not game.dialogue.visible or game.activity_id != role):
		return ""
	if id == "site_mandate":
		state.plan = "bank" if action == "plan_bank" else "quiet"
	var text: String = TEXT[id]
	if id == "site_mandate":
		text += "\n\n选择：" + ("保留当前声路，原位停拆，从外侧普通路撤人。没有声称响应已经结束。" if state.plan == "bank" else "先亲手合上东岸消音闸，观察所有在途及接收响应结束，再到柜前停拆。若改主意，可向周弥改走外侧路。")
	if id == "chapter_one_closed" and not game.opening_enabled:
		text = text.replace("旧盘与湿纸接触是本次觉醒的直接暴露条件，但力量终极来源仍未知。", "这次接触对照只记本次所见，更早的觉醒经过尚无亲历记录；力量终极来源仍未知。")
	game.investigation.add_fact(id, text)
	if id == "transfer_stopped":
		state.escort_start = "cage" if game.reservoir.service.latched else "bank"
		_sync_keeper()
	return id

func choices(role: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var options: Dictionary = {
		"liaison": {"remainder_trace": "出示首次核验记录，核余货独立留底", "joint_review": "出示原签回执与地方拒拆，请联合复核", "cooperation_offer": "出示两地责任收件，询问正式合作条件", "chapter_one_closed": "接受有中止权与地方监督的有限合作"},
		"shen": {"release_testimony": "出示柜内束签与放行件，核先期风险回执"},
		"keeper": {"local_stop": "出示双重原签依据，请周弥决定是否拆运", "plan_bank": "保留当前声路，原位停拆走外侧路", "plan_quiet": "先消音等旧响应结束，再现场停拆", "people_safe": "在南侧当面确认已离作业线", "custody_local": "确认余件原位保管与地方否决权", "responsibility_received": "交回原清点间保管记录，落实两地责任收件"},
		"splitter": {"remainder_tags": "核对柜内装用号与同批束签", "transfer_stopped": "逐项核件，摘下本班拆运联并留停拆副本"},
		"pump": {"release_instruction": "核本班放行件与先期收件回执"}
	}.get(role, {})
	for action: String in options:
		if can_act(action):
			result.append({"text": options[action], "action": game._chapter_action.bind(action)})
	if role == "keeper" and has_fact("site_mandate") and not has_fact("transfer_stopped") and state.plan == "quiet":
		result.append({"text": "改走外侧路，保留当前设备安排", "action": game._chapter_change_plan})
	return result

func dialogue(role: String) -> String:
	if not started():
		return ""
	if role == "shen" and has_fact("release_testimony"):
		return "回执和我原来的暂缓页，你都带走了。我会补齐漏项，不再用研究抵交接。周弥看了以后是否拆，由他决定；把他实际的安排带给许澄。"
	if role == "keeper" and has_fact("local_stop"):
		if has_fact("responsibility_received"):
			return "两地的安排我已收下，下一班检修袋有专件。费用还没答复，我会追；你可以拿同号留底与许澄谈下一步，别把保管责任都揽在身上。"
		if has_fact("people_safe"):
			return "现在离开作业线了。我会留在南侧接应位。柜内件不拆，旧盘不运来；原清点间那份还要你和许澄回原处核，回来给我地方副本。"
		if has_fact("transfer_stopped"):
			return "本班原联收回了。你在前面慢些走，先沿柜外南下，再顺外侧路到南边停步点；离太远我会等。走到那里再相互确认，我会带好本班原联。"
		return "原页我看过了，本班我不拆。许澄得亲自核这两份原签；她核过后，你陪我把柜前的拆运联摘下，再走外侧路。桥和笼不必替我全改一遍。"
	if role == "liaison":
		if has_fact("chapter_one_closed"):
			return "合作范围就按我们共同签的来。先复核维护页和回执，未知接触随时能停，地方意见不能再被一行摘要盖过去。今天先把人和物留在能安全继续生活的位置。"
		if has_fact("cooperation_offer"):
			return "这份邀请有明确边界：有人陪同，你可拒绝未知接触；组织补做漏审和费用答复，地方能否决拆接。你愿意承担如实记录和说明干预后果的责任吗？可以先不答，保管承诺不会收回。"
		if has_fact("custody_origin"):
			return "原台边已经核过，盘与纸继续分开放。我负责隔离复核与保管接应；把地方副本带给南侧的周弥，收好他给我的同号留底。"
		if has_fact("custody_local"):
			return "周弥那边的安排请带上，我们一起回原清点间，核纸盘还在原位分开，再把谁接手保管说清楚。水库的事，等你当面给我看记录。"
		if has_fact("joint_review"):
			return "旧筛查只核批号，是我们的失察，我会具名补查。柜内件先原位停拆，陪周弥离开作业线；旧盘仍原处分离。两地都有具体接手的人，才谈下一步合作。"
		return "我给你的独立留底指向东岸分线器。先核柜内束签，再看泵房本班放行件；如果收到过暂缓意见仍要求拆运，就带原签请沈砚对。你告诉周弥以后，也把他的决定亲自带给我。"
	return ""

func current_goal() -> String:
	for id: String in PRE:
		if has_fact(id):
			continue
		return {
			"remainder_trace": "向许澄出示首次核验记录，核清退04余货独立留底。",
			"remainder_tags": "去水库东岸分线器原柜核装用束签；旧盘留原处分离。",
			"release_instruction": "余件仍装在分线器里。到泵房原纸夹核本班放行件与回执。",
			"release_testimony": "带束签与放行件到校准站，当面请沈砚核暂缓回执原签。",
			"local_stop": "原签证明风险意见先送到。带双重依据给东岸周弥，由他决定本班拆运。",
			"joint_review": "周弥已拒拆。向东岸许澄出示原签和地方决定，请她联合复核漏审。",
			"site_mandate": "联合暂停已有依据。向周弥选择保留声路走外侧路，或先消音核旧响应。",
			"transfer_stopped": "去原分线器逐项核件、摘本班拆运联。" + ("先亲手消音并等在途/接收响应结束；可找周弥改走外侧路。" if state.plan == "quiet" else "保留原接线原位停拆，不必改桥或笼。"),
			"people_safe": "周弥已到分线器南侧的外侧停步处。走近当面确认已离作业线，再落实保管。" if int(state.escort_step) == ESCORT.size() else "本班拆运已停。先接近周弥，沿柜外路南下到分线器南侧；离远他会等，到达后还要当面确认。",
			"custody_local": "在南侧与周弥明确余件原位保管、地方否决权和下一班检修责任。",
			"custody_origin": "向许澄提出同去原清点间，在原台边亲核纸盘分离与保管接手。",
			"responsibility_received": "原清点间保管已核。随许澄同程回南侧，把记录当面交周弥纳入检修袋，再向在场许澄出示同号留底。",
			"cooperation_offer": "两地责任已实际收件。向同在南侧接应位的许澄出示留底，询问有责任边界的正式合作。",
			"chapter_one_closed": "许澄已提出有限合作。可当面接受或暂缓；保管和救援承诺不撤回。"
		}[id]
	return "第一章已收束：接受有限合作。可自由复查旧地；下一阶段从联合复核维护页和保管回执开始。"

func _sync_keeper() -> void:
	if not has_fact("transfer_stopped"):
		return
	var step: int = int(state.escort_step)
	var local: Vector2 = POSTS[state.escort_start] if step == 0 else ESCORT[step - 1]
	game.reservoir.chapter_keeper_position = local
	game.reservoir._sync_keeper()

func _physics_process(delta: float) -> void:
	if not has_fact("transfer_stopped") or has_fact("people_safe") or int(state.escort_step) >= ESCORT.size() or game.region != "reservoir" or game.prologue.active or not game.session_ready:
		return
	var body: Node2D = game.reservoir.resident_body
	var target: Vector2 = game.reservoir.ORIGIN + ESCORT[int(state.escort_step)]
	var point: Vector2 = body.global_position
	if game.player.position.distance_to(point) > 155.0 or (game.player.position - point).dot(point.direction_to(target)) <= 0.0:
		return
	var next: Vector2 = point.move_toward(target, minf(180.0, game.player.speed) * delta)
	if next.distance_to(game.player.position) < 28.0 or not game.reservoir.walkable_position(next):
		return
	body.relocate(next - game.reservoir.ORIGIN)
	game.reservoir.chapter_keeper_position = body.position
	if next.distance_to(target) <= 3.0:
		state.escort_step = int(state.escort_step) + 1
		game._save_progress()

func to_data() -> Dictionary:
	return state.duplicate()

func from_data(data: Dictionary) -> void:
	state = data.duplicate()
	game.reservoir.chapter_keeper_position = Vector2.INF
	if has_fact("transfer_stopped"):
		_sync_keeper()
	else:
		game.reservoir._sync_keeper()

static func valid_data(data: Variant, facts: Dictionary) -> bool:
	if not data is Dictionary or data.size() != DEFAULTS.size() or data.get("plan") not in ["", "bank", "quiet"]:
		return false
	if data.get("escort_start") not in ["", "bank", "cage"] or (data.escort_start != "") != facts.has("transfer_stopped"):
		return false
	var step: Variant = data.get("escort_step")
	if not (step is int or step is float) or not is_finite(float(step)) or float(step) != float(int(step)) or step < 0 or step > ESCORT.size():
		return false
	for id: String in PRE:
		if not facts.has(id):
			continue
		if not facts[id] is String or facts[id].strip_edges().is_empty():
			return false
		for requirement: String in PRE[id]:
			if not facts.has(requirement):
				return false
	if (data.plan != "") != facts.has("site_mandate") or step > 0 and not facts.has("transfer_stopped"):
		return false
	return not facts.has("people_safe") or int(step) == ESCORT.size()
