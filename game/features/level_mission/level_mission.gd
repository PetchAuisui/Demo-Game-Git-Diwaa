class_name LevelMission
extends RefCounted

## สถานะภารกิจของ "ขั้นเล่นจริง" ในด่าน (ไม่ผูกกับ UI)
## อ่านนิยามภารกิจจาก LevelDataLoader (คีย์ "gameplay" -> ขั้น -> objectives) แล้วตรวจคำสั่งที่ผู้เล่นพิมพ์
##
## ชนิด objective:
##   command     commands: [..]        พิมพ์คำสั่งตรงตัว (เว้นวรรคซ้ำถูกยุบ) และคำสั่งสำเร็จ
##   config_set  key, validator        git config --global <key> "<ค่า>" (validator: non_empty | email)
##   config_get  key                   git config --global <key> แล้วมีค่าตอบกลับ
##   say         words: [..]           เอ่ยคำ (say <คำ>) ที่ต้องหาจากโลกเอง เช่น รหัสผนึกในประวัติ (ไม่สนตัวพิมพ์เล็ก/ใหญ่)
##               answer_from: {"commands": [..], "pattern": regex}  หรือคำตอบมาจากผลจริงของคำสั่ง (group 1 ของ pattern)
##                            เช่น เลขเวอร์ชันจาก git --version — เครื่องแต่ละเครื่องได้คำตอบต่างกัน ต้องอ่านผลเอง
##   read        path                  อ่านเศษคัมภีร์ด้วย cat <path> หรือเปิดไฟล์ในแผง Files (ตรวจตามลำดับเรื่องเหมือน state)
##   state       check, ...            ตรวจจาก "สถานะ Repository" หลังคำสั่ง ไม่ใช่ข้อความคำสั่ง (Game Design v2 §4.3)
##                                     ผู้เล่นใช้คาถารูปแบบไหนก็ได้ ขอแค่โลก (repo) เป็นไปตามเป้าหมาย
##       check = repo_initialized                     มีคัมภีร์ (git init แล้ว)
##             | staged          paths: [..]          ทุกไฟล์ใน paths อยู่บนแท่นเตรียม (staged)
##             | committed       paths: [..], count   ทุกไฟล์ใน paths ถูกจารึกแล้ว (ไม่เหลือสถานะค้าง) และมี commit ≥ count
##             | not_staged      paths: [..]          ไม่มีไฟล์ใดใน paths อยู่บนแท่นเตรียม
##             | not_committed   paths: [..]          ไฟล์ใน paths ไม่ได้อยู่ในคัมภีร์ (ยังไร้ตรา / แค่อยู่บนแท่น / ไม่มีอยู่)
##             | branch_absent   branch | branches: [..]  ไม่มี branch ชื่อนี้แล้ว (branches = ทุกชื่อในรายการต้องหาย ใช้ร่วมกับ branch ได้)
##             | has_conflict                         มีไฟล์ที่มิติปะทะ (merge conflict) อยู่
##             | resolved                             มีคัมภีร์และไม่มีไฟล์ใดค้างการปะทะแล้ว (นิเสธของ has_conflict)
##                                                    ปิดการปะทะด้วยการวางขึ้นแท่น หรือจารึกทุกสิ่งที่คัมภีร์รู้จักทีเดียว (-am) ก็ผ่าน
##                                                    ใช้คู่กับ content เพื่อตัดสินว่าเนื้อหาที่ปิดการปะทะตรงกฎ
##             | in_sync         upstream (ไม่บังคับ)   branch ปัจจุบันผูกกับคลังเวทและตรงกับฝั่งคลังพอดี
##             | fetched         count                กิ่งปัจจุบันผูกคลังเวทแล้ว และกิ่งฝั่งคลังในเครื่อง (เช่น origin/main)
##                                                    มีหน้าประวัติ (ตัวเอง + บรรพบุรุษ) ≥ count — ผ่านทั้งหลัง fetch และหลัง pull
##       max_count (ใช้ได้ทุก check) = มี commit ได้ไม่เกินจำนวนนี้ (กันการ "แก้" ด้วยการจารึกของที่ถูกสาปทับ)
##       exclude (ใช้ได้ทุก check) = ไฟล์เหล่านี้ต้องไม่อยู่บนแท่นและไม่อยู่ในคัมภีร์ (เช่น ม้วนคำสาป)
##               ไฟล์ไร้ตรา ไฟล์ที่ถูกลบ หรือไม่มีอยู่เลย = ผ่าน (ต้องมี file_reader จึงแยก "จารึกแล้วและสะอาด" กับ "ไม่มีอยู่" ได้)
##             | commits_at_least count               มี commit อย่างน้อย count ครั้ง
##             | clean                                working tree และ stage ว่าง
##             | branch_exists   branch               มี branch ชื่อนี้
##             | current_branch  branch               ยืนอยู่บน branch นี้
##             | merge_commit                         HEAD เป็น merge commit (มีสอง parent)
##             | cast                                 แค่ร่ายคาถาสำเร็จ (ใช้คู่กับ spell/flags เมื่อคาถาคือการ "ดู" ไม่ได้เปลี่ยนโลก เช่น log -n)
##       spell (ไม่บังคับ) = ต้องสำเร็จด้วยคาถานี้ เช่น "add" / "commit" (ใช้เมื่ออยากให้ฝึกคาถาเฉพาะ)
##       flags (ไม่บังคับ) = คาถาต้องมีตัวเลือกอย่างน้อยหนึ่งตัวในรายการ เช่น ["-a", "-am"]
##                           ลงท้ายด้วย * = ขึ้นต้นด้วย เช่น "-n*" รับทั้ง -n 3 และ -n3
##       all_flags (ไม่บังคับ) = ต้องมีครบทุกตัว เช่น ["--graph", "--all"]
##       without_flags (ไม่บังคับ) = ห้ามมีตัวใดเลย เช่น ["-m", "-am"] (จารึกผ่านหน้าคัมภีร์/editor)
##       on_branch (ใช้ได้ทุก check) = ผ่านได้เฉพาะเมื่อยืนอยู่บน branch ชื่อนี้ (เช่น จารึกกุญแจในมิติ experiment)
##       content (ใช้ได้ทุก check) = {path: {"has": [..], "lacks": [..]}} เนื้อหาไฟล์ในพื้นที่ทำงานต้องมีทุกคำใน has
##               และไม่มีคำใดใน lacks (เช่น ห้ามเหลือเส้นปะทะ <<<<<<<) อ่านผ่าน file_reader — ไม่มี reader / อ่านไม่ได้ = ไม่ผ่าน
##       objective แบบ state จะถูกตรวจเมื่อ objective ก่อนหน้าทั้งหมดสำเร็จแล้วเท่านั้น (เป็นลำดับเหตุการณ์ในเรื่อง)
##
## คีย์เสริมทุกชนิด:
##   world       ข้อความ "โลกตอบสนอง" สั้น ๆ ที่แสดงเมื่อสำเร็จ (แทนบทสนทนายาว)
##   unordered   true = ทำสลับลำดับกับเป้าหมาย unordered ข้างเคียงได้ (แต่ยังต้องรอเป้าหมายก่อนหน้าที่ไม่ใช่ unordered)
##   spawn       [{"write": path, "content": ...} | {"run": "git ..."}] ของที่ปรากฏในโลกเมื่อเป้าหมายนี้สำเร็จ (เช่น ประตูเปิดแล้วเศษคัมภีร์ร่วงออกมา)
##   hints       [ระดับ1, ระดับ2, ระดับ3] คำใบ้หลายระดับ (Scaffolding Fading, แผน §4.7) เปิดทีละระดับด้วยปุ่มคำใบ้
##               ระดับ 1 = ผลในโลกที่ต้องการ · 2 = คาถาที่เกี่ยว (ชื่อในโลก) · 3 = คำสั่งจริง (Act 1 เท่านั้น)
##               จำนวนระดับถูกตัดตาม Act (HINT_LEVELS_BY_ACT) · ของเดิม "hint": "<ข้อความเดียว>" ยังใช้ได้ (= ระดับเดียว)
##               หลัง create(): "hints" = รายการที่ตัดตาม Act แล้ว และ "hint" = คำใบ้ที่มิวราช่วยเอง (ระดับ 1)
##               ซึ่งถูกลบออกใน Act ที่มิวราไม่ช่วยเอง (Act 3)
##
## คีย์ของขั้น:
##   files_mode  "full" (ค่าเริ่ม) = แผงผ้าปูเวทสร้าง/เปลี่ยนชื่อ/ลบไฟล์ได้ · "edit_only" = เปิด แก้ และบันทึกได้อย่างเดียว

signal objective_completed(objective_id: String)
signal mission_completed

const EMAIL_PATTERN := "^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$"
## จำนวนระดับคำใบ้สูงสุดต่อ Act (แผน §4.4 "ปุ่มคำใบ้", §4.7)
const HINT_LEVELS_BY_ACT := {1: 3, 2: 2, 3: 2}
## ชั้นสุดท้ายของแต่ละ Act: Act 1 = 1–15 · Act 2 = 16–20 · Act 3 = 21–24
const ACT_1_LAST_LEVEL := 15
const ACT_2_LAST_LEVEL := 20

## ค่าของคีย์ "files_mode" ของขั้น
const FILES_MODE_FULL := "full"
const FILES_MODE_EDIT_ONLY := "edit_only"

## RegEx ที่คอมไพล์แล้ว (pattern -> RegEx หรือ null ถ้า pattern ผิด) ไม่ต้องคอมไพล์ใหม่ทุกคำสั่ง
static var _regex_cache: Dictionary = {}

var level_number: int
var step: int
var title: String
var story: String
var success_text: String
var objectives: Array[Dictionary] = []
var total_steps: int
var time_limit: float = 0.0
## แผงที่แสดงในขั้นนี้ (Contextual UI, Game Design v2 §4.2): "files", "graph" — Terminal แสดงเสมอ
## ว่าง = แสดงทุกแผง (พฤติกรรมเดิม)
var panels: Array[String] = []
## โลกตั้งต้นก่อนผู้เล่นเริ่ม (Game Design v2 §5: เริ่มจาก "ปัญหาในโลก")
## รายการเรียงลำดับ: {"run": "git ..."} หรือ {"write": "<path>", "content": "..."} — ทำแบบเงียบ ไม่นับเป็นคำสั่งของผู้เล่น
var setup: Array[Dictionary] = []
## กฎมินิเกมห้อง (ดู RoomGame) — ว่าง = ไม่มีมินิเกม
var room: Dictionary = {}
## คลังเวทกลาง (GitHub จำลอง) ของด่าน: {"name", "description", "commits": [{"author", "message", "files"}], "empty": bool}
## ว่าง = บัญชีที่ยังไม่มี repo (ค่าเริ่มต้นของ sandbox)
var remote: Dictionary = {}
## โหมดแผงผ้าปูเวทของขั้นนี้: FILES_MODE_FULL หรือ FILES_MODE_EDIT_ONLY
var files_mode: String = FILES_MODE_FULL
## ตัวอ่านไฟล์ในพื้นที่ทำงานสำหรับ objective แบบ state (modifier content และ exclude)
## Callable(path: String) -> Variant คืนเนื้อหา (String) หรือ null เมื่อไม่มีไฟล์/อ่านไม่ได้ — ผู้สร้าง mission เป็นคนตั้ง
var file_reader: Callable

var _done: Dictionary = {}
## ผลลัพธ์ล่าสุดของคำสั่งที่สำเร็จ (คำสั่งที่ยุบช่องว่างแล้ว -> stdout) ใช้กับ say แบบ answer_from
var _outputs: Dictionary = {}
var _done_before: Dictionary = {}


## คืน null ถ้าด่านนี้ไม่มีขั้นเล่นจริงตามหมายเลขขั้นที่ระบุ
static func create(level_num: int, step_num: int) -> LevelMission:
	var level_data := LevelDataLoader.load_data(level_num)
	var gameplay: Dictionary = level_data.get("gameplay", {})
	var definition: Dictionary = gameplay.get(step_num, {})
	if definition.is_empty():
		return null
	var mission := LevelMission.new()
	mission.level_number = level_num
	mission.step = step_num
	mission.total_steps = gameplay.size()
	mission.title = str(definition.get("title", ""))
	mission.story = str(definition.get("story", ""))
	mission.success_text = str(definition.get("success_text", "ภารกิจสำเร็จ!"))
	mission.time_limit = float(definition.get("time_limit", level_data.get("time_limit", 0.0)))
	for objective in definition.get("objectives", []):
		mission.objectives.append(prepare_hints(objective, level_num))
	for panel in definition.get("panels", []):
		mission.panels.append(str(panel))
	for action in definition.get("setup", []):
		mission.setup.append(action)
	mission.room = definition.get("room", {})
	mission.remote = definition.get("remote", {})
	# files_mode: "full" (ค่าเริ่ม) | "edit_only" = แผงผ้าปูเวทเปิด/แก้/บันทึกได้อย่างเดียว ค่าอื่นถือเป็น full
	var mode := str(definition.get("files_mode", FILES_MODE_FULL))
	mission.files_mode = FILES_MODE_EDIT_ONLY if mode == FILES_MODE_EDIT_ONLY else FILES_MODE_FULL
	return mission


## Act ของชั้นนี้: 1 (ชั้น 1–15) · 2 (16–20) · 3 (21 ขึ้นไป)
static func act_for_level(level_num: int) -> int:
	if level_num <= ACT_1_LAST_LEVEL:
		return 1
	if level_num <= ACT_2_LAST_LEVEL:
		return 2
	return 3


## จำนวนระดับคำใบ้สูงสุดของชั้นนี้
static func max_hint_levels(level_num: int) -> int:
	return int(HINT_LEVELS_BY_ACT.get(act_for_level(level_num), 1))


## มิวราช่วยเอง (ร่ายพลาดซ้ำ / เสียหัวใจ → บอกคำใบ้ระดับ 1) เปิดใน Act 1–2 ปิดใน Act 3 (มิวรา "พูดน้อยลง")
static func auto_help_enabled(level_num: int) -> bool:
	return act_for_level(level_num) < 3


## คำใบ้ของเป้าหมายเรียงตามระดับ ตัดตาม Act ของชั้น: อ่าน "hints" (รายการ) หรือ "hint" (ข้อความเดียวแบบเดิม)
## ข้อความว่างถูกข้าม · ไม่มีคำใบ้ = รายการว่าง
static func hint_levels(objective: Dictionary, level_num: int) -> Array[String]:
	var levels: Array[String] = []
	var raw: Variant = objective.get("hints", null)
	if raw is Array:
		for item in raw:
			var text := str(item).strip_edges()
			if not text.is_empty():
				levels.append(text)
	elif raw is String and not (raw as String).strip_edges().is_empty():
		levels.append((raw as String).strip_edges())
	if levels.is_empty():
		var single := str(objective.get("hint", "")).strip_edges()
		if not single.is_empty():
			levels.append(single)
	return levels.slice(0, max_hint_levels(level_num))


## สำเนาของเป้าหมายที่คำใบ้ถูกจัดตาม Act แล้ว (ไม่แก้ dictionary ต้นฉบับของไฟล์ด่าน)
## "hints" = ระดับที่เปิดได้ · "hint" = คำใบ้ที่มิวราช่วยเอง (ระดับ 1) หรือไม่มีคีย์นี้เลยเมื่อมิวราไม่ช่วยเอง
static func prepare_hints(objective: Dictionary, level_num: int) -> Dictionary:
	var prepared := objective.duplicate()
	var levels := hint_levels(objective, level_num)
	prepared["hints"] = levels
	prepared.erase("hint")
	if auto_help_enabled(level_num) and not levels.is_empty():
		prepared["hint"] = levels[0]
	return prepared


func act() -> int:
	return act_for_level(level_number)


## คำใบ้ทุกระดับของเป้าหมายในขั้นนี้ (ตัดตาม Act แล้ว)
func hints_for(objective_data: Dictionary) -> Array[String]:
	return hint_levels(objective_data, level_number)


## คำใบ้ที่มิวราช่วยเองของเป้าหมายปัจจุบัน ("" = ไม่มี หรือ Act นี้มิวราไม่ช่วยเอง)
func auto_hint() -> String:
	if not auto_help_enabled(level_number):
		return ""
	var levels := hints_for(current_objective())
	return levels[0] if not levels.is_empty() else ""


## true เมื่อขั้นนี้ควรแสดงแผงนี้
func shows_panel(panel: String) -> bool:
	return panels.is_empty() or panels.has(panel)


func is_done(objective_id: String) -> bool:
	return _done.has(objective_id)


func done_count() -> int:
	return _done.size()


func is_complete() -> bool:
	return not objectives.is_empty() and _done.size() >= objectives.size()


## ภารกิจแรกที่ยังไม่สำเร็จ (ใช้แสดงคำใบ้) หรือ {} เมื่อครบแล้ว
func objective(objective_id: String) -> Dictionary:
	for item in objectives:
		if str(item["id"]) == objective_id:
			return item
	return {}


func current_objective() -> Dictionary:
	for objective in objectives:
		if not is_done(str(objective["id"])):
			return objective
	return {}


## ข้อความ "โลกตอบสนอง" ของภารกิจ ("" = ไม่มี)
## ช่วงบทสนทนาที่ต้องเล่นต่อหลังจบขั้นเล่นจริง: 1 = part2_intro_sequence, 2 = outro_sequence,
## n ≥ 3 = part<n>_intro_sequence (ด่านที่มีสามขั้นขึ้นไป — เลข 2 ถูกจองให้ outro ไว้แต่แรก)
## ขั้นสุดท้ายของด่านต้องไป outro เสมอ (ด่านที่มีขั้นเดียวไม่มี part 2 ถ้าไป phase 1 ด่านจะไม่ถูกบันทึกว่าผ่าน)
static func resume_phase_after(step: int, total_steps: int) -> int:
	if step >= total_steps:
		return 2
	return 1 if step == 1 else step + 1


## สร้าง RemoteSeed ของคลังเวทตามนิยามด่าน (null = บัญชีว่าง) — owner คือเจ้าของบัญชีผู้เล่น
static func build_remote_seed(remote_config: Dictionary, owner: String = RemoteSeed.DEFAULT_OWNER) -> RemoteSeed:
	if remote_config.is_empty():
		return null
	var commits: Array[SeedCommit] = []
	var date := 1735693200.0 # 2025-01-01
	for commit in remote_config.get("commits", []):
		date += 86400.0
		commits.append(SeedCommit.new(str(commit.get("branch", "main")), str(commit.get("author", "Guardian")),
				str(commit["message"]), date, commit.get("files", {})))
	var remote_seed := RemoteSeed.new(owner, str(remote_config.get("name", RemoteSeed.DEFAULT_NAME)),
			str(remote_config.get("description", "")), commits)
	remote_seed.retired_url = str(remote_config.get("retired_url", ""))
	return remote_seed


## ของที่ต้องปรากฏเมื่อเป้าหมายนี้สำเร็จ
func spawn_actions(objective_id: String) -> Array:
	for objective in objectives:
		if str(objective["id"]) == objective_id:
			return objective.get("spawn", [])
	return []


## true เมื่อภารกิจปัจจุบัน (ที่ยังไม่สำเร็จ) รอให้เอ่ยคำ — ใช้ตัดสินว่าเอ่ยผิดหรือไม่
func expects_say() -> bool:
	return str(current_objective().get("type", "")) == "say"


## ผู้ถามของเป้าหมายเอ่ยคำปัจจุบัน (เช่น มิวรามาถามระดับพลัง) — {} = ไม่มี
func current_asker() -> Dictionary:
	if not expects_say():
		return {}
	return current_objective().get("asker", {})


func world_text(objective_id: String) -> String:
	for objective in objectives:
		if str(objective["id"]) == objective_id:
			return str(objective.get("world", ""))
	return ""


## ตรวจคำสั่งที่เพิ่งรันเสร็จ คืน id ของภารกิจที่เพิ่งสำเร็จ
## snapshot = สถานะ Repository หลังคำสั่ง (จำเป็นสำหรับ objective ชนิด state)
func on_command(command: String, success: bool, output: String, snapshot: GitRepositorySnapshot = null) -> Array[String]:
	var newly_done: Array[String] = []
	var tokens := tokenize(command)
	# เป้าหมายตามลำดับเรื่อง (state / read / say) ดูเฉพาะเป้าหมายที่สำเร็จ "ก่อน" การกระทำนี้
	# หนึ่งการกระทำจึงเดินเรื่องได้ทีละจังหวะ ไม่ไหลต่อไปยังเป้าหมายถัดไปที่โลกยังไม่พร้อม
	_done_before = _done.duplicate()
	if success and tokens.size() >= 2 and tokens[0] == "git":
		_outputs[" ".join(tokens)] = output
	for index in objectives.size():
		var objective := objectives[index]
		var objective_id := str(objective["id"])
		if is_done(objective_id):
			continue
		var matched := false
		var type := str(objective.get("type", ""))
		if type == "state":
			matched = _previous_done(index) and _matches_state(objective, tokens, success, snapshot)
		elif type == "say":
			var said := " ".join(tokens.slice(1)).to_lower()
			matched = _previous_done(index) and tokens.size() >= 2 and tokens[0] == "say" \
					and accepted_words(objective).any(func(word: Variant) -> bool: return said == str(word).to_lower())
		elif type == "read":
			# การอ่านเป็นการสังเกตตามลำดับเรื่อง: ต้องผ่านเป้าหมายก่อนหน้าก่อน (เช่น หยั่งสถานะก่อนรู้ว่าแผ่นไหนไร้ตรา)
			matched = _previous_done(index) and _matches(objective, tokens, success, output)
		else:
			matched = _matches(objective, tokens, success, output)
		if matched:
			_done[objective_id] = true
			newly_done.append(objective_id)
			objective_completed.emit(objective_id)
	if not newly_done.is_empty() and is_complete():
		mission_completed.emit()
	return newly_done


## คำที่ยอมรับของเป้าหมายแบบ say (words คงที่ + คำตอบที่อ่านได้จากผลจริงของคำสั่ง)
func accepted_words(objective: Dictionary) -> Array:
	var words: Array = objective.get("words", []).duplicate()
	var source: Dictionary = objective.get("answer_from", {})
	if not source.is_empty():
		var regex := _get_regex(str(source.get("pattern", "")))
		for command in source.get("commands", []):
			var output := str(_outputs.get(str(command), ""))
			var found := regex.search(output) if regex != null else null
			if found != null:
				words.append(found.get_string(1))
	return words


## ข้อความเตือนเมื่อพิมพ์ผิดแบบที่พบบ่อยของภารกิจปัจจุบัน ("" = ไม่เข้าเงื่อนไขใด)
func mistake_message(command: String) -> String:
	var objective := current_objective()
	for near_miss in objective.get("near_miss", []):
		var regex := _get_regex(str(near_miss["pattern"]))
		if regex != null and regex.search(command.strip_edges()) != null:
			return str(near_miss["message"])
	return ""


func _matches(objective: Dictionary, tokens: PackedStringArray, success: bool, output: String) -> bool:
	if str(objective.get("type", "")) == "read":
		return success and tokens.size() == 2 and tokens[0] == "cat" and tokens[1] == str(objective.get("path", ""))
	if not success or tokens.size() < 2 or tokens[0] != "git":
		return false
	match str(objective.get("type", "")):
		"command":
			var normalized := " ".join(tokens)
			for accepted in objective.get("commands", []):
				if normalized == str(accepted):
					return true
			return false
		"config_set":
			if tokens.size() != 5 or tokens[1] != "config" or tokens[2] != "--global":
				return false
			return tokens[3] == str(objective["key"]) and _valid_value(str(objective.get("validator", "non_empty")), tokens[4])
		"config_get":
			if tokens.size() != 4 or tokens[1] != "config" or tokens[2] != "--global":
				return false
			return tokens[3] == str(objective["key"]) and not output.strip_edges().is_empty()
	return false


func _previous_done(index: int) -> bool:
	var unordered: bool = objectives[index].get("unordered", false)
	for previous in index:
		if _done_before.has(str(objectives[previous]["id"])):
			continue
		# เป้าหมายที่ติด unordered ด้วยกันทำสลับลำดับกันได้ (เช่น อ่านกระดาษสองแผ่นแผ่นไหนก่อนก็ได้)
		if unordered and objectives[previous].get("unordered", false):
			continue
		return false
	return true


func _matches_state(objective: Dictionary, tokens: PackedStringArray, success: bool, snapshot: GitRepositorySnapshot) -> bool:
	if snapshot == null:
		return false
	var spell := str(objective.get("spell", ""))
	if not spell.is_empty() and (not success or tokens.size() < 2 or tokens[0] != "git" or tokens[1] != spell):
		return false
	var flags: Array = objective.get("flags", [])
	if not flags.is_empty() and not flags.any(func(flag: Variant) -> bool: return has_flag(tokens, str(flag))):
		return false
	var all_flags: Array = objective.get("all_flags", [])
	if not all_flags.all(func(flag: Variant) -> bool: return has_flag(tokens, str(flag))):
		return false
	var without: Array = objective.get("without_flags", [])
	if without.any(func(flag: Variant) -> bool: return has_flag(tokens, str(flag))):
		return false
	return evaluate_state(objective, snapshot, file_reader)


## คำสั่งมีตัวเลือกนี้ไหม ("-n*" = token ใดขึ้นต้นด้วย -n)
static func has_flag(tokens: PackedStringArray, flag: String) -> bool:
	if flag.ends_with("*"):
		var prefix := flag.trim_suffix("*")
		for token in tokens.slice(2):
			if token.begins_with(prefix):
				return true
		return false
	return tokens.slice(2).has(flag)


## ตรวจเงื่อนไขสถานะ (static เพื่อใช้ซ้ำและทดสอบได้โดยไม่ต้องมี mission)
## file_reader = ตัวอ่านไฟล์ในพื้นที่ทำงาน (ดู var file_reader) ใช้กับ modifier content และ exclude
static func evaluate_state(objective: Dictionary, snapshot: GitRepositorySnapshot, file_reader: Callable = Callable()) -> bool:
	if snapshot == null:
		return false
	var paths: Array = objective.get("paths", [])
	if objective.has("max_count") and snapshot.commits.size() > int(objective["max_count"]):
		return false
	# on_branch: "<ชื่อ>" — check ผ่านได้เฉพาะเมื่อกิ่งปัจจุบันคือชื่อนี้ (เช่น จารึกกุญแจในมิติที่ถูกต้อง)
	if objective.has("on_branch") and (snapshot.current_branch == null \
			or str(snapshot.current_branch) != str(objective["on_branch"])):
		return false
	# exclude: [..] — ไฟล์เหล่านี้ต้องไม่อยู่บนแท่นและไม่อยู่ในคัมภีร์ ไฟล์ที่ถูกลบหรือไม่มีอยู่ = ผ่าน
	var exclude: Array = objective.get("exclude", [])
	if not exclude.all(func(path: Variant) -> bool: return _outside_tome(snapshot, str(path), file_reader)):
		return false
	# content: {path: {"has": [..], "lacks": [..]}} — เนื้อหาไฟล์จริงต้องตรงกฎ (อ่านผ่าน file_reader)
	if objective.has("content") and not _content_matches(objective["content"], file_reader):
		return false
	match str(objective.get("check", "")):
		"cast":
			return true
		"repo_initialized":
			return snapshot.is_initialized
		"staged":
			return snapshot.is_initialized and not paths.is_empty() and paths.all(func(path: Variant) -> bool:
				var status := _status_of(snapshot, str(path))
				return status != null and _is_staged_state(status.index_state))
		"committed":
			if not snapshot.is_initialized or snapshot.commits.size() < int(objective.get("count", 1)):
				return false
			return paths.all(func(path: Variant) -> bool: return _status_of(snapshot, str(path)) == null)
		"commits_at_least":
			return snapshot.commits.size() >= int(objective.get("count", 1))
		"clean":
			return snapshot.is_initialized and snapshot.files.is_empty()
		"not_staged":
			return paths.all(func(path: Variant) -> bool:
				var status := _status_of(snapshot, str(path))
				return status == null or not _is_staged_state(status.index_state))
		"not_committed":
			return paths.all(func(path: Variant) -> bool:
				var status := _status_of(snapshot, str(path))
				return status != null and (status.index_state == GitFileState.UNTRACKED or status.index_state == GitFileState.ADDED))
		"branch_absent":
			# branch: "<ชื่อ>" (เดิม) และ/หรือ branches: [..] — ทุกชื่อต้องหายไปจากโลกแล้ว
			var gone: Array[String] = []
			if objective.has("branch"):
				gone.append(str(objective["branch"]))
			for branch_name in objective.get("branches", []):
				gone.append(str(branch_name))
			return snapshot.is_initialized and not snapshot.branches.any(func(branch: GitBranchInfo) -> bool: return gone.has(branch.name))
		"fetched":
			# fetched + count: กิ่งปัจจุบันผูกคลังเวทแล้ว และกิ่งฝั่งคลังที่เครื่องรู้จัก (upstream เช่น origin/main)
			# มีหน้าประวัติ (ตัวเอง + บรรพบุรุษตาม parent_ids) ≥ count — ทั้ง fetch และ pull ขยับ upstream จึงผ่านทั้งคู่
			for branch in snapshot.branches:
				if not branch.is_current or branch.upstream == null:
					continue
				for other in snapshot.branches:
					if other.name == str(branch.upstream) and other.commit_id != null:
						return _history_length(snapshot, str(other.commit_id)) >= int(objective.get("count", 1))
			return false
		"in_sync":
			# branch ปัจจุบันผูกกับคลังเวทแล้ว และชี้ commit เดียวกับฝั่งคลัง (ไม่นำหน้า ไม่ตามหลัง)
			for branch in snapshot.branches:
				if not branch.is_current or branch.upstream == null:
					continue
				var wanted := str(objective.get("upstream", ""))
				if not wanted.is_empty() and str(branch.upstream) != wanted:
					return false
				for other in snapshot.branches:
					if other.name == str(branch.upstream):
						return other.commit_id == branch.commit_id
			return false
		"has_conflict":
			return snapshot.files.any(func(file: GitFileStatus) -> bool:
				return file.index_state == GitFileState.UNMERGED or file.working_tree_state == GitFileState.UNMERGED)
		"resolved":
			# นิเสธของ has_conflict: ไม่มีไฟล์ใดค้างสถานะปะทะ (UNMERGED) ทั้งฝั่งแท่นและฝั่งผ้าปู
			return snapshot.is_initialized and not snapshot.files.any(func(file: GitFileStatus) -> bool:
				return file.index_state == GitFileState.UNMERGED or file.working_tree_state == GitFileState.UNMERGED)
		"branch_exists":
			var wanted := str(objective.get("branch", ""))
			return snapshot.branches.any(func(branch: GitBranchInfo) -> bool: return branch.name == wanted)
		"current_branch":
			return snapshot.current_branch != null and str(snapshot.current_branch) == str(objective.get("branch", ""))
		"merge_commit":
			return not snapshot.commits.is_empty() and head_commit(snapshot) != null and head_commit(snapshot).parent_ids.size() > 1
	return false


static func _status_of(snapshot: GitRepositorySnapshot, path: String) -> GitFileStatus:
	for file in snapshot.files:
		if file.path == path:
			return file
	return null


static func _is_staged_state(state: int) -> bool:
	return state in [GitFileState.ADDED, GitFileState.MODIFIED, GitFileState.DELETED, GitFileState.RENAMED, GitFileState.COPIED]


## ไฟล์อยู่นอกคัมภีร์ (ใช้กับ exclude) = ไม่อยู่บนแท่นเตรียม และไม่อยู่ในการจารึก (ตรรกะเดียวกับ not_staged + not_committed)
## และไฟล์ที่ถูกลบหรือไม่มีอยู่เลยก็ผ่าน (ลบม้วนคำสาปทิ้งต้องไม่ทำให้ติดถาวร)
## ไฟล์ที่ไม่อยู่ใน status เป็นได้ทั้ง "จารึกแล้วและสะอาด" และ "ไม่มีอยู่" — แยกด้วย file_reader (ยังอ่านได้ = อยู่ในคัมภีร์)
## ไม่มี reader: ถือว่าอยู่ในคัมภีร์เมื่อคัมภีร์มีหน้าแล้ว (ตัดสินแบบระวังไว้ก่อน)
static func _outside_tome(snapshot: GitRepositorySnapshot, path: String, file_reader: Callable) -> bool:
	var status := _status_of(snapshot, path)
	if status != null:
		# ไร้ตรา (??) เท่านั้นที่อยู่นอกคัมภีร์ — บนแท่น (A/M/D/R/C), ปะทะ หรือคัมภีร์รู้จักแล้ว (แก้/ลบบนผ้าปู) ไม่ผ่าน
		return status.index_state == GitFileState.UNTRACKED
	if not snapshot.is_initialized or snapshot.commits.is_empty():
		return true
	return file_reader.is_valid() and _read_text(file_reader, path) == null


## modifier content: ทุกไฟล์ต้องอ่านได้ มีทุกคำใน has และไม่มีคำใดใน lacks
static func _content_matches(content: Variant, file_reader: Callable) -> bool:
	if not (content is Dictionary):
		return false
	for path in (content as Dictionary).keys():
		var text: Variant = _read_text(file_reader, str(path))
		var rule: Variant = content[path]
		if text == null or not (rule is Dictionary):
			return false
		for word in (rule as Dictionary).get("has", []):
			if not (text as String).contains(str(word)):
				return false
		for word in (rule as Dictionary).get("lacks", []):
			if (text as String).contains(str(word)):
				return false
	return true


## อ่านไฟล์ผ่าน file_reader: คืน String หรือ null (ไม่มี reader / ไม่มีไฟล์ / อ่านไม่ได้)
static func _read_text(file_reader: Callable, path: String) -> Variant:
	if not file_reader.is_valid():
		return null
	var value: Variant = file_reader.call(path)
	return value if value is String else null


## จำนวนหน้าประวัติที่ไปถึงได้จาก commit นี้ (ตัวเอง + บรรพบุรุษทั้งหมดที่อยู่ใน snapshot)
static func _history_length(snapshot: GitRepositorySnapshot, commit_id: String) -> int:
	var by_id := {}
	for commit in snapshot.commits:
		by_id[commit.id] = commit
	var seen := {}
	var pending: Array[String] = [commit_id]
	while not pending.is_empty():
		var id: String = pending.pop_back()
		if seen.has(id) or not by_id.has(id):
			continue
		seen[id] = true
		pending.append_array((by_id[id] as GitCommitNode).parent_ids)
	return seen.size()


static func head_commit(snapshot: GitRepositorySnapshot) -> GitCommitNode:
	for branch in snapshot.branches:
		if branch.is_current and branch.commit_id != null:
			for commit in snapshot.commits:
				if commit.id == str(branch.commit_id):
					return commit
	for commit in snapshot.commits:
		if commit.references.any(func(ref: String) -> bool: return ref.begins_with("HEAD")):
			return commit
	return snapshot.commits[0] if not snapshot.commits.is_empty() else null


static func _get_regex(pattern: String) -> RegEx:
	if not _regex_cache.has(pattern):
		var regex := RegEx.new()
		_regex_cache[pattern] = regex if regex.compile(pattern) == OK else null
	return _regex_cache[pattern]


static func _valid_value(validator: String, value: String) -> bool:
	var trimmed := value.strip_edges()
	if trimmed.is_empty():
		return false
	if validator == "email":
		var regex := _get_regex(EMAIL_PATTERN)
		return regex != null and regex.search(trimmed) != null
	return true


## แยกคำสั่งเป็นคำ รองรับเครื่องหมายคำพูดคู่/เดี่ยว ("a b" เป็นคำเดียว) และ \" ในคำพูดคู่
static func tokenize(command: String) -> PackedStringArray:
	var tokens := PackedStringArray()
	var current := ""
	var has_token := false
	var quote := ""
	var index := 0
	while index < command.length():
		var ch := command[index]
		if quote.is_empty():
			if ch == "\"" or ch == "'":
				quote = ch
				has_token = true
			elif ch == " " or ch == "\t":
				if has_token:
					tokens.append(current)
					current = ""
					has_token = false
			else:
				current += ch
				has_token = true
		elif ch == quote:
			quote = ""
		elif ch == "\\" and quote == "\"" and index + 1 < command.length() and command[index + 1] in ["\"", "\\"]:
			index += 1
			current += command[index]
		else:
			current += ch
		index += 1
	if has_token:
		tokens.append(current)
	return tokens
