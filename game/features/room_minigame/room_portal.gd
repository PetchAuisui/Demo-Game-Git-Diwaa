class_name RoomPortal
extends Control
## ประตูมิติเหนือแท่นวางคัมภีร์ที่ว่าง (ด่าน git init — RoomGame.portal) แทนคลื่นโกลาหลและภูต
##   ผนึก    วงรีหินหม่น อักขระแปดตัวดับสนิท ตรงกลางมีรอยแยกบาง ๆ ที่แสงทองลอดออกมาเป็นจังหวะหายใจ
##           ประกายเล็ก ๆ รั่วออกจากรอยแยกลอยขึ้น — มีบางอย่างรออยู่อีกฝั่ง
##   ignite  ประกายคาถากระทบผนึก อักขระติดไฟทีละตัวรอบวง
##   tear    รอยแยกถ่างออกเป็นวงรีแสงสีของมิติ ด้านในหมุนวนเป็นเกลียว แสงวาบเป็นกากบาท
##   seal    คัมภีร์ข้ามมาแล้ว วงรีหุบเข้าเป็นเส้นแสงเส้นเดียวแล้วหายไป — มิตินั้นถูกเก็บไว้ในคัมภีร์ (.git)
## วาดด้วยสี่เหลี่ยมพิกเซลขนาดเท่ากัน (หน่วย unit) ไม่ไล่สี ไม่ใช้ z_index
## อยู่ใต้กล้องของห้อง (RoomView._wake_layer) จึงถูกซูมไปพร้อมห้องตอนห้องยังหลับ ไม่รับเมาส์

const RUNES := 8
const STONE := RoomFurniture.STONE

## จุดกลางประตู (พิกัดของ control นี้) และหน่วยพิกเซล — RoomView ตั้งตามแท่นวางคัมภีร์
var center := Vector2.ZERO
var unit := 3.0
## สีของมิติปลายทาง (main = ทองอุ่น)
var color := Color("ebcb70")

var _lit := 0.0       # อักขระที่ติดแล้ว 0..1
var _open := 0.0      # รอยแยกถ่างออก 0..1
var _close := 0.0     # หุบกลับเป็นเส้นแสง 0..1
var _flash := 0.0     # แสงวาบตอนผนึกแตก (1 → 0)
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## ขนาดครึ่งกว้าง/ครึ่งสูงของวงหิน (พิกเซล)
func radii() -> Vector2:
	return Vector2(15.0, 19.0) * unit


## ประกายคาถากระทบผนึก: อักขระติดไฟทีละตัวรอบวง
func ignite(seconds: float) -> void:
	create_tween().tween_property(self, "_lit", 1.0, seconds)


## ผนึกแตก: รอยแยกถ่างเป็นวงรีแสง (เด้งเกินนิดหนึ่ง) พร้อมแสงวาบ
func tear_open(seconds: float) -> void:
	_lit = 1.0
	_flash = 1.0
	create_tween().tween_property(self, "_open", 1.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## คัมภีร์ข้ามมาแล้ว: ประตูหุบเข้าเป็นเส้นแสงแล้วหายไป (ลบตัวเองเมื่อจบ)
func seal_shut(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_close", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 2.2)
	queue_redraw()


func _draw() -> void:
	var r := radii()
	var u := unit
	# หุบเข้า: กว้างลดลงจนเหลือเส้นเดียว แล้วเส้นนั้นจางหาย
	var squeeze := 1.0 - ease(_close, 1.6)
	var fade := 1.0 - maxf(0.0, (_close - 0.75) / 0.25)
	if fade <= 0.0:
		return
	var inner := Vector2(r.x - 3.0 * u, r.y - 3.0 * u)
	_draw_interior(inner, squeeze, fade)
	_draw_ring(r, squeeze, fade)
	if _flash > 0.0:
		_draw_rays(r, _flash * fade)


## ด้านในประตู: มืดสนิทตอนผนึก (มีรอยแยกเรือง) · ถ่างออกเป็นวงแสงซ้อนเป็นขั้น + เกลียวจุดหมุนวน
func _draw_interior(inner: Vector2, squeeze: float, fade: float) -> void:
	var u := unit
	var open := clampf(_open, 0.0, 1.2)
	# ความมืดในวง (หายไปเมื่อแสงถ่างเต็ม)
	_oval(inner * Vector2(squeeze, 1.0), Color(0.03, 0.02, 0.07, 0.92 * fade))
	if open <= 0.0:
		# รอยแยกที่ยังปิด: เส้นแสงบาง ๆ หายใจเป็นจังหวะ ยิ่งอักขระติดยิ่งสว่าง
		var breath := 0.3 + 0.2 * sin(_time * 2.2) + 0.5 * _lit
		var h := inner.y * 1.6
		draw_rect(Rect2(center.x - u * 0.5, center.y - h * 0.5, u, h), Color(color.lightened(0.3), breath * fade))
		draw_rect(Rect2(center.x - u * 1.5, center.y - h * 0.3, u * 3.0, h * 0.6), Color(color, breath * 0.25 * fade))
		_draw_motes(inner, fade)
		return
	# วงแสงซ้อนสี่ขั้น: ขอบเข้มของมิติ → กลาง → สว่าง → แกนขาว
	var span := Vector2(maxf(u, inner.x * open), inner.y) * Vector2(squeeze, 1.0)
	var steps := [[1.0, color.darkened(0.55)], [0.74, color.darkened(0.2)], [0.48, color], [0.22, color.lightened(0.7)]]
	for step: Array in steps:
		_oval(span * float(step[0]), Color(step[1] as Color, fade))
	# เกลียวจุดไหลเข้าหาแกนกลาง หมุนตลอดเวลา
	for i in 22:
		var t := fmod(float(i) / 22.0 + _time * 0.45, 1.0)
		var a := _time * 2.6 + i * 2.4 + t * 5.0
		var p := center + Vector2(cos(a) * span.x, sin(a) * span.y) * (1.0 - t) * 0.9
		var c := color.lightened(0.6) if i % 3 == 0 else color.lightened(0.25)
		draw_rect(Rect2((p / u).round() * u - Vector2(u, u) * 0.5, Vector2(u, u) * (2.0 if i % 4 == 0 else 1.0)),
				Color(c, (0.35 + 0.65 * t) * fade))


## ประกายเล็ก ๆ รั่วออกจากรอยแยกแล้วลอยขึ้น (ตอนผนึก)
func _draw_motes(inner: Vector2, fade: float) -> void:
	var u := unit
	for i in 4:
		var t := fmod(_time * 0.35 + i * 0.27, 1.0)
		var x := center.x + sin(_time * 1.3 + i * 2.0) * u * (1.0 + t * 3.0)
		var y := center.y + inner.y * (0.5 - t * 1.4)
		var a := sin(t * PI) * (0.5 + 0.5 * _lit) * fade
		draw_rect(Rect2(Vector2(x, y).round() - Vector2(u, u) * 0.5, Vector2(u, u)), Color(color.lightened(0.4), a))


## วงหินรอบประตู: ก้อนหินพิกเซลเรียงเป็นวงรี (ขอบบนซ้ายสว่าง) และอักขระแปดตัวที่ติดไฟทีละตัว
func _draw_ring(r: Vector2, squeeze: float, fade: float) -> void:
	var u := unit
	var glow := clampf(_open, 0.0, 1.0)
	var stone := (STONE[2] as Color).lerp(color.darkened(0.25), glow * 0.6)
	var light := (STONE[4] as Color).lerp(color.lightened(0.3), glow * 0.7)
	var shade := (STONE[1] as Color).lerp(color.darkened(0.6), glow * 0.5)
	var count := 44
	for i in count:
		var a := TAU * i / count
		var p := center + Vector2(cos(a) * r.x * squeeze, sin(a) * r.y)
		var cell := ((p / u).round() * u) - Vector2(1.5, 1.5) * u
		draw_rect(Rect2(cell, Vector2(3, 3) * u), Color(stone, fade))
		if cos(a) + sin(a) < -0.4:
			draw_rect(Rect2(cell, Vector2(3, 1) * u), Color(light, fade))
		elif cos(a) + sin(a) > 0.6:
			draw_rect(Rect2(cell + Vector2(0, 2) * u, Vector2(3, 1) * u), Color(shade, fade))
	for k in RUNES:
		var a := TAU * k / RUNES - PI * 0.5
		var p := center + Vector2(cos(a) * r.x * squeeze, sin(a) * r.y)
		var on := float(k) < _lit * RUNES
		var c := color.lightened(0.45) if on else Color(0.56, 0.52, 0.74)
		var alpha := (0.85 + 0.15 * sin(_time * 5.0 + k)) if on else 0.75
		_rune(((p / u).round() * u), k, Color(c, alpha * fade))


## อักขระหนึ่งตัวบนวงหิน (สี่แบบสลับกัน) ขนาด 3x3 พิกเซล
func _rune(at: Vector2, kind: int, c: Color) -> void:
	var u := unit
	var shapes := [
		[Vector2(0, -1), Vector2(0, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)],
		[Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1), Vector2(1, -1)],
		[Vector2(0, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 0)],
		[Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, -1), Vector2(1, 0)],
	]
	for cell: Vector2 in shapes[kind % shapes.size()]:
		draw_rect(Rect2(at + cell * u - Vector2(u, u) * 0.5, Vector2(u, u)), c)


## แสงวาบตอนผนึกแตก: แฉกแสงสี่ทิศเป็นขั้นพิกเซล
func _draw_rays(r: Vector2, strength: float) -> void:
	var u := unit
	var reach := Vector2(r.x * 2.2, r.y * 1.6) * (1.2 - strength * 0.2)
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var length := absf(dir.x) * reach.x + absf(dir.y) * reach.y
		var n := int(length / (2.0 * u))
		for i in n:
			var t := float(i) / maxf(1.0, n)
			var p := center + dir * (r.x * 0.3 + length * t)
			var w := (2.0 if t < 0.5 else 1.0) * u
			draw_rect(Rect2((p / u).round() * u - Vector2(w, w) * 0.5, Vector2(w, w)), Color(color.lightened(0.6), strength * (1.0 - t)))


## วงรีทึบแบบพิกเซล: เติมทีละแถว ขอบเป็นขั้นบันได
func _oval(half: Vector2, c: Color) -> void:
	if half.x < 0.5 or half.y < 0.5:
		return
	var u := unit
	var rows := int(half.y / u)
	for row in range(-rows, rows + 1):
		var y := row * u
		var k := 1.0 - pow(y / half.y, 2.0)
		if k <= 0.0:
			continue
		var w := maxf(u, round(half.x * sqrt(k) / u) * u)
		draw_rect(Rect2(center.x - w, center.y + y - u * 0.5, w * 2.0, u), c)
