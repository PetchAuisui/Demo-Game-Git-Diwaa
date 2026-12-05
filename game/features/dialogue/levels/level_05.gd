class_name Level05Dialogue
extends RefCounted

## ด่านที่ 5: การจารึกครั้งแรก (git commit) — มินิเกม "พายุโกลาหล"
## ไม่มีโล่อีกแล้ว (safe = committed): ของบนแท่นเตรียมก็สลายได้ มีแค่การจารึกที่ปลอดภัย
## ช่วงที่ 1: คลื่นมาทุก 2 การกระทำ ต้องจารึกเศษชิ้นที่ 1 ให้ทัน
## ช่วงที่ 2: เศษชิ้นที่ 2 ซ่อนอยู่ในไฟล์ที่จารึกแล้ว และม้วนคำสาปร่วงลงมา
##            git commit -a เก็บเฉพาะไฟล์ที่คัมภีร์รู้จัก จึงไม่ลากม้วนคำสาป (ไร้ตรา) ไปด้วย — เป็นคาถาที่ใช่ที่สุด
## ช่วงที่ 3: ลืมตราผนึกของเศษชิ้นที่ 2 → เติมลงหน้าล่าสุด (commit --amend) ห้ามเพิ่มหน้า (max_commits 3)
## ช่วงที่ 4: ม้วนพิธีต้องการคำจารึกเต็มหน้า → เปิดหน้าจารึก (commit ไม่มี -m) ต่อจากหน้าที่แก้แล้ว

const ALTAR_READY := [
	{"run": "git config --global user.name \"Vel\""},
	{"run": "git config --global user.email \"vel@magic-tower.local\""},
	{"run": "git init"},
	{"write": "miura-note.txt", "content": "อย่าลืมให้อาหารแมว\n"},
	{"run": "git add ."},
	{"run": "git commit -m \"บันทึกของมิวรา\""},
	{"write": "fragment-1a.txt", "content": "ศิษย์\n"},
	{"write": "fragment-1b.txt", "content": "ของ\n"},
	{"write": "fragment-1c.txt", "content": "ข้า…\n"},
	{"run": "git add ."},
]

## สภาพหลังขั้นที่ 2: จารึกเศษชิ้นที่ 1 และชิ้นที่ 2 แล้ว (คัมภีร์มี 3 หน้า)
static func _second_fragment_done() -> Array:
	return ALTAR_READY + [
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 1\""},
		{"write": "fragment-1c.txt", "content": "ข้า…\nความรู้ที่ไม่ถูกจารึก\n"},
		{"run": "git commit -am \"จารึกเศษคัมภีร์ชิ้นที่ 2\""},
	]


## สภาพหลังขั้นที่ 3: เศษชิ้นที่ 2 ถูกจารึกพร้อมตราผนึกในหน้าเดียว (คัมภีร์ยังมี 3 หน้า)
## ไม่ใช้ amend ใน setup: จารึกชิ้นที่ 2 พร้อมตราในคาถาเดียว ให้ผลเหมือนหลังแก้หน้าล่าสุด
static func _sealed_second() -> Array:
	return ALTAR_READY + [
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 1\""},
		{"write": "fragment-1c.txt", "content": "ข้า…\nความรู้ที่ไม่ถูกจารึก\n"},
		{"write": "fragment-2-seal.txt", "content": "ตราผนึกเศษชิ้นที่ 2 ✶\n"},
		{"run": "git add fragment-2-seal.txt"},
		{"run": "git commit -am \"จารึกเศษคัมภีร์ชิ้นที่ 2\""},
	]


const ITEMS := {
	"fragment-1a.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนแรก"},
	"fragment-1b.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนกลาง"},
	"fragment-1c.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนท้าย"},
	"miura-note.txt": {"kind": "note", "name": "บันทึกมิวรา"},
	"curse.txt": {"kind": "curse", "name": "ม้วนคำสาป"},
}


static func get_data() -> Dictionary:
	return {
		"level_id": 5,
		"title": "ด่านที่ 5: การจารึกครั้งแรก",
		"time_limit": 115.0,
		"max_score": 140,
		"commands": ["git commit"],
		"clear_keyword": "git commit -m บันทึกของบน stage อย่างถาวร · git commit -am จารึกไฟล์ที่คัมภีร์รู้จักแล้วทันที · git commit (ไม่มี -m) เปิด editor เขียนคำจารึกยาว · git commit --amend แก้การจารึกล่าสุด",

		"intro_sequence": [
			{"speaker": "มิวรา", "text": "โล่ของฉันแตกแล้ว! คลื่นจะมาถี่ขึ้น และครั้งนี้มันกวาดแท่นเตรียมด้วย", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "จารึกเศษคัมภีร์ลงคัมภีร์ซะ — ของที่จารึกแล้วเท่านั้นที่คลื่นแตะไม่ได้", "mewla_anim": "talk"},
			{"type": "open_gameplay", "step": 1}
		],

		"part2_intro_sequence": [
			{"speaker": "เวล", "text": "เดี๋ยวนะ… มีอักขระใหม่ปรากฏต่อท้าย fragment-1c! แล้วม้วนคำสาปก็ร่วงลงมาอีกแล้ว", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "เศษชิ้นที่ 2 ซ่อนอยู่ในชิ้นแรก! คัมภีร์รู้จักแผ่นนั้นอยู่แล้ว มีคาถาที่จารึกได้ทันทีโดยไม่แตะของไร้ตราอย่างม้วนคำสาป", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 2}
		],

		"part3_intro_sequence": [
			{"speaker": "เวล", "text": "แย่แล้ว! ตอนจารึกเศษชิ้นที่ 2 ฉันลืมตราผนึกของมันไว้บนผ้าปู", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "คัมภีร์ชั้นนี้รับได้แค่สามหน้า ถ้าจารึกหน้าใหม่มันจะดูดพลังนาย", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "วางตราขึ้นแท่น แล้วแก้หน้าล่าสุดแทนการเพิ่มหน้าใหม่ — แก้ได้เฉพาะหน้าที่ยังไม่ส่งออกไปไหนนะ", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 3}
		],

		"part4_intro_sequence": [
			{"speaker": "เวล", "text": "ม้วนกระดาษสีทองลอยขึ้นแท่นเอง… มันเขียนว่า \"จงบอกข้าว่าเจ้าจารึกอะไร และเพราะเหตุใด\"", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ม้วนพิธีไม่รับคำจารึกบรรทัดเดียวหรอก ร่ายคาถาจารึกโดยไม่บอกคำจารึกสิ คัมภีร์จะเปิดหน้าให้เขียนเอง", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "บรรทัดแรกคือหัวเรื่องสั้น ๆ เว้นหนึ่งบรรทัด แล้วค่อยเล่ารายละเอียด — นักจารึกตัวจริงเขียนแบบนี้", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 4}
		],

		"gameplay": {
			1: {
				"title": "พายุโกลาหล",
				"story": "ไม่มีโล่แล้ว คลื่นจะกวาดทั้งผ้าปูและแท่นเตรียม จารึกเศษคัมภีร์ชิ้นที่ 1 ให้ทัน",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["commit"],
				"setup": ALTAR_READY,
				"room": {"hearts": 3, "wave_every": 2, "respawn": true, "items": ITEMS},
				"objectives": [
					{
						"id": "inscribe",
						"text": "จารึกทั้งสามส่วนที่อยู่บนแท่นลงคัมภีร์ พร้อมคำจารึก ก่อนคลื่นจะกวาดแท่น",
						"short": "จารึกเศษชิ้นที่ 1 ทั้งสามส่วนลงคัมภีร์",
						"type": "state",
						"check": "committed",
						"paths": ["fragment-1a.txt", "fragment-1b.txt", "fragment-1c.txt"],
						"count": 2,
						"spell": "commit",
						"world": "แสงสีทองจารึกลงบนหน้ากระดาษ คลื่นผ่านไปโดยไม่แตะเศษคัมภีร์ได้อีก",
						"hints": [
							"ของบนแท่นไม่ปลอดภัยอีกแล้ว — มีแค่ของที่จารึกลงคัมภีร์ที่คลื่นแตะไม่ได้",
							"คาถาจารึก พร้อมคำจารึกในเครื่องหมายคำพูด",
							"git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 1\""
						],
						"near_miss": [
							{"pattern": "^git\\s+commit\\s+-m\\s*$", "message": "ต้องมีคำจารึกต่อท้าย -m ในเครื่องหมายคำพูด"},
							{"pattern": "^git\\s+comit", "message": "สะกดว่า commit (m สองตัว)"}
						]
					}
				],
				"success_text": "เศษคัมภีร์ชิ้นที่ 1 ปลอดภัยในคัมภีร์แล้ว!"
			},
			2: {
				"title": "เศษที่ซ่อนอยู่",
				"story": "fragment-1c เผยอักขระใหม่ และม้วนคำสาปร่วงลงบนผ้าปู — จารึกการแก้ไขโดยไม่ลากคำสาปเข้าคัมภีร์",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["commit_all"],
				"setup": ALTAR_READY + [
					{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 1\""},
					{"write": "fragment-1c.txt", "content": "ข้า…\nความรู้ที่ไม่ถูกจารึก\n"},
					{"write": "curse.txt", "content": "[ม้วนคำสาป] ผู้ใดจารึกม้วนนี้ คัมภีร์จะเป็นของโกลาหล\n"}
				],
				"room": {"hearts": 3, "wave_every": 2, "respawn": true, "items": ITEMS},
				"objectives": [
					{
						"id": "skip_altar",
						"text": "ส่วนท้าย (fragment-1c.txt) มีอักขระใหม่ — จารึกมันในคาถาเดียวโดยไม่ต้องวางขึ้นแท่น และไม่ให้ม้วนคำสาปเข้าคัมภีร์",
						"short": "จารึกส่วนท้ายที่ถูกแก้ (ไม่เอาม้วนคำสาป)",
						"type": "state",
						"check": "committed",
						"paths": ["fragment-1c.txt"],
						"exclude": ["curse.txt"],
						"count": 3,
						"spell": "commit",
						"flags": ["-a", "-am"],
						"world": "หน้าที่สองของคัมภีร์เรืองแสง — ได้รับเศษคัมภีร์ชิ้นที่ 2: \"ความรู้ที่ไม่ถูกจารึก\"",
						"hints": [
							"คัมภีร์รู้จักส่วนท้ายอยู่แล้ว แต่ไม่เคยรู้จักม้วนคำสาป",
							"คาถาจารึกข้ามแท่น — จารึกแผ่นที่คัมภีร์รู้จักทันทีโดยไม่แตะของไร้ตรา",
							"git commit -am \"จารึกเศษคัมภีร์ชิ้นที่ 2\""
						]
					}
				],
				"success_text": "สองชิ้นในคราวเดียว!"
			},
			3: {
				"title": "ตราผนึกที่ลืม",
				"story": "นายจารึกเศษชิ้นที่ 2 ไปแล้ว แต่ลืมตราผนึกของมัน — คัมภีร์ชั้นนี้รับการจารึกได้แค่ 3 หน้า ต้องเติมตราลงหน้าล่าสุด ห้ามเพิ่มหน้าใหม่",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาใหม่: แก้การจารึกครั้งล่าสุด (git commit --amend)
				"teaches": ["amend"],
				"setup": _second_fragment_done() + [
					{"write": "fragment-2-seal.txt", "content": "ตราผนึกเศษชิ้นที่ 2 ✶\n"}
				],
				"room": {"hearts": 3, "wave_every": 2, "respawn": true, "max_commits": 3,
					"items": {
						"fragment-1a.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนแรก"},
						"fragment-1b.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนกลาง"},
						"fragment-1c.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนท้าย"},
						"miura-note.txt": {"kind": "note", "name": "บันทึกมิวรา"},
						"fragment-2-seal.txt": {"kind": "fragment", "name": "ตราผนึกเศษชิ้นที่ 2"}
					}},
				"objectives": [
					{
						"id": "amend",
						"text": "วางตราผนึก (fragment-2-seal.txt) ขึ้นแท่น แล้วเติมมันลงในการจารึกครั้งล่าสุด — คัมภีร์ต้องยังมี 3 หน้าเท่าเดิม",
						"short": "เติมตราผนึกลงหน้าล่าสุด (ไม่เพิ่มหน้าใหม่)",
						"type": "state",
						"check": "committed",
						"paths": ["fragment-2-seal.txt"],
						# ตราที่คลื่นกวาดหายไปแล้วไม่นับว่าเติมลงหน้า — ต้องมีตราอยู่จริงในห้อง
						"content": {"fragment-2-seal.txt": {"has": ["ตราผนึก"]}},
						"count": 3,
						"max_count": 3,
						"spell": "commit",
						"flags": ["--amend"],
						"world": "หน้าล่าสุดของคัมภีร์เรืองแสงใหม่ ตราผนึกประทับลงข้างเศษชิ้นที่ 2 โดยไม่มีหน้าเกินมา",
						"hints": [
							"คัมภีร์รับได้แค่สามหน้า และตราผนึกเป็นของหน้าล่าสุดอยู่แล้ว",
							"คาถาวางขึ้นแท่น แล้วคาถาแก้หน้าล่าสุด (หน้าจารึกจะเปิดพร้อมคำจารึกเดิม)",
							"git add fragment-2-seal.txt แล้ว git commit --amend (กด Ctrl+Enter ได้เลย) หรือ git commit --amend --no-edit"
						],
						"near_miss": [
							{"pattern": "^git\\s+commit(?!.*--amend)", "message": "จารึกหน้าใหม่จะทำให้คัมภีร์เกินกำลัง — ใช้คาถาแก้หน้าล่าสุดแทน"}
						]
					}
				],
				"success_text": "เศษคัมภีร์ชิ้นที่ 2 ครบพร้อมตราผนึกในหน้าเดียว!"
			},
			4: {
				"title": "ม้วนพิธีแห่งการจารึก",
				"story": "ม้วนพิธีขึ้นแท่นมาเอง มันยอมถูกจารึกด้วยคำจารึกแบบเต็ม (หัวเรื่อง + รายละเอียดหลายบรรทัด) เท่านั้น — คำจารึกบรรทัดเดียวไม่พอ",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาใหม่: git commit ไม่มี -m → เปิดหน้าจารึก (editor)
				"teaches": ["commit_editor"],
				"setup": _sealed_second() + [
					{"write": "ritual.txt", "content": "ม้วนพิธีแห่งการจารึก\nผู้จารึกต้องบอกว่าจารึกอะไร และเพราะเหตุใด\n"},
					{"run": "git add ritual.txt"}
				],
				"room": {"hearts": 3, "wave_every": 2, "respawn": true,
					"items": {
						"fragment-1a.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนแรก"},
						"fragment-1b.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนกลาง"},
						"fragment-1c.txt": {"kind": "fragment", "name": "เศษชิ้นที่ 1 · ส่วนท้าย"},
						"fragment-2-seal.txt": {"kind": "fragment", "name": "ตราผนึกเศษชิ้นที่ 2"},
						"miura-note.txt": {"kind": "note", "name": "บันทึกมิวรา"},
						"ritual.txt": {"kind": "fragment", "name": "ม้วนพิธีแห่งการจารึก"}
					}},
				"objectives": [
					{
						"id": "full_inscription",
						"text": "จารึกม้วนพิธี (ritual.txt) ที่อยู่บนแท่น โดยเปิดหน้าจารึกของคัมภีร์ แล้วเขียนหัวเรื่อง เว้นบรรทัด และรายละเอียด",
						"short": "จารึกม้วนพิธีผ่านหน้าจารึก (ไม่ใช่คำจารึกบรรทัดเดียว)",
						"type": "state",
						"check": "committed",
						"paths": ["ritual.txt"],
						"count": 4,
						"spell": "commit",
						"without_flags": ["-m*", "-am"],
						"world": "ม้วนพิธีอ่านคำจารึกของนายทั้งหน้า แล้วหลอมเข้าคัมภีร์อย่างพึงพอใจ",
						"hints": [
							"ม้วนพิธีอยากรู้ว่าจารึกอะไร และเพราะเหตุใด — บรรทัดเดียวเล่าไม่หมด",
							"คาถาเปิดหน้าจารึก: ร่ายคาถาจารึกโดยไม่บอกคำจารึก แล้วเขียนในหน้าที่เปิดขึ้นมา",
							"git commit (ไม่ใส่ -m) แล้วเขียนบรรทัดแรกเป็นหัวเรื่อง เว้นหนึ่งบรรทัด เขียนรายละเอียด แล้วกด Ctrl+Enter"
						],
						"near_miss": [
							{"pattern": "^git\\s+commit\\b.*--amend", "message": "ม้วนพิธีต้องการหน้าใหม่ของตัวเอง — แก้หน้าล่าสุดจะทับหน้าของเศษชิ้นที่ 2 (เผลอไปแล้วกด ↺ เริ่มขั้นนี้ใหม่)"},
							{"pattern": "^git\\s+commit\\b.*\\s-a?m(\\s|$)", "message": "ม้วนพิธีปฏิเสธคำจารึกบรรทัดเดียว — ใช้คาถาแก้หน้าล่าสุดเขียนคำจารึกของหน้านั้นใหม่ให้เต็ม (หัวเรื่อง เว้นบรรทัด รายละเอียด)"}
						]
					}
				],
				"success_text": "ม้วนพิธีถูกจารึกพร้อมคำอธิบายเต็มหน้า!"
			}
		},

		"outro_sequence": [
			{"speaker": "มิวรา", "text": "คาถาจารึกข้ามแท่นไม่แตะม้วนคำสาป เพราะคัมภีร์ไม่เคยรู้จักมัน — ฉลาดมาก", "mewla_anim": "success"},
			{"speaker": "เวล", "text": "\"ศิษย์ของข้า… ความรู้ที่ไม่ถูกจารึก\" — นี่มันข้อความของอาจารย์!", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ถ้าอยากรู้ประโยคที่เหลือ ก็ต้องปีนต่อไป", "mewla_anim": "talk"}
		]
	}
