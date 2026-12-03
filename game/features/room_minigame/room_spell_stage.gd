class_name RoomSpellStage
extends RefCounted
## ฉากของคาถาในห้อง: ทุกคาถาหลักของแต่ละด่านมี "ช่วงเวลาเด่น" ของตัวเองบนเฟอร์นิเจอร์และลานโกลาหล
## เหตุ → การปะทะ → ผล เสมอ (เวลร่าย → พลังวิ่งไปที่เป้า → เป้าตอบสนอง) ไม่ใช่สติกเกอร์ลอย ๆ
##   git init      ห้องหลับ (ซูมใกล้) ประตูมิติม่วงบนลานยังหลับ → ประกายคาถาปลุกประตูเป็นทอง → แสงปลุกห้อง
##                 → คัมภีร์ลอยออกจากประตูลงแท่น → เวลเดินเข้าประตูสู่มิติ main (ห้องที่ไม่มีประตู: วงเวทกาง → คัมภีร์ร่วงลงมา)
##   git clone     ประตูคลังเวทเปิดเหนือแท่น → คัมภีร์ลอยออกจากประตูลงมาประทับ
##   git status    แสงตะเกียงกวาดทั้งห้อง (ห้องมืดถูกเปิดเผย)
##   git log       หน้าประวัติปลิวออกจากคัมภีร์
##   git diff      ลำแสงเทียบรอยระหว่างสองโซน (- แดง / + เขียว) ตามรูปแบบคาถา
##   git add       แท่นเตรียมเรืองวาบ · git commit  พลังจากแท่นพุ่งเข้าคัมภีร์ หน้าใหม่ถูกจารึก
##   git restore   ควันคำสาปหลุดลอย · git reset  นาฬิกาเวทหมุนย้อน
##   git branch    รอยแยกมิติเปิด/ยุบในลาน · git switch  แสงมิติกวาดห้อง เวลหายวับไปอีกมิติ ห้องเปลี่ยนสี
##   git merge     พลังสองมิติพุ่งมาปะทะรวมกันที่คัมภีร์ · ปะทะ (conflict) ไฟกับน้ำแข็งชนกันที่แท่นเตรียม
##   git remote    สายเชื่อมทองระหว่างคัมภีร์กับคลังเวท (ตัดสาย = สายดำขาดสะบั้น)
##   git push/pull หน้าคัมภีร์ไหลเข้า/ออกจากประตูคลังเวท
##   git fetch     หน้าใหม่ลอยออกจากประตูคลังแล้วค้างรออยู่ที่ประตู — ไม่ไหลเข้าคัมภีร์ ไม่แตะผ้าปู
## ข้อมูลทั้งหมดมาจาก SpellEffectDetector (สิ่งที่ Git ทำจริง) ไม่ใช่การเดาจากข้อความคำสั่ง

const DESK := RoomGame.STATE_DESK
const ALTAR := RoomGame.STATE_ALTAR
const TOME := RoomGame.STATE_TOME

var _view: RoomView

## ชื่อคาถา (ป้ายในห้อง) ขึ้นตอนที่ผลกระทบเกิดจริง ไม่ใช่ตอนเริ่มร่าย — วินาทีหลังร่าย
## (คัมภีร์ถือกำเนิดประกาศเองตอนคัมภีร์ลงแท่น · คาถาสำรวจ/ล้มเหลวไม่ประกาศ เพราะห้องแสดงผลอยู่แล้ว)
const ANNOUNCE_AT := {
	SpellEffectDetector.Kind.INSCRIBED: 0.28,
	SpellEffectDetector.Kind.TO_ALTAR: 0.42,
	SpellEffectDetector.Kind.FROM_ALTAR: 0.1,
	SpellEffectDetector.Kind.CURSE_LIFTED: 0.25,
	SpellEffectDetector.Kind.TIME_REWIND: 0.35,
	SpellEffectDetector.Kind.DIMENSION_SPLIT: 0.25,
	SpellEffectDetector.Kind.DIMENSION_CLOSED: 0.25,
	SpellEffectDetector.Kind.DIMENSION_STEP: 0.4,
	SpellEffectDetector.Kind.DIMENSIONS_MERGED: 0.4,
	SpellEffectDetector.Kind.DIMENSION_CLASH: 0.3,
	SpellEffectDetector.Kind.PORTAL_SEND: 0.7,
	SpellEffectDetector.Kind.PORTAL_RECEIVE: 0.75,
	SpellEffectDetector.Kind.PORTAL_PEEK: 0.6,
	SpellEffectDetector.Kind.NAME_BOUND: 0.0,
	SpellEffectDetector.Kind.RUNE_GLOW: 0.0,
}


func _init(view: RoomView) -> void:
	_view = view


func play(effects: Array[Dictionary], command: String, snapshot: GitRepositorySnapshot) -> void:
	var tokens := LevelMission.tokenize(command)
	var spell := tokens[1] if tokens.size() >= 2 and tokens[0] == "git" else ""
	if spell == "remote" and not effects.any(func(e: Dictionary) -> bool: return e["kind"] == SpellEffectDetector.Kind.FIZZLE):
		_tether(tokens)
	for effect in effects:
		var kind := int(effect["kind"])
		if ANNOUNCE_AT.has(kind):
			_announce_later(effect, float(ANNOUNCE_AT[kind]))
		match kind:
			SpellEffectDetector.Kind.TOME_CREATED:
				if spell == "clone":
					_tome_from_vault(effect)
				else:
					_tome_born(effect)
			SpellEffectDetector.Kind.INSCRIBED:
				_inscribe()
			SpellEffectDetector.Kind.TO_ALTAR:
				_to_altar()
			SpellEffectDetector.Kind.FROM_ALTAR:
				_from_altar()
			SpellEffectDetector.Kind.REVEALED:
				match spell:
					"status":
						_lantern_sweep()
					"log", "show":
						_history_pages(snapshot)
					"diff":
						_compare_beam(tokens)
			SpellEffectDetector.Kind.CURSE_LIFTED:
				_curse_lifted(str(effect.get("detail", "")))
			SpellEffectDetector.Kind.TIME_REWIND:
				_rewind()
			SpellEffectDetector.Kind.DIMENSION_SPLIT, SpellEffectDetector.Kind.DIMENSION_CLOSED:
				_view.lane().vel_cast()
			SpellEffectDetector.Kind.DIMENSION_STEP:
				_dimension_step(str(effect.get("detail", "")))
			SpellEffectDetector.Kind.DIMENSIONS_MERGED:
				_merge()
			SpellEffectDetector.Kind.DIMENSION_CLASH:
				_clash()
			SpellEffectDetector.Kind.PORTAL_SEND:
				_portal_send()
			SpellEffectDetector.Kind.PORTAL_RECEIVE:
				_portal_receive()
			SpellEffectDetector.Kind.PORTAL_PEEK:
				_portal_peek()
			SpellEffectDetector.Kind.FIZZLE:
				_view.lane().fizzle()


# ---------------------------------------------------------------- จุดอ้างอิง

func _announce_later(effect: Dictionary, seconds: float) -> void:
	if seconds > 0.0:
		await _wait(seconds)
	_view.announce(effect)


func _fx() -> Control:
	return _view.fx_layer()


func _u() -> float:
	return _view.fx_unit()


func _top(state: String) -> Vector2:
	var furniture := _view.furniture(state)
	return _view.to_fx(furniture.top_global()) if furniture != null else _fx().size * 0.5


func _tome_point() -> Vector2:
	var furniture := _view.furniture(TOME)
	return _view.to_fx(furniture.tome_global()) if furniture != null else _fx().size * 0.5


func _wait(seconds: float) -> void:
	await _view.get_tree().create_timer(seconds).timeout


# ---------------------------------------------------------------- คัมภีร์

## git init (storyboard "ห้องหลับใหลตื่นขึ้น", ~2.8 วินาที):
##   0.0–0.3  เวลยกมือ ประกายทองพุ่งจากมือไปที่แท่นวางคัมภีร์ที่ว่าง (เล็งตำแหน่งบนจอขณะกล้องยังซูมอยู่)
##   0.3–0.6  ประกายกระทบ วงเวททองกางบนแท่น (อยู่ใต้กล้อง ถูกซูมไปพร้อมห้อง)
##   0.6–1.6  คลื่นแสงแผ่จากแท่นไปทั่วห้อง ของแต่ละชิ้นตื่นเมื่อแสงผ่าน กล้องถอยกลับขนาดจริง
##   1.6–1.9  ลำแสงทองฟาดลงแท่น คัมภีร์ร่วงลงมาในลำแสง
##   1.9      กระทบ: หยุดภาพชั่วครู่ ประกาย ห้องสั่น ชื่อคาถาขึ้น หัวห้องเปลี่ยนเป็นมิติ main
##   1.9–2.7  แสงคัมภีร์กวาดลานเผาภูต แล้วประตูโกลาหลสงบ
## ห้องที่ตื่นอยู่แล้ว (ไม่ใช่ห้องหลับ): วงเวทกางบนแท่น → ลำแสง → คัมภีร์ลงแท่น
func _tome_born(effect: Dictionary) -> void:
	if _view.lane().is_portal_room():
		_tome_through_portal(effect)
		return
	_view.hold_scene(3.0)
	_view.lane().hold_imps(2.8)
	var dormant := _view.begin_wake()
	_view.lane().vel_cast()
	var pedestal := _view.furniture(TOME)
	var u := _u()
	var circle: PixelFx = null
	if dormant:
		var hand := _lane_point(_view.lane().vel_hand())
		_bolt(hand, _view.camera_point(pedestal.top_global()), Color(1.4, 1.2, 0.7), 0.3)
		await _wait(0.3)
		# วงเวทวงเดียว (วงอักขระไม่มีเสาแสงในตัว) — ลำแสงจริงมีครั้งเดียวตอนคัมภีร์ลงมา
		circle = _view.spawn_under_camera("vel_circle", pedestal.top_global() + Vector2(0, 2 * u), u * 0.5)
		if circle != null:
			circle.modulate = Color(1.5, 1.25, 0.7)
		PixelFx.spawn(_fx(), "stage_sparkle", _view.camera_point(pedestal.top_global()), u)
		await _wait(0.3)
		await _wait(_view.wake_room())
	else:
		PixelFx.spawn(_fx(), "banish", _top(TOME) + Vector2(0, 6 * u), u * 0.55, 1.2)
		await _wait(0.35)
	var at := _top(TOME)
	var beam := PixelFx.spawn(_fx(), "fragment_beam", at, u * 0.8)
	if beam != null:
		_view.get_tree().create_timer(0.8).timeout.connect(beam.queue_free)
	pedestal.tome_born()
	await _wait(0.3)
	PixelFx.hit_stop(_view.get_tree(), 0.08)
	PixelFx.spawn(_fx(), "commit_sparkle", at, u * 1.2)
	_view.shake(7.0)
	_view.finish_wake()
	_view.announce(effect)
	# ห้องที่ต้องมีหน้าในคัมภีร์ (needs_tome "pages"): คัมภีร์เปล่ายังรองรับคลื่นไม่ได้ — ภูตยังอยู่ ไม่มีแสงเผา
	if not _view.lane().needs_pages():
		_view.lane().holy_sweep()
	if circle != null and is_instance_valid(circle):
		var fade := circle.create_tween()
		fade.tween_property(circle, "modulate:a", 0.0, 0.5)
		fade.tween_callback(circle.queue_free)


## git init ในห้องประตูมิติ (ด่าน git init) — ช่วงเวลานี้คือการเปิดทางสู่มิติแรก
## (ห้องประตูที่มีคลื่นด้วย: ตอนคัมภีร์ประทับ แสงของมันกวาดลานเผาภูตที่คลานออกจากประตู):
##   0.0–0.3  เวลยกมือ ประกายทองพุ่งจากมือไปที่ประตูวนสีม่วงทางซ้ายของลาน
##   0.3–0.75 ประตูขยายวาบ หยุดภาพชั่วครู่ ม่วงกลายเป็นทองของมิติ main แสงทองส่องพื้นหิน
##   0.75–1.75 แสงจากประตูแผ่เป็นวงไปทั่วห้อง ของแต่ละชิ้นตื่นเมื่อแสงผ่าน กล้องถอยกลับขนาดจริง
##   1.75–2.4 คัมภีร์ลอยโค้งออกจากประตูขึ้นไปลงแท่น (เล็กแล้วขยายเต็มเล่ม) มีแสงไหลตาม
##   2.4      กระทบ: หยุดภาพ ประกาย ห้องสั่น ชื่อคาถาขึ้น หัวห้องเปลี่ยนเป็นมิติ main
##   2.7–     เวลเดินไปหน้าประตู หันหลัง แล้วก้าวจมหายเข้าไปในมิติ main
func _tome_through_portal(effect: Dictionary) -> void:
	var lane := _view.lane()
	var landing := 2.4
	var walk_at := landing + 0.3
	_view.hold_scene(walk_at + lane.walk_duration() + 0.2)
	# คำบรรยายในลานเปลี่ยนตอนคัมภีร์ประทับ ไม่ใช่ตอนเริ่มร่าย · ห้องประตูที่มีคลื่น: ภูตรอแสงคัมภีร์มาเผา
	var burns := lane.has_waves() and not lane.needs_pages()
	lane.hold_imps(landing + (0.5 if burns else 0.0))
	_view.begin_wake()
	var u := _u()
	var gate_global := lane.global_position + lane.gate_point()
	var gate := _view.to_fx(gate_global)
	lane.vel_cast()
	_bolt(_lane_point(lane.vel_hand()), gate, Color(1.4, 1.2, 0.7), 0.3)
	await _wait(0.3)
	PixelFx.hit_stop(_view.get_tree(), 0.07)
	lane.open_gate(0.45)
	_view.shake(5.0)
	await _wait(0.45)
	await _wait(_view.wake_room(gate_global))
	await _tome_flight(gate, _tome_point(), 0.65)
	var pedestal := _view.furniture(TOME)
	pedestal.tome_born(0.0, 0.05)
	pedestal.page_written()
	PixelFx.hit_stop(_view.get_tree(), 0.08)
	PixelFx.spawn(_fx(), "commit_sparkle", _top(TOME), u * 1.2)
	_view.shake(6.0)
	_view.finish_wake()
	_view.announce(effect)
	if burns:
		lane.holy_sweep()
	await _wait(walk_at - landing)
	lane.walk_into_gate()


## คัมภีร์ลอยโค้งจาก a (ประตูมิติ) ไป b (ที่วางบนแท่น): เริ่มเล็ก ขยายเต็มเล่มตอนถึง โยกเล็กน้อย มีแสงไหลตามหลัง
func _tome_flight(a: Vector2, b: Vector2, seconds: float) -> void:
	var texture: Texture2D = load(RoomView.TOME_TEXTURE) if ResourceLoader.exists(RoomView.TOME_TEXTURE) else null
	if texture == null:
		return
	var pedestal := _view.furniture(TOME)
	var full := 26.0 * pedestal.pixel_unit() / float(texture.get_height())
	var tome := Sprite2D.new()
	tome.texture = texture
	tome.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tome.position = a
	tome.scale = Vector2.ONE * full * 0.35
	_fx().add_child(tome)
	var lift := Vector2(lerpf(a.x, b.x, 0.3), minf(a.y, b.y) - 50.0 * _u())
	_stream(a, b, 4, Color("ffe07a"))
	var tw := tome.create_tween()
	tw.tween_method(func(t: float) -> void:
		var e := ease(t, -1.6)
		tome.position = a.lerp(lift, e).lerp(lift.lerp(b, e), e)
		tome.scale = Vector2.ONE * full * lerpf(0.35, 1.0, e)
		tome.rotation = sin(t * PI * 2.0) * 0.18 * (1.0 - t), 0.0, 1.0, seconds)
	await tw.finished
	tome.queue_free()


## git clone: ประตูคลังเวทเปิดเหนือแท่น แล้วคัมภีร์ (พร้อมประวัติทั้งเล่ม) ลอยลงมาประทับ
func _tome_from_vault(effect: Dictionary) -> void:
	_view.hold_scene(3.4)
	_view.lane().hold_imps(3.2)
	if _view.begin_wake():
		# ห้องหลับ: คลังเวทตอบรับคาถา แสงของมันปลุกห้องก่อน แล้วคัมภีร์ค่อยลอยลงมา
		await _wait(_view.wake_room())
	var at := _top(TOME)
	var u := _u()
	var portal := PixelFx.spawn(_fx(), "vault_portal", at + Vector2(0, -70 * u), u * 0.7)
	await _wait(0.45)
	_view.furniture(TOME).tome_born()
	_stream(at + Vector2(0, -95 * u), _tome_point(), 5, Color("ffe07a"))
	await _wait(0.6)
	PixelFx.hit_stop(_view.get_tree(), 0.06)
	PixelFx.spawn(_fx(), "commit_sparkle", at, u * 1.2)
	_view.shake(5.0)
	_view.finish_wake()
	_view.announce(effect)
	_view.lane().holy_sweep()
	await _wait(0.6)
	if is_instance_valid(portal):
		var tw := portal.create_tween()
		tw.tween_property(portal, "scale", Vector2(portal.scale.x, 0.0), 0.25).set_ease(Tween.EASE_IN)
		tw.tween_callback(portal.queue_free)


## git commit: พลังจากแท่นเตรียมพุ่งเป็นลูกไฟทองเข้าคัมภีร์ → หน้าใหม่ถูกจารึก
func _inscribe() -> void:
	var from := _top(ALTAR)
	var to := _tome_point()
	var u := _u()
	_view.lane().vel_cast()
	_view.furniture(ALTAR).altar_pulse()
	var bolt := PixelFx.spawn(_fx(), "spell_bolt", from, u * 0.6)
	if bolt != null:
		bolt.rotation = (to - from).angle()
		var tw := bolt.create_tween()
		tw.tween_property(bolt, "position", to, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(bolt.queue_free)
	await _wait(0.28)
	PixelFx.hit_stop(_view.get_tree(), 0.06)
	_view.furniture(TOME).page_written()
	PixelFx.spawn(_fx(), "commit_sparkle", to + Vector2(0, 10 * u), u)
	_view.shake(4.0)


func _to_altar() -> void:
	await _wait(0.4) # ให้ของบินถึงแท่นก่อน
	_view.furniture(ALTAR).altar_pulse()


func _from_altar() -> void:
	PixelFx.spawn(_fx(), "imp_poof", _top(ALTAR), _u() * 0.6)


# ---------------------------------------------------------------- ฟื้นคืน / ย้อนกาล

## git restore: ควันคำสาปสีม่วงลอยหลุดออกจากของแต่ละชิ้น แล้วประกายเขียวแห่งการฟื้นคืน
func _curse_lifted(detail: String) -> void:
	var u := _u()
	for path in detail.split(", ", false):
		var at := _view.row_point(path)
		if at == Vector2.INF:
			at = _top(DESK)
		var smoke := PixelFx.spawn(_fx(), "imp_poof", at + Vector2(0, 8 * u), u * 0.7)
		if smoke != null:
			var tw := smoke.create_tween()
			tw.tween_property(smoke, "position:y", at.y - 30 * u, 0.9).set_ease(Tween.EASE_OUT)
		var heal := PixelFx.spawn(_fx(), "stage_sparkle", at + Vector2(0, 12 * u), u * 0.8)
		if heal != null:
			heal.modulate = Color(0.7, 1.4, 0.8)
		await _wait(0.12)


## git reset: หน้าปัดนาฬิกาเวทลอยกลางห้อง เข็มหมุนย้อน แสงสีฟ้ากวาดจากขวาไปซ้าย
func _rewind() -> void:
	_view.lane().vel_cast()
	var clock := ClockFace.new()
	var rect := _view.zone_rect(DESK).merge(_view.zone_rect(TOME))
	clock.position = rect.position
	clock.size = rect.size
	_fx().add_child(clock)
	var tw := clock.create_tween()
	tw.tween_property(clock, "progress", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(clock.queue_free)
	var sweep := LightSweep.new()
	sweep.color = Color("a8c8ff")
	sweep.position = rect.position
	sweep.size = rect.size
	sweep.progress = 1.0
	_fx().add_child(sweep)
	var back := sweep.create_tween()
	back.tween_property(sweep, "progress", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	back.tween_callback(sweep.queue_free)
	_view.shake(3.0)


# ---------------------------------------------------------------- มิติ

## git switch: แสงสีของมิติปลายทางกวาดทั้งห้อง เวลหายวับแล้วปรากฏในอีกมิติ
func _dimension_step(branch: String) -> void:
	var sweep := LightSweep.new()
	sweep.color = RoomView.dimension_color(branch)
	var rect := _view.zone_rect(DESK).merge(_view.zone_rect(TOME))
	sweep.position = rect.position
	sweep.size = rect.size
	_fx().add_child(sweep)
	var tw := sweep.create_tween()
	tw.tween_property(sweep, "progress", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(sweep.queue_free)
	_view.lane().vel_blink()


## git merge: พลังสองสาย (ทองจากมิติหลัก ฟ้าจากอีกมิติ) พุ่งเข้าหากันเหนือคัมภีร์ → หลอมรวมระเบิดแสง
func _merge() -> void:
	var to := _tome_point()
	var u := _u()
	_view.lane().vel_cast()
	_bolt(_top(DESK) + Vector2(0, -30 * u), to, Color(1.3, 1.1, 0.6), 0.4)
	_bolt(_lane_point(_view.lane().rift_point("experiment")), to, Color(0.7, 1.0, 1.5), 0.4)
	await _wait(0.4)
	PixelFx.hit_stop(_view.get_tree(), 0.08)
	PixelFx.spawn(_fx(), "gate_open", to, u * 0.6)
	_view.furniture(TOME).page_written()
	_view.shake(6.0)


## การปะทะ (conflict): ไฟจากผ้าปูกับน้ำแข็งจากคัมภีร์ชนกันกลางแท่นเตรียม
func _clash() -> void:
	var at := _top(ALTAR) + Vector2(0, -16 * _u())
	_bolt(_top(DESK) + Vector2(0, -20 * _u()), at, Color(1.6, 0.7, 0.4), 0.3)
	_bolt(_tome_point(), at, Color(0.6, 0.9, 1.6), 0.3)
	await _wait(0.3)
	PixelFx.hit_stop(_view.get_tree(), 0.1)
	var boom := PixelFx.spawn(_fx(), "chaos_wave", at, _u() * 0.8)
	if boom != null:
		boom.modulate = Color(1.5, 0.6, 0.6)
	_view.furniture(ALTAR).altar_pulse()
	_view.shake(9.0)


# ---------------------------------------------------------------- คลังเวท

## git push: หน้าคัมภีร์ไหลจากแท่นวางคัมภีร์เข้าประตูคลังเวท แล้วประตูเรืองรับ
func _portal_send() -> void:
	_view.lane().vel_cast()
	var vault := _vault_point()
	_stream(_tome_point(), vault, 6, Color("ffe07a"))
	await _wait(0.7)
	_view.lane().vault_flare()
	_view.shake(3.0)


## git pull: จารึกใหม่ไหลลงจากประตูคลังเวทเข้าสู่คัมภีร์
func _portal_receive() -> void:
	_view.lane().vel_cast()
	_view.lane().vault_flare()
	_stream(_vault_point(), _tome_point(), 6, Color("8ff0ff"))
	await _wait(0.75)
	_view.furniture(TOME).page_written()
	PixelFx.spawn(_fx(), "commit_sparkle", _tome_point(), _u())


## git fetch: ประตูคลังเวทเรืองขึ้น หน้าใหม่ลอยออกจากประตูแล้วค้างรออยู่หน้าประตู (ส่องเห็นแต่ยังไม่รับ)
## ไม่มีอะไรไหลเข้าคัมภีร์ (ไม่เรียก page_written) และไม่แตะผ้าปู — ต่างจาก pull ที่หน้าใหม่ไหลลงคัมภีร์
func _portal_peek() -> void:
	var lane := _view.lane()
	lane.vel_cast()
	lane.vault_flare()
	var gate := _vault_point()
	var u := _u()
	var color: Color = SpellEffectOverlay.COLORS[SpellEffectDetector.Kind.PORTAL_PEEK]
	for i in 3:
		var rest := gate + Vector2((i - 1) * 10.0 * u, -14.0 * u - float(i % 2) * 5.0 * u)
		_hover_page(gate, rest, color, i * 0.12, 1.8)
	await _wait(0.6)
	var glint := PixelFx.spawn(_fx(), "stage_sparkle", gate + Vector2(0, -10 * u), u * 0.6)
	if glint != null:
		glint.modulate = color


## git remote: สายเชื่อมระหว่างคัมภีร์กับคลังเวท — ดู (-v) = สายทองเรือง · ผูก/ย้าย = สายใหม่ต่อเข้า · ลบ = สายดำขาด
func _tether(tokens: PackedStringArray) -> void:
	var verb := tokens[2] if tokens.size() >= 3 else "-v"
	var cut := verb in ["remove", "rm"]
	var line := Tether.new()
	line.from = _tome_point()
	line.to = _vault_point()
	line.color = Color("5a3a7a") if cut else Color("ffd36b")
	line.snap = cut
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx().add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "progress", 1.0, 1.3)
	tw.tween_callback(line.queue_free)
	if cut:
		await _wait(0.55)
		PixelFx.spawn(_fx(), "imp_poof", line.from.lerp(line.to, 0.5), _u() * 0.7)
	elif verb in ["add", "set-url"]:
		await _wait(0.5)
		PixelFx.spawn(_fx(), "stage_sparkle", line.to, _u() * 0.8)


func _vault_point() -> Vector2:
	var lane := _view.lane()
	if lane != null and lane.visible:
		return _lane_point(lane.vault_point())
	return Vector2(_fx().size.x - 40.0, 40.0)


func _lane_point(local: Vector2) -> Vector2:
	return _view.to_fx(_view.lane().global_position + local)


## ลูกพลังพุ่งจาก a ไป b (ย้อมสีได้)
func _bolt(a: Vector2, b: Vector2, tint: Color, seconds: float) -> void:
	var bolt := PixelFx.spawn(_fx(), "spell_bolt", a, _u() * 0.6)
	if bolt == null:
		return
	bolt.modulate = tint
	bolt.rotation = (b - a).angle()
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "position", b, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(bolt.queue_free)


# ---------------------------------------------------------------- คาถาสำรวจ

## git status: ลำแสงตะเกียงกวาดจากซ้ายไปขวาทั่วทั้งสามโซน
func _lantern_sweep() -> void:
	var sweep := LightSweep.new()
	sweep.color = Color("fff3c0")
	var rect := _view.zone_rect(DESK).merge(_view.zone_rect(TOME))
	sweep.position = rect.position
	sweep.size = rect.size
	_fx().add_child(sweep)
	var tw := sweep.create_tween()
	tw.tween_property(sweep, "progress", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(sweep.queue_free)


## git log: หน้าประวัติปลิวออกจากคัมภีร์ทีละหน้า (หนึ่งหน้าต่อหนึ่งการจารึก สูงสุด 7)
func _history_pages(snapshot: GitRepositorySnapshot) -> void:
	var count := clampi(snapshot.commits.size() if snapshot != null else 3, 1, 7)
	var from := _tome_point()
	var u := _u()
	for i in count:
		var to := from + Vector2(randf_range(-90, 40) * u * 0.6, randf_range(-80, -40) * u * 0.6)
		_flutter(from, to, Color("f6ead0"))
		await _wait(0.08)


## git diff: ลำแสงเทียบรอยระหว่างสองโซน มีอักขระ - (แดง) และ + (เขียว) ไหลไปตามลำแสง
##   diff = ผ้าปู ↔ แท่น · diff --staged = แท่น ↔ คัมภีร์ · diff HEAD = ผ้าปู ↔ คัมภีร์
func _compare_beam(tokens: PackedStringArray) -> void:
	var a := DESK
	var b := ALTAR
	if tokens.has("--staged") or tokens.has("--cached"):
		a = ALTAR
		b = TOME
	elif tokens.has("HEAD"):
		a = DESK
		b = TOME
	var beam := CompareBeam.new()
	beam.from = _top(a) + Vector2(0, -20 * _u())
	beam.to = _top(b) + Vector2(0, -20 * _u())
	beam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx().add_child(beam)
	var tw := beam.create_tween()
	tw.tween_property(beam, "progress", 1.0, 1.4)
	tw.tween_callback(beam.queue_free)


# ---------------------------------------------------------------- ตัวช่วย

## กระดาษปลิวจาก a ไป b แล้วจางหาย
func _flutter(a: Vector2, b: Vector2, color: Color) -> void:
	var page := ColorRect.new()
	page.color = color
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size = Vector2(6, 8) * _u()
	page.pivot_offset = page.size * 0.5
	page.position = a
	_fx().add_child(page)
	var tw := page.create_tween()
	tw.tween_method(func(t: float) -> void:
		page.position = a.lerp(b, ease(t, 0.5)) + Vector2(sin(t * 9.0) * 6.0, 0)
		page.rotation = sin(t * 7.0) * 0.6, 0.0, 1.0, 0.9)
	tw.parallel().tween_property(page, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tw.tween_callback(page.queue_free)


## หน้ากระดาษลอยจาก a ไปค้างที่ b (ลอยขึ้นลงเบา ๆ อยู่ hold วินาที) แล้วจางหายตรงนั้น — ไม่ไปไหนต่อ
func _hover_page(a: Vector2, b: Vector2, color: Color, delay: float, hold: float) -> void:
	var page := ColorRect.new()
	page.color = color
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size = Vector2(5, 7) * _u()
	page.pivot_offset = page.size * 0.5
	page.position = a
	page.modulate.a = 0.0
	_fx().add_child(page)
	var bob := 2.0 * _u()
	var tw := page.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(page, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(page, "position", b, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		page.position = b + Vector2(0, sin(t * TAU * 2.0) * bob)
		page.rotation = sin(t * TAU) * 0.15, 0.0, 1.0, hold)
	tw.tween_property(page, "modulate:a", 0.0, 0.4)
	tw.tween_callback(page.queue_free)


## สายของแสง (หน้าคัมภีร์) ไหลจาก a ไป b ทีละชิ้น
func _stream(a: Vector2, b: Vector2, count: int, color: Color) -> void:
	for i in count:
		var page := ColorRect.new()
		page.color = color
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.size = Vector2(5, 7) * _u()
		page.position = a
		_fx().add_child(page)
		var lift := Vector2(randf_range(-30, 30), 0)
		var tw := page.create_tween()
		tw.tween_interval(i * 0.09)
		tw.tween_method(func(t: float) -> void:
			page.position = a.lerp(b, ease(t, -1.6)) + lift * sin(t * PI)
			page.rotation = t * 6.0, 0.0, 1.0, 0.45)
		tw.tween_callback(page.queue_free)


## แสงตะเกียง: แถบแสงพิกเซลแนวตั้งที่กวาดผ่าน (ขอบแข็ง ไม่ไล่สี)
class LightSweep extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var color := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var x := lerpf(-60.0, size.x + 60.0, progress)
		var bands := [[0.0, 26.0, 0.3], [-10.0, 46.0, 0.14], [-24.0, 74.0, 0.07]]
		for band in bands:
			draw_rect(Rect2(x + band[0] - band[1] * 0.5, 0, band[1], size.y), Color(color, band[2]))


## สายเชื่อม: เส้นพิกเซลโค้งจากคัมภีร์ไปคลังเวท ประกายวิ่งตามสาย · snap = ขาดกลางสายแล้วร่วง
class Tether extends Control:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var color := Color.WHITE
	var snap := false
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fade := 1.0 - maxf(0.0, (progress - 0.7) / 0.3)
		var grow := minf(1.0, progress / 0.3)
		var steps := 40
		var broken := snap and progress > 0.42
		for i in int(steps * grow):
			var t := float(i) / steps
			var sag := sin(t * PI) * 26.0 * (1.0 + (progress - 0.42) * 3.0 if broken else 1.0)
			var p := from.lerp(to, t) + Vector2(0, sag)
			if broken and absf(t - 0.5) < 0.06:
				continue
			var bright := absf(t - fmod(progress * 1.5, 1.0)) < 0.06
			var c := Color(color.lightened(0.5) if bright else color, fade)
			draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(3, 3)), c)


## หน้าปัดนาฬิกาเวท: วงจุดพิกเซล 12 ขีด เข็มยาว/สั้นหมุนทวนเข็มสองรอบ แล้วจางหาย
class ClockFace extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fade := minf(1.0, progress / 0.15) * (1.0 - maxf(0.0, (progress - 0.75) / 0.25))
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.36
		var col := Color(Color("a8c8ff"), 0.85 * fade)
		var dim := Color(Color("a8c8ff"), 0.25 * fade)
		draw_circle(c, r, Color(0.05, 0.08, 0.2, 0.45 * fade))
		for i in 72:
			var a := TAU * i / 72.0
			var p := (c + Vector2(cos(a), sin(a)) * r).round()
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), dim)
		for i in 12:
			var a := TAU * i / 12.0
			var p := (c + Vector2(cos(a), sin(a)) * (r - 8.0)).round()
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)
		var turn := -ease(progress, 0.5) * TAU * 2.0
		for hand in [[r * 0.8, 1.0, 4.0], [r * 0.5, 1.0 / 12.0, 6.0]]:
			var a: float = turn * float(hand[1]) - PI * 0.5
			var steps := int(float(hand[0]) / 4.0)
			for k in steps:
				var p := (c + Vector2(cos(a), sin(a)) * k * 4.0).round()
				draw_rect(Rect2(p - Vector2(hand[2], hand[2]) * 0.5, Vector2(hand[2], hand[2])), col)
		draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1, fade))


## ลำแสงเทียบรอย: จุดพิกเซลเรียงเป็นเส้นระหว่างสองจุด มีอักขระ - และ + ไหลสวนกัน
class CompareBeam extends Control:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fade := 1.0 - maxf(0.0, (progress - 0.75) / 0.25)
		var grow := minf(1.0, progress / 0.25)
		var end := from.lerp(to, grow)
		var steps := int(from.distance_to(end) / 6.0)
		for i in steps:
			var p := from.lerp(end, float(i) / maxf(1.0, steps))
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 1, 0.5 * fade))
		var font := ThemeDB.fallback_font
		for i in 4:
			var t := fmod(progress * 1.6 + i * 0.25, 1.0)
			var minus := from.lerp(to, t) + Vector2(0, -10)
			var plus := to.lerp(from, t) + Vector2(0, 14)
			draw_string(font, minus, "−", HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(Color("ff7b7b"), fade))
			draw_string(font, plus, "+", HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(Color("7ee8a8"), fade))
		for point in [from, to]:
			draw_rect(Rect2(point - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1, 0.35 * fade), false, 2.0)
