class_name Level11Dialogue
extends RefCounted

## ด่านที่ 11: ประตูมิติ (git switch) — มินิเกม "ครึ่งกุญแจจันทรา"
## ครึ่งกุญแจจันทราก่อตัวได้เฉพาะในมิติ experiment → ต้องข้ามมิติ (switch) และจารึกมันที่นั่น
## ก่อนคลื่นจะกวาดมันไป จากนั้นกลับ main แล้วเห็นว่ามัน "หายไป" (แต่ละมิติมีโลกของตัวเอง)
## ปิดท้ายด้วยการเปิดและก้าวเข้ามิติใหม่ในคาถาเดียว (switch -c)


static func get_data() -> Dictionary:
	return {
		"level_id": 11,
		"title": "ด่านที่ 11: ประตูมิติ",
		"time_limit": 80.0,
		"max_score": 200,
		"commands": ["git switch"],
		"clear_keyword": "git switch <มิติ> ย้ายไปอีก branch (ไฟล์ที่จารึกแล้วเปลี่ยนตามมิติ ของที่ยังไม่จารึกติดตัวไปด้วย ถ้ามันจะถูกทับ Git จะไม่ยอมย้าย) · git switch -c <ใหม่> สร้างแล้วย้ายทันที",

		"intro_sequence": [
			{"speaker": "มิวรา", "text": "ได้ยินไหม… มีเสียงเรียกจากรอยแยกสีฟ้า มิติ experiment ของนาย", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "ครึ่งกุญแจจันทราก่อตัวได้แค่ในมิตินั้น ข้ามไปเอามันมา แล้วจารึกไว้ก่อนคลื่นจะกวาดไป", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 1}
		],

		"gameplay": {
			1: {
				"title": "ครึ่งกุญแจจันทรา",
				"story": "ครึ่งกุญแจจันทราอยู่ในมิติ experiment เท่านั้น — ข้ามมิติไปจารึกมันไว้",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["switch", "switch_create"],
				"setup": Level10Dialogue.BASE + [
					{"write": "fragment-7.txt", "content": "เส้นทางมีมากกว่าหนึ่งเสมอ\n"},
					{"run": "git add ."},
					{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 7\""},
					{"run": "git branch experiment"}
				],
				"room": {"hearts": 3, "wave_every": 3, "respawn": true,
					"items": {
						"key-moon.txt": {"kind": "key", "name": "ครึ่งกุญแจจันทรา"},
						"fragment-7.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 7"}
					}},
				"objectives": [
					{
						"id": "cross",
						"text": "ก้าวผ่านประตูเข้าสู่มิติ experiment",
						"short": "ข้ามไปมิติ experiment",
						"type": "state",
						"check": "current_branch",
						"branch": "experiment",
						"world": "โลกรอบตัวกระพริบเป็นสีฟ้า… ครึ่งกุญแจจันทราค่อย ๆ ก่อตัวบนผ้าปู",
						"hints": [
							"ครึ่งกุญแจก่อตัวได้แค่ในมิติ experiment ไม่ใช่มิติที่นายยืนอยู่",
							"คาถาประตูมิติ ตามด้วยชื่อมิติที่จะก้าวไป",
							"git switch experiment"
						],
						"spawn": [{"write": "key-moon.txt", "content": "ครึ่งกุญแจจันทรา ☾\n"}]
					},
					{
						"id": "keep_key",
						"text": "จารึกครึ่งกุญแจจันทรา (key-moon.txt) ไว้ในมิติ experiment ก่อนคลื่นจะกวาดไป",
						"short": "จารึกครึ่งกุญแจจันทรา (ในมิติ experiment)",
						"type": "state",
						"check": "committed",
						"paths": ["key-moon.txt"],
						# ต้องจารึกขณะยืนอยู่ในมิติ experiment — ของที่ยังไม่จารึกติดตัวข้ามมิติได้ แต่จารึกที่ main ไม่นับ
						"on_branch": "experiment",
						# ครึ่งกุญแจต้องอยู่จริงในมิตินี้ (ไม่ใช่หายไปกับคลื่น หรือจารึกไว้ที่ main แล้วเดินข้ามมา)
						"content": {"key-moon.txt": {"has": ["ครึ่งกุญแจจันทรา"]}},
						"world": "ครึ่งกุญแจถูกจารึกลงคัมภีร์ของมิติ experiment",
						"hints": [
							"ครึ่งกุญแจยังไร้ตรา คลื่นจะกวาดมันไป — และมันต้องอยู่ในมิติ experiment",
							"คาถาวางขึ้นแท่น แล้วคาถาจารึก ขณะยืนอยู่ในมิติ experiment",
							"git add key-moon.txt แล้ว git commit -m \"ครึ่งกุญแจจันทรา\" (ขณะอยู่ในมิติ experiment)"
						]
					},
					{
						"id": "back",
						"text": "กลับมิติหลัก main แล้วดูว่าเกิดอะไรกับครึ่งกุญแจ",
						"short": "กลับมิติหลัก main",
						"type": "state",
						"check": "current_branch",
						"branch": "main",
						"world": "ครึ่งกุญแจหายไปจากผ้าปู! — ไม่ได้หายจริง มันอยู่ในมิติ experiment แต่ละมิติมีโลกของตัวเอง",
						"hints": [
							"ครึ่งกุญแจถูกจารึกแล้ว — กลับไปดูมิติหลักว่าโลกที่นั่นเป็นอย่างไร",
							"คาถาประตูมิติ ก้าวกลับมิติหลัก",
							"git switch main"
						]
					},
					{
						"id": "new_dimension",
						"text": "ประตูมิติหลบภัยเปิดได้เฉพาะคาถาที่แยกมิติแล้วก้าวผ่านในคราวเดียว — เปิดมิติ trial แล้วก้าวเข้าไปทันที",
						"short": "เปิดและเข้ามิติ trial ในคาถาเดียว",
						"type": "state",
						"check": "current_branch",
						"branch": "trial",
						"spell": "switch",
						"flags": ["-c"],
						"world": "ได้รับเศษคัมภีร์ชิ้นที่ 8: \"จงกล้าลองในโลกคู่ขนาน\"",
						"hints": [
							"ประตูหลบภัยปิดทันทีถ้านายแยกมิติแล้วค่อยก้าวทีหลัง",
							"คาถาเปิดประตูมิติใหม่ — แยกมิติและก้าวเข้าไปในคาถาเดียว",
							"git switch -c trial"
						]
					}
				],
				"success_text": "ได้รับเศษคัมภีร์ชิ้นที่ 8!"
			}
		},

		"outro_sequence": [
			{"speaker": "มิวรา", "text": "เปิดประตูมิติใหม่ = แยกมิติ + ก้าวผ่านประตู ในคาถาเดียว นักเวทขี้เกียจชอบใช้", "mewla_anim": "talk"},
			{"speaker": "เวล", "text": "แต่ครึ่งกุญแจยังติดอยู่ในอีกมิติ… ประตูชั้นบนต้องใช้กุญแจทั้งดวงแน่ ๆ", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "งั้นเราก็ต้องหลอมสองมิติเข้าด้วยกัน", "mewla_anim": "success"}
		]
	}
