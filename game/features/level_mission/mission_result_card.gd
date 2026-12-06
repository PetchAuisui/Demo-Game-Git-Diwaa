class_name MissionResultCard
extends Control

## การ์ดผลของขั้น: ผ่าน = ปุ่มทอง "ไปต่อ", แพ้ = ปุ่ม "ลองชั้นนี้ใหม่"
## อยู่กลางห้องเหนือวงร่ายเวท ซึ่งเป็นจุดที่ผู้เล่นมองอยู่ตอนร่ายคาถาสุดท้าย — ไม่ต้องกวาดตาหาปุ่มที่มุมจอ
## กดได้ทั้งคลิกและ Enter แต่เริ่มรับหลังการ์ดขึ้นเต็มแล้ว (Enter ที่เพิ่งใช้ร่ายคาถาจึงไม่ข้ามการ์ดไปเอง)

signal continue_pressed
signal retry_pressed

const FONT_REGULAR_PATH := "res://assets/fonts/ChakraPetch-Regular.ttf"
const FONT_BOLD_PATH := "res://assets/fonts/ChakraPetch-Bold.ttf"
const GOLD := Color("ffd36b")
const INK := Color("2b1a0e")
const PULSE_SCALE := 1.05

var _card: PanelContainer
var _card_style: StyleBoxFlat
var _title_label: Label
var _message_label: Label
var _button: Button
var _retry_mode := false
var _armed := false
var _intro_tween: Tween
var _pulse_tween: Tween


func _init() -> void:
	name = "MissionResultCard"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func show_complete(message: String, delay: float = 0.0) -> void:
	_retry_mode = false
	_present("ผ่านแล้ว!", message, "ไปต่อ ▶", GOLD, delay)


func show_failed(message: String, delay: float = 0.0) -> void:
	_retry_mode = true
	_present("พลังหมด!", message, "ลองชั้นนี้ใหม่", SandboxThemeTokens.ERROR_TEXT, delay)


func dismiss() -> void:
	_stop_tweens()
	_armed = false
	visible = false


## การ์ดขึ้นเต็มและกดได้แล้ว
func is_armed() -> bool:
	return _armed


## ทำสิ่งที่ปุ่มบนการ์ดทำ (ใช้กับ Enter เปล่าในวงร่ายเวทด้วย)
func activate() -> void:
	if not _armed:
		return
	_armed = false
	if _retry_mode:
		retry_pressed.emit()
	else:
		continue_pressed.emit()
	# ผู้รับไม่ได้ปิดการ์ด = ยังไปต่อ/เริ่มใหม่ไม่ได้ตอนนี้ ต้องกดใหม่ได้ ไม่ค้าง
	_armed = visible


func _present(title: String, message: String, button_text: String, accent: Color, delay: float) -> void:
	_stop_tweens()
	_armed = false
	_title_label.text = title
	_title_label.add_theme_color_override("font_color", accent)
	_message_label.text = message
	_card_style.border_color = accent
	_button.text = button_text
	_button.scale = Vector2.ONE
	modulate.a = 0.0
	visible = true
	_intro_tween = create_tween()
	if delay > 0.0:
		_intro_tween.tween_interval(delay)
	_intro_tween.tween_callback(func() -> void:
		_card.pivot_offset = _card.size * 0.5
		_card.scale = Vector2.ONE * 0.85)
	_intro_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	_intro_tween.parallel().tween_property(_card, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_callback(_arm)


func _arm() -> void:
	_armed = true
	_button.grab_focus()
	_button.pivot_offset = _button.size * 0.5
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_button, "scale", Vector2.ONE * PULSE_SCALE, 0.5).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_button, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _stop_tweens() -> void:
	for tween: Tween in [_intro_tween, _pulse_tween]:
		if tween != null and tween.is_valid():
			tween.kill()


func _build() -> void:
	# หรี่ห้องด้านหลังให้การ์ดเป็นสิ่งเดียวที่เด่น (มุมโค้งเท่ากรอบห้อง)
	var dim := Panel.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim_style := StyleBoxFlat.new()
	dim_style.bg_color = Color(0.02, 0.015, 0.05, 0.55)
	dim_style.set_corner_radius_all(14)
	dim.add_theme_stylebox_override("panel", dim_style)
	add_child(dim)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(580, 0)
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.08, 0.05, 0.14, 0.97)
	_card_style.set_border_width_all(3)
	_card_style.set_corner_radius_all(12)
	_card_style.content_margin_left = 32
	_card_style.content_margin_right = 32
	_card_style.content_margin_top = 20
	_card_style.content_margin_bottom = 20
	_card.add_theme_stylebox_override("panel", _card_style)
	center.add_child(_card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_card.add_child(column)
	_title_label = _make_label(40, GOLD, FONT_BOLD_PATH)
	column.add_child(_title_label)
	_message_label = _make_label(22, Color("fff3d6"), FONT_REGULAR_PATH)
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_message_label)

	_button = Button.new()
	_button.custom_minimum_size = Vector2(340, 72)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.add_theme_font_size_override("font_size", 30)
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_button.add_theme_font_override("font", load(FONT_BOLD_PATH) as Font)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_button.add_theme_color_override(color_name, INK)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = GOLD.lightened(0.3) if state == "hover" else (GOLD.darkened(0.15) if state == "pressed" else GOLD)
		style.set_corner_radius_all(14)
		style.shadow_color = Color(GOLD, 0.35)
		style.shadow_size = 12
		_button.add_theme_stylebox_override(state, style)
	_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_button.pressed.connect(activate)
	column.add_child(_button)

	var caption := _make_label(18, Color("c9b6ff"), FONT_REGULAR_PATH)
	caption.text = "คลิกปุ่มนี้ หรือกด Enter"
	column.add_child(caption)


func _make_label(font_size: int, color: Color, font_path: String) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if ResourceLoader.exists(font_path):
		label.add_theme_font_override("font", load(font_path) as Font)
	return label
