class_name Level15Dialogue
extends RefCounted

## ด่านที่ 15: ประตูสู่คลังเวทกลาง (git push) — มินิเกม "ประตูที่ต้องการคัมภีร์ของนาย"
## ยอดหอคอยมีประตูเวทเชื่อมไปคลังเวทกลาง มันดูดพลังจากผู้ที่ยังไม่ส่งคัมภีร์ของตนเข้าคลัง (sync_required)
## ขั้นที่ 1: คัมภีร์ยังไม่มีสายเชื่อม — ส่งครั้งแรกจะถูกปฏิเสธ ให้ผู้เล่นอ่านคำตอบของวงร่ายเวทเอง
##            แล้วผูกสาย origin และส่งพร้อมผูกเส้นทาง (ตัดสินจากสถานะ: main ผูกกับ origin/main และตรงกัน)
## ขั้นที่ 2: เศษชิ้นที่ 12 ปลิวออกจากประตู (ยังไม่จารึก) — จารึกก่อนคลื่นกวาด แล้วส่งเข้าคลัง
##            ตัดสินจากสถานะ ไม่บังคับรูปคาถาส่ง (ระบุปลายทาง หรือส่งเฉย ๆ เพราะผูกเส้นทางไว้แล้ว)

const URL := "https://magic-vault.com/user/apprentice-tome.git"
const REMOTE := {"name": "apprentice-tome", "description": "คัมภีร์ของเวล ศิษย์ของปรมาจารย์"}


## สภาพหลังขั้นที่ 1: คัมภีร์ผูก origin และส่งเข้าคลังพร้อมผูกเส้นทางแล้ว
static func _sent_tome() -> Array:
	return Level13Dialogue.IDENTITY + [
		{"run": "git init"},
		{"write": "fragment-10.txt", "content": "ความรู้ที่ไม่ถูกแบ่งปัน\n"},
		{"run": "git add ."},
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 10\""},
		{"write": "fragment-11.txt", "content": "ย่อมดับไปพร้อมผู้ครอบครอง\n"},
		{"run": "git add ."},
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 11\""},
		{"run": "git remote add origin " + URL},
		{"run": "git push -u origin main"},
	]


static func get_data() -> Dictionary:
	return {
		"level_id": 15,
		"title": "ด่านที่ 15: ประตูสู่คลังเวทกลาง",
		"time_limit": 110.0,
		"max_score": 240,
		"commands": ["git push"],
		"clear_keyword": "git remote add origin <url> ผูกสายเชื่อม · git push -u origin main ส่งครั้งแรกพร้อมผูกเส้นทาง · git push origin main ส่งระบุปลายทาง (หรือ git push เมื่อผูกแล้ว)",

		"intro_sequence": [
			{"speaker": "เวล", "text": "ยอดหอคอยแล้ว… ประตูเวทวงกลมหมุนอยู่กลางอากาศ แต่มันดูดพลังฉันอยู่!", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ประตูนี้เปิดให้เฉพาะผู้ที่ส่งคัมภีร์ของตนเข้าคลังแล้ว ที่อยู่ในคลังของนายเตรียมไว้แล้ว: " + URL, "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "ส่งคัมภีร์ของนายผ่านประตูไปให้ได้ — เร็วเข้า ก่อนพลังจะหมด", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 1}
		],

		"part2_intro_sequence": [
			{"speaker": "เวล", "text": "ประตูเปิดแล้ว… มีกระดาษแผ่นหนึ่งปลิวออกมาตกบนผ้าปู!", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ประตูยังหมุนอยู่ มันอยากได้หน้าใหม่นั้นด้วย — จารึกก่อนคลื่นจะกวาดไป แล้วค่อยส่ง", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "คราวนี้เอ่ยชื่อสายเชื่อมและมิติปลายทางให้ชัด ไม่ต้องผูกเส้นทางซ้ำ เพราะผูกไว้แล้ว", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 2}
		],

		"gameplay": {
			1: {
				"title": "ประตูสู่คลังเวทกลาง",
				"story": "ประตูดูดพลังผู้ที่ยังไม่ส่งคัมภีร์เข้าคลัง — คลังของนายรออยู่ที่ " + URL,
				"panels": ["terminal", "graph"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["remote_add", "push"],
				"remote": REMOTE,
				"setup": Level13Dialogue.IDENTITY + [
					{"run": "git init"},
					{"write": "fragment-10.txt", "content": "ความรู้ที่ไม่ถูกแบ่งปัน\n"},
					{"run": "git add ."},
					{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 10\""},
					{"write": "fragment-11.txt", "content": "ย่อมดับไปพร้อมผู้ครอบครอง\n"},
					{"run": "git add ."},
					{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 11\""}
				],
				"room": {"hearts": 3, "wave_every": 3, "sync_required": true,
					"items": {
						"fragment-10.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 10"},
						"fragment-11.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 11"}
					}},
				"objectives": [
					{
						"id": "send",
						"text": "ส่งคัมภีร์เข้าคลังเป็นครั้งแรก พร้อมผูก main เข้ากับ origin/main",
						"short": "ส่งคัมภีร์เข้าคลังครั้งแรก (ผูกเส้นทาง)",
						"type": "state",
						"check": "in_sync",
						"upstream": "origin/main",
						"world": "เศษคัมภีร์ทั้งหมดบินวนเป็นเกลียวแล้วพุ่งเข้าประตูเวท… ประตูหยุดหมุนและเปิดออก",
						"hints": [
							"ประตูยังไม่รู้จักคัมภีร์ของนาย — อ่านคำตอบของวงร่ายเวทเมื่อส่งไม่ได้",
							"คาถาผูกสายเชื่อม แล้วคาถาส่งผ่านประตูแบบผูกเส้นทาง",
							"git remote add origin " + URL + " แล้ว git push -u origin main"
						]
					}
				],
				"success_text": "ประตูสู่คลังเวทกลางเปิดแล้ว!"
			},
			2: {
				"title": "ส่งระบุปลายทาง",
				"story": "เศษคัมภีร์ชิ้นที่ 12 ปลิวออกมาจากประตูและยังไม่ถูกจารึก — จารึกมันก่อนคลื่นกวาด แล้วส่งเข้าคลังผ่านสายเชื่อมที่ผูกไว้",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาใหม่: ส่งระบุปลายทาง (git push origin main)
				"teaches": ["push_named"],
				"remote": REMOTE,
				"setup": _sent_tome() + [
					{"write": "fragment-12.txt", "content": "ข้ารอเจ้าอยู่ที่คลังเวทกลาง\n"}
				],
				"room": {"hearts": 3, "wave_every": 3, "sync_required": true, "respawn": true,
					"items": {
						"fragment-10.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 10"},
						"fragment-11.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 11"},
						"fragment-12.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 12"}
					}},
				"objectives": [
					{
						"id": "inscribe",
						"text": "จารึกเศษคัมภีร์ชิ้นที่ 12 (fragment-12.txt) ที่ปลิวออกมาจากประตู ก่อนคลื่นจะกวาดไป",
						"short": "จารึกเศษชิ้นที่ 12",
						"type": "state",
						"check": "committed",
						"paths": ["fragment-12.txt"],
						# เศษที่คลื่นกวาดหายไปแล้วไม่นับว่าจารึก — ต้องมีถ้อยคำของมันอยู่จริงในห้อง
						"content": {"fragment-12.txt": {"has": ["ข้ารอเจ้าอยู่ที่คลังเวทกลาง"]}},
						"world": "เศษคัมภีร์ชิ้นที่ 12 ประทับลงคัมภีร์ของนาย — ประตูหมุนเร็วขึ้น มันรอหน้าใหม่นี้อยู่",
						"hints": [
							"เศษชิ้นที่ 12 ยังไร้ตราอยู่บนผ้าปู คลื่นลูกหน้าจะทำให้มันสลาย",
							"คาถาวางขึ้นแท่น แล้วคาถาจารึก",
							"git add fragment-12.txt แล้ว git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 12\""
						]
					},
					{
						"id": "send",
						"text": "ส่งการจารึกใหม่เข้าคลังผ่านสายเชื่อม origin ไปยังมิติ main",
						"short": "ส่งหน้าใหม่เข้าคลัง (origin main)",
						"type": "state",
						"check": "in_sync",
						"upstream": "origin/main",
						"world": "เศษคัมภีร์ชิ้นที่ 12 พุ่งตรงเข้าประตูตามเส้นทางที่ผูกไว้",
						"hints": [
							"คลังยังไม่ได้รับหน้าที่นายเพิ่งจารึก — ประตูดูดพลังกลับทุกคลื่น",
							"คาถาส่งระบุปลายทาง เอ่ยชื่อสายเชื่อมและมิติ (ไม่ต้องผูกเส้นทางซ้ำ)",
							"git push origin main (หรือ git push เพราะผูกเส้นทางไว้แล้ว)"
						]
					}
				],
				"success_text": "ได้รับเศษคัมภีร์ชิ้นที่ 12: \"ข้ารอเจ้าอยู่ที่คลังเวทกลาง\""
			}
		},

		"outro_sequence": [
			{"speaker": "เวล", "text": "\"ข้ารอเจ้าอยู่ที่คลังเวทกลาง\"… อาจารย์อยู่ที่นั่น!", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ฉันไปได้แค่ตรงนี้ หลังประตูคือคลังเวทกลาง ผู้พิทักษ์จะดูแลนายต่อ", "mewla_anim": "talk"},
			{"speaker": "เวล", "text": "มิวรา… ขอบคุณนะ", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "อย่าลืมกินข้าวด้วยล่ะ ศิษย์ฝึกหัด", "mewla_anim": "success"}
		]
	}
