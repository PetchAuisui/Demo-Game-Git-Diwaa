extends Control

## หน้าต่างสรุปผลเมื่อผ่านด่าน (Level Clear / Success Modal)
## แสดงโครงสร้างหน้าต่าง Success พร้อมผลดาว สรุปคะแนน คีย์เวิร์ดประจำด่าน
## และปุ่มควบคุม 3 ปุ่ม: "เล่นอีกครั้ง", "กลับไปหน้าเลือกด่าน", "ด่านต่อไป"
## ยกเว้นด่านสุดท้ายของภาค 1 (ชั้น 15): หัวหน้าต่าง "จบภาค 1" + แผงปิดภาค และเหลือ 2 ปุ่ม
## "เล่นอีกครั้ง" กับ "กลับหน้าเลือกด่าน" (ปุ่มถัดไปใช้ไอคอนหน้าเลือกด่าน ส่วนปุ่มกลับไปหน้าเลือกด่านเดิมถูกซ่อน)

@onready var btn_replay: Button = $WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnReplay
@onready var btn_level_select: Button = $WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnLevelSelect
@onready var btn_next_level: Button = $WindowPanel/VBoxMain/Margin/VBox/HBoxButtons/BtnNextLevel

const STAR_GOLD := preload("res://assets/icons/star_gold.png")
const STAR_GOLD_SHEET := preload("res://assets/icons/star_gold_sheet.png")
const STAR_GRAY := preload("res://assets/icons/star_gray.png")

const FRAME_W := 320
const FRAME_H := 320
const COLS := 8
const TOTAL_FRAMES := 31
const FRAME_DURATION := 0.09 # ~11 fps matching original Animated Star GIF (100ms)

## ด่านสุดท้ายของภาค 1: ผ่านแล้วแสดงแผงปิดภาค และปุ่มถัดไปพากลับหน้าเลือกด่าน (ภาค 2 ยังไม่เปิด)
const ACT1_FINAL_LEVEL := 15
const ACT_CLOSURE_BUTTON_TEXT := "กลับหน้าเลือกด่าน"
const ACT_CLOSURE_WINDOW_TITLE := "จบภาค 1"

var _anim_gold_stars: Array[TextureRect] = []
var _anim_frame: int = 0
var _anim_time: float = 0.0

@export var level_number: int = 1
@export var level_command: String = "git version"
@export var level_keyword: String = "git --version เพื่อเช็กความพร้อมของ Git และ git config เพื่อตั้งชื่อกับอีเมลผู้สร้างงาน"
@export var replay_scene_path: String = "res://features/dialogue/level_dialogue_view.tscn"
@export var level_select_scene_path: String = "res://features/level_select/level_select_view.tscn"

@onready var level_title_label: Label = $WindowPanel/VBoxMain/Margin/VBox/LevelTitle
@onready var star1: TextureRect = $WindowPanel/VBoxMain/Margin/VBox/StarsHBox/Star1
@onready var star2: TextureRect = $WindowPanel/VBoxMain/Margin/VBox/StarsHBox/Star2
@onready var star3: TextureRect = $WindowPanel/VBoxMain/Margin/VBox/StarsHBox/Star3

func _process(delta: float) -> void:
	if _anim_gold_stars.is_empty():
		return
	_anim_time += delta
	if _anim_time >= FRAME_DURATION:
		_anim_time -= FRAME_DURATION
		_anim_frame = (_anim_frame + 1) % TOTAL_FRAMES
		for i in range(_anim_gold_stars.size()):
			var star := _anim_gold_stars[i]
			var star_frame := (_anim_frame + i * 8) % TOTAL_FRAMES
			var col := star_frame % COLS
			var row := star_frame / COLS
			var reg := Rect2(col * FRAME_W, row * FRAME_H, FRAME_W, FRAME_H)
			if star and star.texture is AtlasTexture:
				(star.texture as AtlasTexture).region = reg

@onready var score_current_label: Label = $WindowPanel/VBoxMain/Margin/VBox/ScorePanel/VBoxScore/Row1/Value
@onready var score_prev_label: Label = $WindowPanel/VBoxMain/Margin/VBox/ScorePanel/VBoxScore/Row2/Value
@onready var score_diff_label: Label = $WindowPanel/VBoxMain/Margin/VBox/ScorePanel/VBoxScore/Row3/Value

@onready var keyword_header_label: Label = $WindowPanel/VBoxMain/Margin/VBox/KeywordPanel/VBoxKW/HeaderHBox/Header
@onready var keyword_body_label: Control = $WindowPanel/VBoxMain/Margin/VBox/KeywordPanel/VBoxKW/Body

func _ready() -> void:
	_apply_level_info()
	if btn_replay:
		btn_replay.focus_mode = Control.FOCUS_NONE
		btn_replay.pressed.connect(_on_replay_pressed)
	if btn_level_select:
		btn_level_select.focus_mode = Control.FOCUS_NONE
		btn_level_select.pressed.connect(_on_level_select_pressed)
	if btn_next_level:
		btn_next_level.focus_mode = Control.FOCUS_NONE
		btn_next_level.pressed.connect(_on_next_level_pressed)
	_celebrate.call_deferred()


## ฉลองผ่านด่าน: พลุกระดาษจากสองมุมล่าง + ดอกไม้ไฟเหนือหน้าต่าง (เอฟเฟกต์ pixel art จาก PixelFx)
func _celebrate() -> void:
	var view := get_viewport_rect().size
	var unit := maxf(2.0, round(view.y / 270.0))
	PixelFx.spawn(self, "confetti", Vector2(view.x * 0.22, view.y * 0.98), unit)
	PixelFx.spawn(self, "confetti", Vector2(view.x * 0.78, view.y * 0.98), unit, 0.0, true)
	await get_tree().create_timer(0.35).timeout
	if is_inside_tree():
		PixelFx.spawn(self, "gate_open", Vector2(view.x * 0.15, view.y * 0.3), unit * 0.8)
		PixelFx.spawn(self, "gate_open", Vector2(view.x * 0.85, view.y * 0.32), unit * 0.8, 0.15, true)

## ด่านที่ให้เศษคัมภีร์ (4–15): บรรทัดทองใต้ชื่อด่าน บอกว่าได้เศษชิ้นไหน (n/FragmentLedger.TOTAL) และถ้อยคำของปรมาจารย์
func _add_fragment_line() -> void:
	var number := FragmentLedger.for_level(level_number)
	if number <= 0 or level_title_label == null or level_title_label.get_parent() == null:
		return
	var line := Label.new()
	line.name = "FragmentLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text = "✦ ได้รับเศษคัมภีร์ชิ้นที่ %d/%d  \"%s\"" % [number, FragmentLedger.TOTAL, FragmentLedger.text_of(number)]
	line.add_theme_color_override("font_color", Color("9a5a12")) # ทองเข้ม อ่านออกบนกระดาษสีอ่อนของหน้าต่าง
	var font := level_title_label.get_theme_font("font")
	if font != null:
		line.add_theme_font_override("font", font)
	line.add_theme_font_size_override("font_size", maxi(18, int(level_title_label.get_theme_font_size("font_size") * 0.6)))
	var parent := level_title_label.get_parent()
	parent.add_child(line)
	parent.move_child(line, level_title_label.get_index() + 1)
	line.modulate.a = 0.0
	var tw := line.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(line, "modulate:a", 1.0, 0.4)


## ดึงข้อมูลด่านที่เพิ่งเล่นจบ (ด่านที่เลือกไว้) มาแสดงชื่อคำสั่งและคีย์เวิร์ดประจำด่าน
func _apply_level_info() -> void:
	level_number = GameProgressManager.get_selected_level_number()
	var data := LevelDataLoader.load_data(level_number)
	if not data.is_empty():
		level_command = LevelDataLoader.get_display_command(level_number, data)
		level_keyword = str(data.get("clear_keyword", level_keyword))
	if level_title_label:
		level_title_label.text = "ด่านที่ %d : %s" % [level_number, level_command]
	_add_fragment_line()
	if keyword_header_label:
		keyword_header_label.text = "บันทึกคัมภีร์เวทประจำด่านที่ %d" % level_number
	if keyword_body_label:
		var formatted := _format_keyword_text(level_keyword)
		if keyword_body_label is RichTextLabel:
			keyword_body_label.text = "[center]%s[/center]" % formatted
		elif "text" in keyword_body_label:
			keyword_body_label.text = level_keyword

	# ผลรอบล่าสุดใช้ได้เฉพาะเมื่อเป็นของด่านนี้ ไม่งั้นแสดงค่าที่บันทึกไว้จริง (ไม่แต่งตัวเลขและไม่เขียนเซฟจากหน้านี้)
	var last_run := GameProgressManager.get_last_run_result()
	var current_score: int
	var earned_stars: int
	var prev_score: int
	var score_diff: int
	if int(last_run.get("level", -1)) == level_number:
		current_score = int(last_run.get("score", 0))
		earned_stars = int(last_run.get("stars", 0))
		prev_score = int(last_run.get("prev_score", 0))
		score_diff = int(last_run.get("score_diff", 0))
	else:
		current_score = GameProgressManager.get_level_score(level_number)
		earned_stars = GameProgressManager.get_level_stars(level_number)
		prev_score = current_score
		score_diff = 0

	_anim_gold_stars.clear()
	var stars_list: Array[TextureRect] = [star1, star2, star3]
	for i in range(stars_list.size()):
		var star := stars_list[i]
		if not star:
			continue
		star.self_modulate = Color.WHITE
		if i < earned_stars:
			var atlas := AtlasTexture.new()
			atlas.atlas = STAR_GOLD_SHEET
			var start_frame := (i * 8) % TOTAL_FRAMES
			var col := start_frame % COLS
			var row := start_frame / COLS
			atlas.region = Rect2(col * FRAME_W, row * FRAME_H, FRAME_W, FRAME_H)
			star.texture = atlas
			_anim_gold_stars.append(star)
		else:
			star.texture = STAR_GRAY

	_animate_stars_entrance(earned_stars)

	if score_current_label:
		score_current_label.text = str(current_score)
	if score_prev_label:
		score_prev_label.text = str(prev_score)
	if score_diff_label:
		score_diff_label.text = "+%d" % score_diff

	_apply_act_closure()


## ข้อความปิดภาค 1 (บรรทัดหัวแผง + บรรทัดเศษคัมภีร์และภาคถัดไป) คืน "" ถ้าไม่ใช่ด่านสุดท้ายของภาค 1
static func act_closure_text(level_id: int) -> String:
	if level_id != ACT1_FINAL_LEVEL:
		return ""
	return "จบภาค 1 — หอคอยเวทมนตร์\nเศษคัมภีร์ %d/%d · ภาค 2 คลังเวทกลาง เร็ว ๆ นี้" % [
			FragmentLedger.collected_before(level_id + 1), FragmentLedger.TOTAL]


## ผ่านด่านสุดท้ายของภาค 1: หัวหน้าต่าง "จบภาค 1" แผงปิดภาคเหนือแถวปุ่ม และเหลือปุ่มกลับหน้าเลือกด่านปุ่มเดียว
## (ปุ่มถัดไปเปลี่ยนป้ายและไอคอนเป็นหน้าเลือกด่าน ส่วนปุ่มกลับไปหน้าเลือกด่านเดิมถูกซ่อน ไม่ให้มีสองปุ่มที่ทำอย่างเดียวกัน)
func _apply_act_closure() -> void:
	var text := act_closure_text(level_number)
	if text.is_empty() or btn_next_level == null:
		return
	var window_title := get_node_or_null("WindowPanel/VBoxMain/TitleBar/TitleLabel") as Label
	if window_title:
		window_title.text = ACT_CLOSURE_WINDOW_TITLE
	var next_label := btn_next_level.get_node_or_null("VBoxContent/Label") as Label
	if next_label:
		next_label.text = ACT_CLOSURE_BUTTON_TEXT
	if btn_level_select:
		var select_icon := btn_level_select.get_node_or_null("VBoxContent/Icon") as TextureRect
		var next_icon := btn_next_level.get_node_or_null("VBoxContent/Icon") as TextureRect
		if select_icon and next_icon:
			next_icon.texture = select_icon.texture
		btn_level_select.visible = false
	var buttons := btn_next_level.get_parent()
	var column := buttons.get_parent() if buttons else null
	if column == null or column.has_node("ActClosurePanel"):
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2b2140") # ม่วงหอคอย ให้แผงปิดภาคเด่นจากกระดาษสีอ่อนของหน้าต่าง
	style.border_color = Color("c9962e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 12.0
	var panel := PanelContainer.new()
	panel.name = "ActClosurePanel"
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var lines := text.split("\n")
	var font: Font = level_title_label.get_theme_font("font") if level_title_label else null
	for i in range(lines.size()):
		var line := Label.new()
		line.name = "Title" if i == 0 else "Body"
		line.text = lines[i]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_color_override("font_color", Color("f2cf72") if i == 0 else Color("eee4cf"))
		if font != null:
			line.add_theme_font_override("font", font)
		line.add_theme_font_size_override("font_size", 26 if i == 0 else 19)
		box.add_child(line)
	column.add_child(panel)
	column.move_child(panel, buttons.get_index())
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(panel, "modulate:a", 1.0, 0.4)

func _on_replay_pressed() -> void:
	var target = replay_scene_path
	if target == "" or not ResourceLoader.exists(target):
		target = "res://features/dialogue/level_dialogue_view.tscn"
	if not SceneLoader.change_scene(get_tree(), target):
		get_tree().change_scene_to_file(target)

func _on_level_select_pressed() -> void:
	var target = level_select_scene_path
	if target == "" or not ResourceLoader.exists(target):
		target = "res://features/level_select/level_select_view.tscn"
	if not SceneLoader.change_scene(get_tree(), target):
		get_tree().change_scene_to_file(target)

func _on_next_level_pressed() -> void:
	# ปัจจุบันด่านถัดไปยังเป็นโครง จึงเปิดหน้าเลือกด่าน
	_on_level_select_pressed()

func _input(event: InputEvent) -> void:
	# ปิดการใช้งานปุ่ม Spacebar และ Enter บนหน้าดาว เพื่อให้ผู้เล่นใช้การคลิกเมาส์เท่านั้นตามคำขอ
	if event is InputEventKey:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			_on_level_select_pressed()

## เล่นเฉพาะ Pop-in Bounce ตอนเปิดหน้าต่าง โดยไม่เอียงหรือบิดดาว เพื่อให้เห็น pixel art ของ GIF แท้ ๆ ชัดเจน
func _animate_stars_entrance(earned_stars: int) -> void:
	var stars: Array[TextureRect] = [star1, star2, star3]
	for i in range(stars.size()):
		var star := stars[i]
		if not star:
			continue
		star.pivot_offset = star.custom_minimum_size / 2.0
		star.scale = Vector2.ZERO
		star.rotation_degrees = 0.0

		var tw := create_tween()
		tw.tween_interval(0.10 + i * 0.15)
		tw.tween_property(star, "scale", Vector2(1.2, 1.2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _format_keyword_text(raw_text: String) -> String:
	if "git --version" in raw_text and "git config" in raw_text:
		return "[color=#241708]• [color=#8f3800][b]git --version[/b][/color] : เช็กความพร้อมของ Git\n• [color=#8f3800][b]git config[/b][/color] : ตั้งชื่อและอีเมลของผู้สร้างงาน[/color]"
	var text := raw_text
	for cmd in ["git --version", "git config", "git init", "git status", "git add", "git commit", "git push", "git pull", "git branch"]:
		if cmd in text:
			text = text.replace(cmd, "[color=#8f3800][b]%s[/b][/color]" % cmd)
	return "[color=#241708]%s[/color]" % text
