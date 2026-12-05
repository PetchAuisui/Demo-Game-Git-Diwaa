class_name Level10Dialogue
extends RefCounted

## ด่านที่ 10: รอยแยกมิติ (git branch) — มินิเกม "มิติผี"
## มีมิติผีสองตน (phantom, hollow) ค้างอยู่ในคัมภีร์ และดูดพลังผู้เล่นทุกคลื่น (ทุก 3 การกระทำ)
## ห้องไม่บอกชื่อมิติ (hidden_dimensions) และแผนที่มิติถูกซ่อนทั้งชั้น → ต้องสำรวจเอง (branch)
## มิติ lantern ยังมีงานที่ไม่ถูกหลอมรวม: คาถาปิดมิติ (branch -d) จะไม่ยอมปิดมัน — ต้องเลือกปิดเฉพาะมิติผี
## แล้วเปิดมิติทดลองของตัวเอง

const BASE := [
	{"run": "git config --global user.name \"Vel\""},
	{"run": "git config --global user.email \"vel@magic-tower.local\""},
	{"run": "git init"},
	{"write": "fragment-5.txt", "content": "ความผิดพลาดแก้ไขได้เสมอ\n"},
	{"run": "git add ."},
	{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 5\""},
	{"write": "fragment-6.txt", "content": "หากเจ้ากล้าย้อนกลับไปมอง\n"},
	{"run": "git add ."},
	{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 6\""},
]


## โลกของชั้นนี้: มิติผี hollow (แตกจากหน้าแรก) และ phantom (ชี้หน้าล่าสุด) ถูกหลอมรวมแล้วจึงปิดได้
## มิติ lantern มีหน้าที่ยังไม่ถูกหลอมรวม (ตะเกียงรอศิษย์) — ปิดด้วย -d ไม่ได้
## สร้างกิ่งตามลำดับการจารึก (policy ไม่ยอม branch <ชื่อ> <จุดเริ่ม>) · ไม่แก้ BASE ที่ชั้น 11–12 ใช้
static func _ghost_setup() -> Array:
	return [
		{"run": "git config --global user.name \"Vel\""},
		{"run": "git config --global user.email \"vel@magic-tower.local\""},
		{"run": "git init"},
		{"write": "fragment-5.txt", "content": "ความผิดพลาดแก้ไขได้เสมอ\n"},
		{"run": "git add fragment-5.txt"},
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 5\""},
		{"run": "git branch hollow"},
		{"write": "fragment-6.txt", "content": "หากเจ้ากล้าย้อนกลับไปมอง\n"},
		{"run": "git add fragment-6.txt"},
		{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 6\""},
		{"run": "git branch phantom"},
		{"run": "git switch -c lantern"},
		{"write": "lantern.txt", "content": "จุดตะเกียงรอศิษย์\n"},
		{"run": "git add lantern.txt"},
		{"run": "git commit -m \"จุดตะเกียงรอศิษย์\""},
		{"run": "git switch main"},
	]


static func get_data() -> Dictionary:
	return {
		"level_id": 10,
		"title": "ด่านที่ 10: รอยแยกมิติ",
		"time_limit": 105.0,
		"max_score": 190,
		"commands": ["git branch"],
		"clear_keyword": "git branch ดูมิติทั้งหมด · git branch <ชื่อ> สร้างมิติใหม่ · git branch -d <ชื่อ> ปิดมิติที่ไม่ใช้",

		"intro_sequence": [
			{"speaker": "เวล", "text": "อากาศกลางห้องบิดเป็นรอยแยก… ข้างในเห็นห้องเดียวกันซ้อนอยู่", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "คัมภีร์มีหลายเส้นเวลาได้ เราเรียกว่า 'มิติ' — แต่มีมิติผีค้างอยู่ และพวกมันกำลังดูดพลังของนาย", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "หาให้เจอว่ามีมิติอะไรบ้าง ปิดตัวผีซะ — แต่มิติไหนยังมีงานค้าง อย่าไปปิดมัน แล้วเปิดมิติทดลองของนายเอง", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 1}
		],

		"gameplay": {
			1: {
				"title": "มิติผี",
				"story": "มิติผีดูดพลังทุกคลื่น — สำรวจมิติทั้งหมด ปิดมิติผี แล้วเปิดมิติทดลองชื่อ experiment",
				# ซ่อนแผนที่มิติทั้งชั้น (มันบอกชื่อมิติผีให้ฟรี) — ผู้เล่นต้องสำรวจมิติเอง
				"panels": ["terminal"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["branch", "branch_delete"],
				"setup": _ghost_setup(),
				"room": {"hearts": 3, "wave_every": 3, "phantoms": ["phantom", "hollow"], "hidden_dimensions": true,
					"items": {
						"fragment-5.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 5"},
						"fragment-6.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 6"},
						"fragment-7.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 7"}
					}},
				"objectives": [
					{
						"id": "ghosts",
						"text": "ปิดมิติผีทุกตนที่ดูดพลังห้องนี้ — มิติที่ยังมีงานค้างห้ามปิด",
						"short": "ปิดมิติผีทุกตน (มิติที่มีงานค้างห้ามปิด)",
						"type": "state",
						"check": "branch_absent",
						"branches": ["phantom", "hollow"],
						"world": "รอยแยกผีปิดสนิท แสงตะเกียงในมิติที่เหลือยังส่องอยู่",
						"hints": [
							"ห้องไม่บอกชื่อมิติผี — ต้องรู้ก่อนว่าคัมภีร์มีมิติอะไรบ้าง",
							"คาถาแยกมิติแบบร่ายเฉย ๆ เพื่อดูรายชื่อมิติ แล้วคาถาปิดมิติกับมิติผีทีละตน",
							"git branch เพื่อดูชื่อมิติ แล้ว git branch -d <ชื่อ> กับมิติผีทีละตน (มิติที่มีงานค้างจะปิดไม่ได้)"
						],
						"near_miss": [
							{"pattern": "^git\\s+branch\\s+-d\\s+lantern", "message": "ตะเกียงในมิตินั้นยังส่องแสง มีงานที่ยังไม่ถูกหลอมรวม คาถาปิดมิติจึงไม่ยอม"}
						]
					},
					{
						"id": "open",
						"text": "เปิดมิติทดลองของนายเองชื่อ experiment",
						"short": "เปิดมิติใหม่ชื่อ experiment",
						"type": "state",
						"check": "branch_exists",
						"branch": "experiment",
						"world": "รอยแยกสีฟ้าเปิดออก… และเศษคัมภีร์ชิ้นที่ 7 ที่มิติผีกักไว้ก็หล่นลงมาจารึกตัวเองลงคัมภีร์",
						"hints": [
							"เศษชิ้นที่ 7 รออยู่ในรอยแยกใหม่ที่นายเปิดเอง",
							"คาถาแยกมิติตามด้วยชื่อมิติใหม่",
							"git branch experiment"
						],
						"spawn": [
							{"write": "fragment-7.txt", "content": "เส้นทางมีมากกว่าหนึ่งเสมอ\n"},
							{"run": "git add fragment-7.txt"},
							{"run": "git commit -m \"จารึกเศษคัมภีร์ชิ้นที่ 7\""}
						]
					}
				],
				"success_text": "ได้รับเศษคัมภีร์ชิ้นที่ 7: \"เส้นทางมีมากกว่าหนึ่งเสมอ\""
			}
		},

		"outro_sequence": [
			{"speaker": "มิวรา", "text": "สังเกตนะ การสร้างมิติไม่ได้พานายเข้าไปในนั้น นายยังยืนอยู่ใน main", "mewla_anim": "talk"},
			{"speaker": "เวล", "text": "แล้วจะเข้าไปได้ยังไง?", "emote": "question", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ชั้นหน้าจะได้รู้ — มีบางอย่างรอนายอยู่ในมิตินั้น", "mewla_anim": "success"}
		]
	}
