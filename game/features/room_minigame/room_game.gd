class_name RoomGame
extends RefCounted
## มินิเกม "ห้องในหอคอย" (Game Design v2 — Git คือเครื่องมือเอาตัวรอด ไม่ใช่สิ่งที่ถูกสั่งให้พิมพ์)
##
## ของทุกชิ้นในห้องคือไฟล์จริงใน repo ของผู้เล่น โลกมีกฎของตัวเองที่ทำร้ายผู้เล่น
## และมีแค่คาถา Git เท่านั้นที่ใช้รับมือได้:
##   • คลื่นโกลาหล  — มาทุก N การกระทำ ทำลายของที่ "ยังไม่ปลอดภัย" (ยังไม่จารึก) → ผู้เล่นต้อง commit เอง
##                    ของที่จารึกแล้วแต่ถูกแก้จะถูกสาป (เนื้อหาเพี้ยน) → git restore ฟื้นคืนจากคัมภีร์ได้
##   • คำสาป       — ม้วนคำสาปที่ถูกจารึกลงคัมภีร์จะกัดกินหัวใจทุกคลื่น → ต้องย้อนกาล (reset) เอาออก
##   • มิติผี       — branch ที่ไม่ควรมีอยู่ดูดพลังทุกคลื่น → ต้องปิดมิติ (branch -d)
##   • ของที่ปรากฏตามเวลา (spawns) และเมื่อสำเร็จเป้าหมาย (ดู LevelMission objective key "spawn")
## หัวใจหมด = แพ้ เริ่มชั้นใหม่ได้ทันที
##
## ไม่มี UI และไม่แตะไฟล์เอง: คืน "actions" ให้ผู้เรียก (SandboxGameView / tests) นำไปทำกับ sandbox
## actions: {"write": path, "content": text} | {"delete": path}
## events:  {"type": ..., "text": ..., "path": ...} สำหรับแสดงผลในห้อง
##
## คีย์ "room" ในขั้น gameplay ของไฟล์ด่าน:
##   hearts        จำนวนหัวใจ (ค่าเริ่มต้น 3)
##   wave_every    มีคลื่นทุกกี่การกระทำ (0 = ไม่มีคลื่น)
##   first_wave    คลื่นแรกที่การกระทำที่เท่าไร (ค่าเริ่มต้น = wave_every)
##   safe          "committed" (ค่าเริ่มต้น: ปลอดภัยเมื่อจารึกแล้วเท่านั้น) | "staged" (แท่นเตรียมมีโล่ป้องกัน)
##   items         {path: {"kind": "fragment|curse|key|note", "name": "ชื่อในโลก", "style": "proclamation" (ไม่บังคับ: หน้าตาตอนหยิบอ่าน)}}
##   spawns        [{"turn": n, "path", "content", "kind", "name"}] ปรากฏเมื่อถึงการกระทำที่ n
##   respawn       true = เศษที่สลายจะก่อตัวใหม่ในการกระทำถัดไป (เสียหัวใจแทนการแพ้ทันที)
##   phantoms      ["ghost"] ชื่อ branch ผีที่ดูดหัวใจทุกคลื่นจนกว่าจะถูกลบ
##   hidden_dimensions true = ห้องไม่บอกชื่อมิติ (ป้ายรอยแยกเป็น "?", มิติผีบอกแค่จำนวน) จนกว่าผู้เล่นจะสำรวจมิติเอง
##                 ด้วย git branch / git branch -a|--all / git log ... --all (ค่าเริ่มต้น false = เห็นชื่อตั้งแต่แรก)
##   wrong_say     หัวใจที่เสียเมื่อเอ่ยรหัสผิด (ค่าเริ่มต้น 1)
##   blind         true = ห้องไม่บอกสถานะของเศษคัมภีร์จนกว่าผู้เล่นจะร่าย git status (ใช้ในด่านหยั่งสถานะ)
##   needs_tome    คลื่นทำร้ายผู้เล่นถ้าคัมภีร์ยังไม่พร้อมรองรับ (ค่าเริ่มต้น false = ไม่ตรวจ)
##                 true    = ต้องมีคัมภีร์ (git init / git clone แล้ว) — คัมภีร์ว่างก็นับ
##                 "pages" = ต้องมีหน้าในคัมภีร์อย่างน้อย 1 หน้า (commit ในเครื่อง) — คัมภีร์ว่างจาก git init ยังไม่นับ
##   portal        true = ประตูวนสีม่วงบนลานคือประตูมิติที่ยังหลับ — git init ปลุกประตูเป็นทอง
##                 คัมภีร์ลอยออกมาลงแท่น แล้วเวลเดินเข้าสู่มิติแรก (main) · ไม่มี wave_every = ลานไม่มีภัย
##                 มี wave_every ด้วย = ประตูที่หลับพ่นภูตและคลื่นออกมา (ใช้คู่กับ needs_tome) จนกว่าคัมภีร์จะถือกำเนิด
##   sync_required true = คลื่นทำร้ายถ้าคัมภีร์ไม่ตรงกับคลังเวทกลาง (ยังไม่ผูก / ตามหลัง / นำหน้า) → pull / push
##   cursed        [paths] ของที่ถูกสาปไว้ตั้งแต่เริ่ม (ให้ห้องแสดงว่าถูกสาป)
##   sealed        [paths] ของที่ถูกผนึก: ยังอยู่ในห้อง (ผู้เล่นเห็นว่ามีบางอย่างอยู่บนผ้าปู/แท่น) แต่หยิบอ่านด้วยตาไม่ได้
##                 ห้องบอก SEALED_TEXT แทนเนื้อหา — ต้องร่ายคาถาเทียบรอยจึงรู้ว่าเขียนอะไร (เช่น นามแท้ที่แอบขึ้นแท่นในชั้น 7)
##   forbidden     [{"pattern": regex, "text": ..., "damage": 1}] คาถาที่โลกลงโทษทันทีเมื่อร่าย
##                 (เช่น คลี่ม้วนประวัติทั้งม้วนแทนที่จะดูแค่ไม่กี่บันทึก) — สอนให้เลือกรูปแบบคาถาที่ใช่
##   max_commits   คัมภีร์รับการจารึกได้ไม่เกินจำนวนนี้ ถ้าเกิน คลื่นทุกครั้งดูดพลัง (สอน commit --amend / merge --abort)
##   battle        ศัตรูในห้อง (ด่านแรก ๆ ที่ยังไม่มีไฟล์ให้ปกป้อง — ศัตรูคือสิ่งที่บีบให้ร่ายคาถาให้ถูก)
##                 {"imps": {"name", "start": [ระยะ..], "every", "first", "distance", "banish": regex},
##                  "boss": {"name", "hp", "attack_every", "first_attack", "damage"}}
##                 imps: ภูตเดินเข้าหาทีละช่องทุกการกระทำ ถึงตัว = เสียหัวใจ · คาถาที่ตรง banish (เช่น git --version) เผาภูตทั้งหมด
##                 boss: โจมตีทุก attack_every การกระทำ · ทุกเป้าหมายที่สำเร็จ = ฟาดบอสหนึ่งครั้ง (on_objective_done)
##                 gate: {"name"} ผู้เฝ้าประตูที่ไม่สู้ แต่ถามนาม/ตราประทับ — ค่าที่ตั้งด้วย git config ถูกจารึกบนบานประตู
##                       เป้าหมายสุดท้ายสำเร็จ = ประตูเปิด
##   essential     [paths] ของที่ห้ามหาย — ถ้าหายไปจากพื้นที่ทำงาน (เช่น reset --hard) แพ้ทันที
## คำสาปบนแท่นเตรียมตอนคลื่นมา: โล่แท่นแตกและเสียหัวใจ (สอนให้เลือกของขึ้นแท่นเอง)

const CORRUPTED_TEXT := "[ถูกสาป] อักขระบนแผ่นนี้ถูกพลังโกลาหลกัดกินจนอ่านไม่ออก — คัมภีร์ยังจำฉบับเดิมไว้\n"
## ข้อความในห้องเมื่อหยิบของที่ถูกผนึก (sealed) — แทนเนื้อหา ไม่มีอักขระของจริงหลุดออกมา
const SEALED_TEXT := "อักขระถูกผนึก อ่านด้วยตาไม่ได้ — ต้องเทียบรอยบนแท่นกับคัมภีร์"
## คาถาสำรวจมิติที่เปิดเผยชื่อมิติในห้อง hidden_dimensions
const REVEAL_DIMENSIONS := ["^git\\s+branch(\\s+(-a|--all))?\\s*$", "^git\\s+log\\b.*--all"]
const STATE_DESK := "desk"         # untracked หรือแก้ไขแต่ยังไม่ขึ้นแท่น
const STATE_ALTAR := "altar"       # staged
const STATE_TOME := "tome"         # จารึกแล้วและไม่มีการแก้ค้าง
const STATE_CURSED := "cursed"     # ถูกจารึกแล้วแต่เนื้อหาถูกแก้ (รอฟื้นคืน)
const STATE_CONFLICT := "conflict" # มิติปะทะ

## ป้ายสถานะในห้อง: ภาษาโลกเวท + คำใน Git จริง (เชื่อมสิ่งที่ห้องแสดงกับผลของ git status)
const GIT_LABELS := {
	"untracked": "ไร้ตรา (untracked)",
	"modified": "ถูกแก้ (modified)",
	"staged": "บนแท่น (staged)",
	"staged_modified": "บนแท่นแต่ถูกแก้ต่อ (staged + modified)",
	"cursed": "ถูกสาป (modified)",
	"conflict": "มิติปะทะ (conflict)",
	"committed": "จารึกแล้ว",
}

var hearts := 3
var max_hearts := 3
var turn := 0
var wave_every := 0
var first_wave := 0
var safe_mode := "committed"
var respawn := false
var blind := false
var revealed := false
var wrong_say_damage := 1
var needs_tome := false
## needs_tome: "pages" — คัมภีร์ต้องมีหน้า (commit ในเครื่อง) อย่างน้อย 1 หน้า ไม่ใช่แค่มีคัมภีร์
var tome_needs_pages := false
var portal := false
## hidden_dimensions: ห้องซ่อนชื่อมิติจนกว่าผู้เล่นจะสำรวจมิติ (dimensions_revealed = true แล้วไม่ซ่อนอีก)
var hidden_dimensions := false
var dimensions_revealed := true
var sync_required := false
var essential: Array[String] = []
var forbidden: Array[Dictionary] = []
## ศัตรู (battle): ระยะของภูตแต่ละตัว (1 = ประชิด) และบอส
var imps: Array[int] = []
var imp_config: Dictionary = {}
var boss: Dictionary = {}
var boss_hp := 0
## ผู้เฝ้าประตู: ค่าที่จารึกบนประตูแล้ว {config key: value} และประตูเปิดหรือยัง
var gate: Dictionary = {}
var engraved: Dictionary = {}
var gate_open := false
var banished_total := 0
var max_commits := 0
var _seen_essential: Dictionary = {}
var items: Dictionary = {}
var spawns: Array[Dictionary] = []
var phantoms: Array[String] = []
var _pending_respawn: Array[Dictionary] = []
var _contents: Dictionary = {}
## path ที่ถูกผนึก (คีย์ "sealed") — เห็นในห้องแต่หยิบอ่านไม่ได้
var sealed: Dictionary = {}
## path ที่คลื่นสาปไว้และยังไม่ถูกฟื้นคืน
var _corrupted: Dictionary = {}
## สิ่งที่ห้องเห็นจาก snapshot ล่าสุด (อัปเดตใน describe) — ใช้วาดลานโกลาหลเท่านั้น ไม่มีผลต่อกฎ
var active_phantoms: Array[String] = []
var sync_text := ""
var has_tome := false
## คัมภีร์ผ่านเงื่อนไข needs_tome แล้วหรือยัง (true = มีคัมภีร์ · "pages" = มีหน้าแล้ว)
var tome_ready := false
var page_count := 0
var branch_names: Array[String] = []
var current_branch := ""
## path ที่มีอยู่จริงในพื้นที่ทำงานล่าสุด (ผู้เรียกตั้งค่าก่อน on_turn ผ่าน set_present)
var _present: Dictionary = {}


static func from_config(config: Dictionary) -> RoomGame:
	var game := RoomGame.new()
	game.max_hearts = int(config.get("hearts", 3))
	game.hearts = game.max_hearts
	game.wave_every = int(config.get("wave_every", 0))
	game.first_wave = int(config.get("first_wave", game.wave_every))
	game.safe_mode = str(config.get("safe", "committed"))
	game.respawn = bool(config.get("respawn", false))
	game.blind = bool(config.get("blind", false))
	game.wrong_say_damage = int(config.get("wrong_say", 1))
	# needs_tome: true = ต้องมีคัมภีร์ · "pages" = ต้องมี commit ในเครื่องอย่างน้อย 1 · ไม่ระบุ/ค่าอื่น = ไม่ตรวจ
	var tome_rule: Variant = config.get("needs_tome", false)
	game.tome_needs_pages = tome_rule is String and tome_rule == "pages"
	game.needs_tome = game.tome_needs_pages or (tome_rule is bool and tome_rule)
	# portal: ประตูมิติที่หลับ (ใช้ร่วมกับ wave_every ได้ — ประตูพ่นคลื่นจนกว่าคัมภีร์จะถือกำเนิด)
	game.portal = bool(config.get("portal", false))
	# hidden_dimensions: ซ่อนชื่อมิติจนกว่าจะร่าย git branch [-a|--all] หรือ git log ... --all (ไม่ระบุ = เห็นชื่อเลย)
	game.hidden_dimensions = bool(config.get("hidden_dimensions", false))
	game.dimensions_revealed = not game.hidden_dimensions
	game.sync_required = bool(config.get("sync_required", false))
	for path in config.get("cursed", []):
		game._corrupted[str(path)] = true
	# sealed: ของที่หยิบอ่านด้วยตาไม่ได้ (ยังแสดงในห้อง) — ไม่ระบุ = อ่านได้ทุกแผ่น
	for path in config.get("sealed", []):
		game.sealed[str(path)] = true
	for path in config.get("essential", []):
		game.essential.append(str(path))
	game.items = (config.get("items", {}) as Dictionary).duplicate(true)
	for spawn in config.get("spawns", []):
		game.spawns.append(spawn)
		game.items[str(spawn["path"])] = {"kind": str(spawn.get("kind", "fragment")), "name": str(spawn.get("name", spawn["path"]))}
	for phantom in config.get("phantoms", []):
		game.phantoms.append(str(phantom))
	for rule in config.get("forbidden", []):
		game.forbidden.append(rule)
	game.max_commits = int(config.get("max_commits", 0))
	var battle: Dictionary = config.get("battle", {})
	game.imp_config = battle.get("imps", {})
	for distance in game.imp_config.get("start", []):
		game.imps.append(int(distance))
	game.boss = battle.get("boss", {})
	game.boss_hp = int(game.boss.get("hp", 0))
	game.gate = battle.get("gate", {})
	return game


func has_battle() -> bool:
	return not imp_config.is_empty() or not boss.is_empty() or not gate.is_empty()


func boss_alive() -> bool:
	return not boss.is_empty() and boss_hp > 0


## จำนวนการกระทำก่อนบอสโจมตีครั้งถัดไป (-1 = ไม่มีบอส/บอสล้มแล้ว)
func turns_until_boss_attack() -> int:
	if not boss_alive():
		return -1
	var every := int(boss.get("attack_every", 0))
	var first := int(boss.get("first_attack", every))
	if every <= 0:
		return -1
	if turn < first:
		return first - turn
	var since := (turn - first) % every
	return every - since if since != 0 else every


## เป้าหมายสำเร็จ = คาถาฟาดบอสหนึ่งครั้ง
func on_objective_done(objective: Dictionary = {}, command: String = "", final := false) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not gate.is_empty():
		return _gate_objective_done(objective, command, final)
	if not boss_alive():
		return events
	boss_hp -= 1
	var name := str(boss.get("name", "บอส"))
	if boss_hp <= 0:
		imps.clear()
		events.append({"type": "boss_down", "text": "%s แตกสลายเป็นผุยผง! ภูตทั้งหมดหนีกลับไปในความมืด" % name})
	else:
		events.append({"type": "boss_hit", "text": "คาถาของนายฟาด %s! (เหลือพลัง %d/%d)" % [name, boss_hp, int(boss.get("hp", 1))]})
	return events


## ผู้เฝ้าประตู: คาถาตั้งค่า (git config <key> <value>) จารึกค่าลงบนประตู · เป้าหมายสุดท้าย = ประตูเปิด
func _gate_objective_done(objective: Dictionary, command: String, final: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if str(objective.get("type", "")) == "config_set":
		var tokens := LevelMission.tokenize(command)
		var key := str(objective.get("key", ""))
		var value := str(tokens[tokens.size() - 1]) if tokens.size() >= 4 else ""
		engraved[key] = value
		events.append({"type": "engrave", "key": key, "value": value,
				"text": "%s จารึก \"%s\" ลงบนบานประตู" % [str(gate.get("name", "ผู้เฝ้าประตู")), value]})
	if final and not gate_open:
		gate_open = true
		events.append({"type": "gate_open", "text": "บานประตูหินเลื่อนเปิดออก — แสงจากชั้นถัดไปสาดเข้ามา"})
	return events


## ศัตรูเดินหนึ่งจังหวะ (เรียกจาก on_turn)
func _resolve_battle(command: String, events: Array[Dictionary]) -> void:
	if imp_config.is_empty() and boss.is_empty():
		return
	var imp_name := str(imp_config.get("name", "ภูตโกลาหล"))
	var banish := str(imp_config.get("banish", ""))
	var regex := RegEx.create_from_string(banish) if not banish.is_empty() else null
	if regex != null and regex.is_valid() and regex.search(command.strip_edges()) != null:
		if imps.is_empty():
			events.append({"type": "banish", "count": 0, "text": "แสงจากวงเวทสว่างวาบ… แต่ไม่มีภูตให้เผา"})
		else:
			events.append({"type": "banish", "count": imps.size(), "text": "แสงจากวงเวทเผา%s %d ตัวจนสิ้นซาก!" % [imp_name, imps.size()]})
			banished_total += imps.size()
			imps.clear()
	else:
		var survivors: Array[int] = []
		for distance in imps:
			if distance - 1 <= 0:
				_damage(1, events, "%s กระโจนเข้าข่วนนาย!" % imp_name)
			else:
				survivors.append(distance - 1)
		imps = survivors
	if is_failed():
		return
	if not imp_config.is_empty() and (boss.is_empty() or boss_alive()):
		var every := int(imp_config.get("every", 0))
		var first := int(imp_config.get("first", every))
		if every > 0 and turn >= first and (turn - first) % every == 0:
			imps.append(int(imp_config.get("distance", 3)))
			events.append({"type": "imp_spawn", "text": "%s คลานออกมาจากความมืด!" % imp_name})
	if boss_alive():
		var every_attack := int(boss.get("attack_every", 0))
		var first_attack := int(boss.get("first_attack", every_attack))
		if every_attack > 0 and turn >= first_attack and (turn - first_attack) % every_attack == 0:
			_damage(int(boss.get("damage", 1)), events, "%s ฟาดกำปั้นหินลงมา!" % str(boss.get("name", "บอส")))


func is_failed() -> bool:
	return hearts <= 0


func has_waves() -> bool:
	return wave_every > 0


## จำนวนการกระทำก่อนคลื่นถัดไป (-1 = ไม่มีคลื่น)
func turns_until_wave() -> int:
	if not has_waves():
		return -1
	if turn < first_wave:
		return first_wave - turn
	var since := (turn - first_wave) % wave_every
	return wave_every - since if since != 0 else wave_every


## ของที่ต้องเกิดตั้งแต่ก่อนเริ่ม (turn 0)
func initial_actions() -> Array[Dictionary]:
	return _spawn_actions(0)


## เรียกหลังผู้เล่นทำหนึ่งการกระทำ (คำสั่งในวงร่ายเวท / บันทึกไฟล์ / เอ่ยคำ)
## snapshot = สถานะหลังการกระทำ, tracked_clean = path ที่ถูกจารึกและไม่มีการแก้ค้าง
func on_turn(snapshot: GitRepositorySnapshot, command: String = "") -> Dictionary:
	var actions: Array[Dictionary] = []
	var events: Array[Dictionary] = []
	if is_failed():
		return {"actions": actions, "events": events, "wave": false}

	turn += 1
	var tokens := LevelMission.tokenize(command)
	if tokens.size() >= 2 and tokens[0] == "git" and tokens[1] == "status":
		revealed = true
	if not dimensions_revealed and reveals_dimensions(command):
		dimensions_revealed = true
	_resolve_battle(command, events)
	if is_failed():
		return {"actions": actions, "events": events, "wave": false}
	for rule in forbidden:
		var regex := RegEx.create_from_string(str(rule["pattern"]))
		if regex != null and regex.is_valid() and regex.search(command.strip_edges()) != null:
			_damage(int(rule.get("damage", 1)), events, str(rule["text"]))
			if is_failed():
				return {"actions": actions, "events": events, "wave": false}

	var respawning := {}
	for pending in _pending_respawn:
		respawning[pending["path"]] = true
		actions.append({"write": pending["path"], "content": pending["content"]})
		_corrupted.erase(pending["path"])
		events.append({"type": "respawn", "path": pending["path"], "text": "%s ก่อตัวขึ้นใหม่จากเศษแสง" % _name(pending["path"])})
	_pending_respawn.clear()

	for action in _spawn_actions(turn):
		actions.append(action)
		events.append({"type": "spawn", "path": action["write"], "text": "%s ร่วงลงมาบนผ้าปู!" % _name(action["write"])})

	for path in essential:
		if _present.has(path):
			_seen_essential[path] = true
		elif _seen_essential.has(path) and not respawning.has(path):
			_damage(hearts, events, "%s หายไปจากโลกแล้ว — ไม่มีทางนำกลับมา!" % _name(path), path)
			return {"actions": actions, "events": events, "wave": false}

	var is_wave := has_waves() and turn >= first_wave and (turn - first_wave) % wave_every == 0
	if is_wave:
		_resolve_wave(snapshot, actions, events)
	return {"actions": actions, "events": events, "wave": is_wave}


## เอ่ยคำผิด (ปริศนาประตูผนึก) — เสียหัวใจ
func on_wrong_say() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if wrong_say_damage > 0:
		_damage(wrong_say_damage, events, "ประตูผนึกสะท้อนพลังกลับมาใส่นาย!")
	return events


## จดจำเนื้อหาของเศษคัมภีร์ เพื่อให้เศษที่สลายก่อตัวใหม่ได้ (เรียกเมื่ออ่านไฟล์ได้ หรือหลัง spawn)
func remember_content(path: String, content: String) -> void:
	if content != CORRUPTED_TEXT:
		_contents[path] = content


## ของชิ้นนี้ถูกผนึกหรือไม่ (คีย์ "sealed") — ห้องและทางอ่านทุกทางต้องไม่เปิดเนื้อหา
func is_sealed(path: String) -> bool:
	return sealed.has(path)


## สถานะของของแต่ละชิ้นสำหรับวาดห้อง: [{path, kind, name, state, sealed}]
## workspace_paths = ไฟล์ทั้งหมดในพื้นที่ทำงาน (ไฟล์ที่ไม่อยู่ใน status = จารึกแล้วและสะอาด)
func describe(snapshot: GitRepositorySnapshot, workspace_paths: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var statuses := {}
	_observe(snapshot)
	if snapshot != null:
		for file in snapshot.files:
			statuses[file.path] = file
	for path in workspace_paths:
		var item: Dictionary = items.get(path, {})
		var kind := str(item.get("kind", "note"))
		var state := STATE_DESK
		if blind and not revealed:
			result.append({"path": path, "kind": "note", "name": path, "state": STATE_DESK, "hidden": true, "sealed": is_sealed(path)})
			continue
		var git := "untracked"
		if statuses.has(path):
			state = classify(statuses[path])
			git = git_state(statuses[path])
			if _corrupted.has(path) and state == STATE_DESK:
				state = STATE_CURSED
				git = "cursed"
		elif snapshot != null and snapshot.is_initialized and not snapshot.commits.is_empty():
			state = STATE_TOME
			git = "committed"
		result.append({"path": path, "kind": kind, "name": _name(path), "state": state,
				"git": git, "label": GIT_LABELS[git], "hidden": blind and not revealed, "sealed": is_sealed(path)})
	return result


func _observe(snapshot: GitRepositorySnapshot) -> void:
	active_phantoms.clear()
	has_tome = snapshot != null and snapshot.is_initialized
	tome_ready = tome_satisfied(snapshot)
	sync_text = sync_drift(snapshot) if sync_required and has_tome else ""
	page_count = 0
	branch_names.clear()
	current_branch = ""
	if snapshot == null:
		return
	page_count = local_page_count(snapshot)
	current_branch = str(snapshot.current_branch) if snapshot.current_branch != null else ""
	for branch in snapshot.branches:
		if not SpellEffectDetector._is_remote_branch(snapshot, branch.name):
			branch_names.append(branch.name)
	for phantom in phantoms:
		if snapshot.branches.any(func(branch: GitBranchInfo) -> bool: return branch.name == phantom):
			active_phantoms.append(phantom)


## คัมภีร์ผ่านเงื่อนไข needs_tome หรือยัง: true = มี repo แล้ว (init / clone) · "pages" = มี commit ในเครื่องแล้ว
## (repo ว่างจาก git init = ยังไม่มีหน้า) — ใช้ทั้งกฎคลื่นและภาพลานโกลาหล
func tome_satisfied(snapshot: GitRepositorySnapshot) -> bool:
	if snapshot == null or not snapshot.is_initialized:
		return false
	return local_page_count(snapshot) > 0 if tome_needs_pages else true


## จำนวนหน้าในคัมภีร์ของผู้เล่น = commit ที่ไปถึงได้จาก branch ในเครื่อง (และ HEAD)
## หน้าที่เพิ่งส่องเห็นในคลังด้วย fetch (มีแค่ใน origin/*) ยังไม่นับ เพราะยังไม่ลงคัมภีร์
static func local_page_count(snapshot: GitRepositorySnapshot) -> int:
	if snapshot == null or snapshot.commits.is_empty():
		return 0
	var parents := {}
	for commit in snapshot.commits:
		parents[commit.id] = commit.parent_ids
	var stack: Array[String] = []
	for branch in snapshot.branches:
		if branch.commit_id != null and not SpellEffectDetector._is_remote_branch(snapshot, branch.name):
			stack.append(str(branch.commit_id))
	var head := SpellEffectDetector.head_id(snapshot)
	if not head.is_empty():
		stack.append(head)
	var seen := {}
	while not stack.is_empty():
		var id: String = stack.pop_back()
		if seen.has(id) or not parents.has(id):
			continue
		seen[id] = true
		for parent in parents[id]:
			stack.append(str(parent))
	return seen.size()


## คำสั่งนี้สำรวจมิติทั้งหมดหรือไม่ (git branch, git branch -a/--all, git log ... --all)
static func reveals_dimensions(command: String) -> bool:
	for pattern in REVEAL_DIMENSIONS:
		var regex := RegEx.create_from_string(pattern)
		if regex != null and regex.is_valid() and regex.search(command.strip_edges()) != null:
			return true
	return false


## คำบรรยายมิติผีในลาน: ระหว่างซ่อนบอกแค่จำนวน ("" = ไม่มีมิติผีเหลือ)
func phantom_caption() -> String:
	if active_phantoms.is_empty():
		return ""
	if not dimensions_revealed:
		return "มิติผี %d ตนดูดพลัง…" % active_phantoms.size()
	return "มิติผี %s ดูดพลังทุกคลื่น" % ", ".join(active_phantoms)


## จำนวนของที่คลื่นลูกหน้าจะทำร้าย (สำหรับบอกผู้เล่นว่าภูตกำลังเล็งอะไร) — items มาจาก describe()
func threat_count(described: Array[Dictionary]) -> int:
	var count := 0
	for item in described:
		var kind := str(item.get("kind", ""))
		var state := str(item.get("state", ""))
		if kind == "curse":
			count += 1 if state == STATE_ALTAR or state == STATE_TOME else 0
		elif kind in ["fragment", "key"]:
			if state == STATE_DESK or state == STATE_CURSED:
				count += 1
			elif state == STATE_ALTAR and safe_mode != "staged":
				count += 1
	if needs_tome and not tome_ready:
		count += 1
	if not sync_text.is_empty():
		count += 1
	return count + active_phantoms.size()


## สถานะ Git ของไฟล์แบบที่ git status ใช้ (untracked / modified / staged / staged_modified / conflict)
static func git_state(status: GitFileStatus) -> String:
	if status.index_state == GitFileState.UNMERGED or status.working_tree_state == GitFileState.UNMERGED:
		return "conflict"
	if status.index_state == GitFileState.UNTRACKED:
		return "untracked"
	var staged := status.index_state != GitFileState.UNCHANGED
	var changed := status.working_tree_state == GitFileState.MODIFIED or status.working_tree_state == GitFileState.DELETED
	if staged and changed:
		return "staged_modified"
	return "staged" if staged else "modified"


static func classify(status: GitFileStatus) -> String:
	if status.index_state == GitFileState.UNMERGED or status.working_tree_state == GitFileState.UNMERGED:
		return STATE_CONFLICT
	if status.index_state == GitFileState.UNTRACKED:
		return STATE_DESK
	if status.working_tree_state == GitFileState.MODIFIED or status.working_tree_state == GitFileState.DELETED:
		return STATE_DESK # จารึกแล้วแต่มีการแก้ค้างบนผ้าปู
	return STATE_ALTAR


func _resolve_wave(snapshot: GitRepositorySnapshot, actions: Array[Dictionary], events: Array[Dictionary]) -> void:
	events.append({"type": "wave", "text": "คลื่นโกลาหลซัดเข้ามา!"})
	if needs_tome and not tome_satisfied(snapshot):
		if snapshot != null and snapshot.is_initialized:
			_damage(1, events, "คัมภีร์ว่างเปล่ายังไม่มีหน้ารองรับพลัง คลื่นซัดเข้าใส่นายเต็ม ๆ!")
		else:
			_damage(1, events, "ไม่มีคัมภีร์รองรับพลัง คลื่นซัดเข้าใส่นายเต็ม ๆ!")
	if sync_required and snapshot != null and snapshot.is_initialized:
		var drift := sync_drift(snapshot)
		if not drift.is_empty():
			_damage(1, events, drift)
	var statuses := {}
	if snapshot != null:
		for file in snapshot.files:
			statuses[file.path] = file
	for path in _corrupted.keys():
		if not statuses.has(path):
			_corrupted.erase(path) # ถูกฟื้นคืนแล้ว

	for path in items.keys():
		var item: Dictionary = items[path]
		var kind := str(item.get("kind", ""))
		if kind == "curse":
			if statuses.has(path) and classify(statuses[path]) == STATE_ALTAR:
				_damage(1, events, "%s บนแท่นเตรียมระเบิด! โล่แท่นแตก" % _name(path), path)
			continue
		if kind not in ["fragment", "key"]:
			continue # กระดาษบันทึก/เบาะแส (note) ไม่ใช่เป้าของคลื่น — ปริศนาต้องอ่านได้เสมอ
		if not statuses.has(path):
			continue # จารึกแล้วและสะอาด หรือยังไม่ปรากฏ → ปลอดภัย
		var status: GitFileStatus = statuses[path]
		var state := classify(status)
		if state == STATE_ALTAR and safe_mode == "staged":
			events.append({"type": "shielded", "path": path, "text": "โล่แท่นเตรียมปกป้อง %s ไว้" % _name(path)})
			continue
		if state == STATE_CONFLICT:
			continue # การปะทะถูกจัดการด้วยกฎของด่าน ไม่ซ้ำเติม
		if status.index_state == GitFileState.UNTRACKED or status.index_state == GitFileState.ADDED:
			# ยังไม่เคยถูกจารึก → สลายไปจริง ๆ
			actions.append({"delete": path})
			_damage(1, events, "%s สลายเป็นผุยผง!" % _name(path), path)
			if respawn and _contents.has(path):
				_pending_respawn.append({"path": path, "content": _contents[path]})
		else:
			# เคยจารึกแล้ว → ถูกสาป แต่คัมภีร์ยังจำฉบับเดิมไว้ (git restore)
			actions.append({"write": path, "content": CORRUPTED_TEXT})
			_corrupted[path] = true
			_damage(1, events, "%s ถูกคำสาปกัดกิน! (คัมภีร์ยังจำฉบับเดิมไว้)" % _name(path), path)
			if respawn and _contents.has(path):
				_pending_respawn.append({"path": path, "content": _contents[path]})

	# คำสาปที่ถูกจารึกลงคัมภีร์แล้ว: ไม่อยู่ใน status แต่อยู่ในพื้นที่ทำงาน = tracked
	for path in items.keys():
		if str(items[path].get("kind", "")) != "curse":
			continue
		if _is_tracked_clean(snapshot, statuses, path):
			_damage(1, events, "คำสาปใน %s ที่ถูกจารึกลงคัมภีร์กัดกินพลังของนาย!" % _name(path), path)

	if max_commits > 0 and snapshot != null and snapshot.commits.size() > max_commits:
		_damage(1, events, "คัมภีร์รับการจารึกเกินกำลัง — หน้าที่เกินมาดูดพลังของนาย!")
	if snapshot != null:
		for phantom in phantoms:
			if snapshot.branches.any(func(branch: GitBranchInfo) -> bool: return branch.name == phantom):
				# ห้อง hidden_dimensions: ไม่เผยชื่อมิติผีจนกว่าผู้เล่นจะสำรวจมิติเอง
				_damage(1, events, "มิติผี '%s' ดูดพลังของนาย!" % phantom if dimensions_revealed else "มิติผีตนหนึ่งดูดพลังของนาย!")


## คำอธิบายว่าคัมภีร์ไม่ตรงกับคลังเวทอย่างไร ("" = ตรงกันแล้ว)
static func sync_drift(snapshot: GitRepositorySnapshot) -> String:
	for branch in snapshot.branches:
		if not branch.is_current:
			continue
		if branch.upstream == null:
			return "คัมภีร์ยังไม่ได้ผูกกับคลังเวทกลาง — พลังของมันรั่วไหล!"
		for other in snapshot.branches:
			if other.name != str(branch.upstream):
				continue
			if other.commit_id == branch.commit_id:
				return ""
			var local := str(branch.commit_id)
			var remote := str(other.commit_id)
			if SpellEffectDetector.is_ancestor([snapshot], local, remote):
				return "คัมภีร์ของนายล้าหลังคลังเวท — ความรู้เก่ากัดกินพลังนาย!"
			return "คลังเวทยังไม่ได้รับการจารึกใหม่ของนาย — ประตูคลังดูดพลังกลับ!"
		return "สายเชื่อมชี้ไปยังเส้นทางที่ไม่มีอยู่ในคลัง!"
	return ""


func _is_tracked_clean(snapshot: GitRepositorySnapshot, statuses: Dictionary, path: String) -> bool:
	if snapshot == null or not snapshot.is_initialized or snapshot.commits.is_empty():
		return false
	if statuses.has(path):
		return false
	return _present.has(path)


func set_present(workspace_paths: Array[String]) -> void:
	_present.clear()
	for path in workspace_paths:
		_present[path] = true
		if essential.has(path):
			_seen_essential[path] = true


func _spawn_actions(at_turn: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for spawn in spawns:
		if int(spawn.get("turn", 0)) == at_turn:
			actions.append({"write": str(spawn["path"]), "content": str(spawn.get("content", ""))})
			remember_content(str(spawn["path"]), str(spawn.get("content", "")))
	return actions


func _damage(amount: int, events: Array[Dictionary], text: String, path: String = "") -> void:
	hearts = maxi(0, hearts - amount)
	events.append({"type": "damage", "path": path, "text": text})
	if hearts == 0:
		events.append({"type": "defeat", "text": "พลังของนายหมดลง… หอคอยส่งนายกลับไปเริ่มชั้นนี้ใหม่"})


func _name(path: String) -> String:
	return str((items.get(path, {}) as Dictionary).get("name", path))
