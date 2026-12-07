class_name GameProgressManager
extends RefCounted

## ระบบจัดการการบันทึกความคืบหน้าของผู้เล่น (Player Progress Manager)
## บันทึกแยกตามผู้เล่น: user://saves/<slot>/game_progress.cfg (PlayerSession เรียก set_player_slot ทุกครั้งที่ผู้เล่นเปลี่ยน)
## debug build (รันจาก editor) ใช้ user://saves-dev แทน ด่านที่ปลดล็อกไว้ทดสอบจึงไม่ไปโผล่ในเกมตัวจริงบนเครื่องเดียวกัน
## - ตรวจสอบว่าผู้เล่นเคยดูคัตซีนเปิดตัวแล้วหรือไม่ (has_seen_intro_cutscene)
##   ถ้ายังไม่เคยดู -> บังคับดูคัตซีนเปิดตัว (cut_scence_normal.tscn)
##   ถ้าเคยดูแล้ว -> กด START จะพาเข้าสู่หน้าเลือกรวมด่าน (level_select_view.tscn) ทันที

const SAVE_FILE := "game_progress.cfg"
const RELEASE_SAVE_ROOT := "user://saves"
const DEBUG_SAVE_ROOT := "user://saves-dev"
## ยังไม่มีผู้เล่น (เช่น เปิดฉากตรง ๆ จาก editor)
const NO_PLAYER_SLOT := "no_player"
## ไฟล์เซฟรวมของ v1.0.2 และก่อนหน้า ที่ทุกคนในเครื่องใช้ร่วมกัน (อ่านอย่างเดียว ดู import_legacy_save)
const LEGACY_SAVE_PATH := "user://game_progress.cfg"
const LEGACY_IMPORTED_MARK := "legacy_imported"
const SECTION_PROGRESS := "progress"
const KEY_INTRO_SEEN := "has_seen_intro_cutscene"
const SECTION_LEVELS := "levels_cleared"
const SECTION_STARS := "level_stars"
const SECTION_SCORES := "level_scores"
const TOTAL_LEVELS := 40

## ตัวแปรส่งผ่านสถานะระหว่าง Scene ชั่วคราว (Transient Session State)
## ใช้แทนการประกาศ static var ไว้บน UI View Script โดยตรง
## - ด่านที่ผู้เล่นเลือกจากหน้าเลือกด่าน
## - ฉากที่ปุ่มออกของ Sandbox จะพากลับไป ("" = ค่าเริ่มต้นของ Sandbox คือหน้าเลือกด่าน)
static var _selected_level_number: int = 1
static var _sandbox_return_scene: String = ""
## ขั้นเล่นจริงที่ Sandbox ต้องแสดงแผงภารกิจ (0 = เปิด Sandbox แบบอิสระ) ตั้งโดยหน้าบทสนทนาก่อนเปลี่ยนฉาก
static var _pending_mission_step: int = 0
## ช่วงบทสนทนาที่หน้าบทสนทนาต้องเริ่มต่อหลังจบขั้นเล่นจริง (-1 = เริ่มตามปกติ) อ่านแล้วล้างทันที
static var _resume_dialogue_phase: int = -1

## การสุ่มสีหมวกเวทมนตร์ 3 สี (ม่วง, ฟ้า, เขียว) เมื่อเริ่มเข้าเกมใหม่ อัตราดรอปเท่ากัน 1/3 (Equal Drop Rate)
enum HatColor {
	PURPLE = 0,
	BLUE = 1,
	GREEN = 2,
}

const HAT_TEXTURE_PATHS: Array[String] = [
	"res://assets/art/hats/hat_witch_purple.png",
	"res://assets/art/hats/hat_witch_blue.png",
	"res://assets/art/hats/hat_witch_green.png",
]

static var _current_hat_color: int = -1

static func randomize_hat_color() -> int:
	_current_hat_color = randi() % 3
	return _current_hat_color

static func get_current_hat_color() -> int:
	if _current_hat_color < 0:
		randomize_hat_color()
	return _current_hat_color

static func get_current_hat_texture() -> Texture2D:
	var idx := get_current_hat_color()
	var path := HAT_TEXTURE_PATHS[idx]
	if ResourceLoader.exists(path):
		return load(path)
	return null

static func get_current_hat_color_name() -> String:
	match get_current_hat_color():
		HatColor.PURPLE:
			return "Purple"
		HatColor.BLUE:
			return "Blue"
		HatColor.GREEN:
			return "Green"
		_:
			return "Unknown"

static func set_selected_level_number(level_num: int) -> void:
	_selected_level_number = level_num

static func get_selected_level_number() -> int:
	return _selected_level_number

static func set_sandbox_return_scene(scene_path: String) -> void:
	_sandbox_return_scene = scene_path

static func get_sandbox_return_scene() -> String:
	return _sandbox_return_scene

static func set_pending_mission_step(step: int) -> void:
	_pending_mission_step = step

static func get_pending_mission_step() -> int:
	return _pending_mission_step

static func set_resume_dialogue_phase(phase: int) -> void:
	_resume_dialogue_phase = phase

static func consume_resume_dialogue_phase() -> int:
	var phase := _resume_dialogue_phase
	_resume_dialogue_phase = -1
	return phase


static var _level_time_remaining: float = -1.0
static var _level_timer_active_level: int = -1

static func reset_level_timer(level_num: int, time_seconds: float) -> void:
	_level_timer_active_level = level_num
	_level_time_remaining = time_seconds

static func get_level_time_remaining(level_num: int) -> float:
	if _level_timer_active_level == level_num:
		return _level_time_remaining
	return -1.0

static func set_level_time_remaining(level_num: int, remaining: float) -> void:
	_level_timer_active_level = level_num
	_level_time_remaining = remaining

static func clear_level_timer(level_num: int = -1) -> void:
	if level_num == -1 or _level_timer_active_level == level_num:
		_level_time_remaining = -1.0
		_level_timer_active_level = -1


static var _cached_cfg: ConfigFile = null
static var _save_root: String = default_save_root(OS.is_debug_build())
static var _player_slot: String = NO_PLAYER_SLOT


static func default_save_root(is_debug: bool) -> String:
	return DEBUG_SAVE_ROOT if is_debug else RELEASE_SAVE_ROOT


static func save_path_for(slot: String) -> String:
	return _save_root.path_join(slot).path_join(SAVE_FILE)


## เปลี่ยนไปใช้เซฟของผู้เล่นคนนี้ ("" = ไม่มีผู้เล่น) คนเดิมเรียกซ้ำไม่มีผล สถานะระหว่างฉากจึงไม่หายตอนเน็ตหลุดกลางด่าน
static func set_player_slot(slot: String) -> void:
	var next := NO_PLAYER_SLOT if slot.is_empty() else slot
	if next == _player_slot:
		return
	_player_slot = next
	_cached_cfg = null
	_reset_transient_state()


## ย้ายเซฟรวมแบบเก่าให้เจ้าของ (ผู้เล่นคนล่าสุดของเวอร์ชันเก่า) ครั้งเดียวต่อเครื่อง ไฟล์เก่าไม่ถูกแก้หรือลบ
## earned_only = เอาเฉพาะด่านที่เล่นผ่านจริง (ดู earned_progress)
static func import_legacy_save(owner_slot: String, legacy_path: String = LEGACY_SAVE_PATH, earned_only: bool = not OS.is_debug_build()) -> void:
	var mark_path := _save_root.path_join(LEGACY_IMPORTED_MARK)
	if FileAccess.file_exists(mark_path) or not FileAccess.file_exists(legacy_path):
		return
	if not owner_slot.is_empty() and not FileAccess.file_exists(save_path_for(owner_slot)):
		var legacy := ConfigFile.new()
		if legacy.load(legacy_path) != OK:
			push_warning("[GameProgressManager] Could not read the old save %s." % legacy_path)
			return
		# บันทึกไม่สำเร็จ: ยังไม่ทำเครื่องหมาย เปิดเกมครั้งหน้าจะลองใหม่
		if not _write_config(earned_progress(legacy) if earned_only else legacy, save_path_for(owner_slot)):
			return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_save_root))
	var mark := FileAccess.open(mark_path, FileAccess.WRITE)
	if mark != null:
		mark.close()


## ความคืบหน้าที่เล่นผ่านจริงจากเซฟแบบเก่า: ไล่จากด่าน 1 จนเจอด่านที่ไม่ได้ผ่านหรือไม่มีคะแนน
## record_level_clear บันทึกคะแนนทุกครั้งตั้งแต่ก่อน v1.0.0 ด่านที่ "ผ่าน" แต่ไม่มีคะแนนจึงมาจากการปลดล็อกไว้ทดสอบ
static func earned_progress(legacy: ConfigFile) -> ConfigFile:
	var earned := ConfigFile.new()
	earned.set_value(SECTION_PROGRESS, KEY_INTRO_SEEN, legacy.get_value(SECTION_PROGRESS, KEY_INTRO_SEEN, false))
	for i in range(1, TOTAL_LEVELS + 1):
		var key := "level_%d" % i
		if not legacy.get_value(SECTION_LEVELS, key, false) or int(legacy.get_value(SECTION_SCORES, key, 0)) <= 0:
			break
		for section: String in [SECTION_LEVELS, SECTION_STARS, SECTION_SCORES]:
			if legacy.has_section_key(section, key):
				earned.set_value(section, key, legacy.get_value(section, key))
	return earned


static func _get_config() -> ConfigFile:
	if _cached_cfg == null:
		_cached_cfg = ConfigFile.new()
		var save_path := save_path_for(_player_slot)
		if FileAccess.file_exists(save_path):
			var err := _cached_cfg.load(save_path)
			if err != OK:
				# ไฟล์เซฟเสีย/อ่านไม่ได้: สำรองไฟล์เดิมไว้ก่อน เพื่อไม่ให้การบันทึกครั้งถัดไปเขียนทับความคืบหน้าจนหายหมด
				var abs_path := ProjectSettings.globalize_path(save_path)
				var backup_err := DirAccess.copy_absolute(abs_path, abs_path + ".corrupt.bak")
				push_warning("[GameProgressManager] Failed to load %s (error %d). Backup %s." % [
					save_path, err, "saved to game_progress.cfg.corrupt.bak" if backup_err == OK else "FAILED (error %d)" % backup_err])
				_cached_cfg = ConfigFile.new()
	return _cached_cfg

static func _save_config() -> void:
	if _cached_cfg != null:
		_write_config(_cached_cfg, save_path_for(_player_slot))


static func _write_config(cfg: ConfigFile, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err := cfg.save(path)
	if err != OK:
		push_warning("[GameProgressManager] Could not save %s (error %d)." % [path, err])
	return err == OK

static func has_seen_intro_cutscene() -> bool:
	return _get_config().get_value(SECTION_PROGRESS, KEY_INTRO_SEEN, false)

static func set_intro_cutscene_seen(seen: bool = true) -> void:
	var cfg := _get_config()
	cfg.set_value(SECTION_PROGRESS, KEY_INTRO_SEEN, seen)
	_save_config()

static func is_level_cleared(level_num: int) -> bool:
	return _get_config().get_value(SECTION_LEVELS, "level_%d" % level_num, false)

static func set_level_cleared(level_num: int, cleared: bool = true) -> void:
	var cfg := _get_config()
	cfg.set_value(SECTION_LEVELS, "level_%d" % level_num, cleared)
	_save_config()


## เกณฑ์ดาวตามคะแนน (จุดเดียวที่กำหนดเกณฑ์): >= 80 = 3 ดาว, >= 65 = 2 ดาว, อื่น ๆ = 1 ดาว
static func stars_for_score(score: int) -> int:
	if score >= 80:
		return 3
	if score >= 65:
		return 2
	return 1


static func get_level_stars(level_num: int) -> int:
	var cfg := _get_config()
	if cfg.has_section_key(SECTION_STARS, "level_%d" % level_num):
		var saved_stars := int(cfg.get_value(SECTION_STARS, "level_%d" % level_num, 0))
		var saved_score := int(cfg.get_value(SECTION_SCORES, "level_%d" % level_num, 0))
		return maxi(saved_stars, stars_for_score(saved_score) if saved_score > 0 else 0)
	if is_level_cleared(level_num):
		var saved_score := int(cfg.get_value(SECTION_SCORES, "level_%d" % level_num, 0))
		return stars_for_score(saved_score) if saved_score > 0 else 1
	return 0


static func set_level_stars(level_num: int, stars: int) -> void:
	var cfg := _get_config()
	var current := int(cfg.get_value(SECTION_STARS, "level_%d" % level_num, 0))
	if stars > current:
		cfg.set_value(SECTION_STARS, "level_%d" % level_num, stars)
		_save_config()


static func get_level_score(level_num: int) -> int:
	return int(_get_config().get_value(SECTION_SCORES, "level_%d" % level_num, 0))


static func set_level_score(level_num: int, score: int) -> void:
	var cfg := _get_config()
	var current := int(cfg.get_value(SECTION_SCORES, "level_%d" % level_num, 0))
	if score > current:
		cfg.set_value(SECTION_SCORES, "level_%d" % level_num, score)
		_save_config()


static var _last_run_level: int = -1
static var _last_run_stars: int = 0
static var _last_run_score: int = 0
static var _last_run_prev_score: int = 0
static var _last_run_score_diff: int = 0


## คะแนนจากเวลาที่เหลือ (time_remaining < 0 = ไม่มีตัวจับเวลาในรอบนี้ ไม่นับเป็นหมดเวลา)
static func calculate_score(time_remaining: float, time_limit: float) -> int:
	var score: int = 80
	if time_limit > 0.0 and time_remaining >= 0.0:
		# คิดคะแนนตามสัดส่วนเวลาที่เหลือ (ช่วง 80 - 100 คะแนนหากผ่านทันเวลา เพื่อการันตี 3 ดาว ให้ผู้เล่นพิมพ์ผิดแก้ตัวได้โดยไม่เสียดาว)
		var ratio := clampf(time_remaining / time_limit, 0.0, 1.0)
		if time_remaining > 0.0:
			score = 80 + int(20.0 * ratio)
		else:
			score = 65
	else:
		score = 85

	return score


static func record_level_clear(level_num: int, time_remaining: float, time_limit: float, max_score: int = 100) -> Dictionary:
	var score: int = calculate_score(time_remaining, time_limit)
	# เกณฑ์ดาวตามคะแนน:
	# >= 80 คะแนน: 3 ดาว
	# >= 65 คะแนน: 2 ดาว
	# < 65 คะแนน: 1 ดาว
	var stars: int = stars_for_score(score)

	var prev_score := get_level_score(level_num)
	set_level_cleared(level_num, true)
	set_level_stars(level_num, stars)
	set_level_score(level_num, score)

	_last_run_level = level_num
	_last_run_stars = stars
	_last_run_score = score
	_last_run_prev_score = prev_score
	_last_run_score_diff = maxi(0, score - prev_score)

	return {
		"stars": stars,
		"score": score,
		"prev_score": prev_score,
		"score_diff": _last_run_score_diff
	}


static func get_last_run_result() -> Dictionary:
	return {
		"level": _last_run_level,
		"stars": _last_run_stars,
		"score": _last_run_score,
		"prev_score": _last_run_prev_score,
		"score_diff": _last_run_score_diff
	}


static func reset_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION_PROGRESS, KEY_INTRO_SEEN, false)
	for i in range(1, TOTAL_LEVELS + 1):
		cfg.set_value(SECTION_LEVELS, "level_%d" % i, false)
		cfg.set_value(SECTION_STARS, "level_%d" % i, 0)
		cfg.set_value(SECTION_SCORES, "level_%d" % i, 0)
	_cached_cfg = cfg
	_save_config()
	_reset_transient_state()


## ล้างสถานะที่ส่งต่อระหว่างฉาก (ไม่แตะไฟล์เซฟ)
static func _reset_transient_state() -> void:
	_selected_level_number = 1
	_sandbox_return_scene = ""
	_pending_mission_step = 0
	_resume_dialogue_phase = -1
	clear_level_timer()
	_last_run_level = -1
	_last_run_stars = 0
	_last_run_score = 0
	_last_run_prev_score = 0
	_last_run_score_diff = 0
