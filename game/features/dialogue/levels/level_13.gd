class_name Level13Dialogue
extends RefCounted

## ด่านที่ 13: คัมภีร์แสงสว่าง (git clone + git remote) — มินิเกม "คัมภีร์จากคลังเวท"
## ชั้นนี้ไม่มีคัมภีร์ของนายเลย คลื่นโกลาหลจึงซัดเข้าใส่ทุกครั้งจนกว่าจะมีคัมภีร์ที่มีหน้ารองรับ (needs_tome "pages")
## คัมภีร์แสงสว่างอยู่ในคลังเวทกลาง (Magic Vault) → clone มาทั้งเล่มพร้อมประวัติ
## (git init ได้แค่คัมภีร์ว่าง คลื่นยังทำร้าย และ clone ทับไม่ได้อีก — ต้องเริ่มขั้นใหม่)
## แล้วตรวจสายเชื่อม (remote -v) — เศษคัมภีร์ชิ้นที่ 10 มากับคัมภีร์ที่คัดลอกมา
## ขั้นที่ 2: ที่อยู่ใหม่ของคลังประกาศไว้บนป้ายคัมภีร์ (README) ไม่ได้บอกในบทพูด

const LIGHT_TOME := {
	"name": "light-tome",
	"description": "คัมภีร์แสงสว่าง — ความรู้ร่วมของจอมเวททุกคน",
	"commits": [
		{"author": "Guardian", "message": "ก่อตั้งคัมภีร์แสงสว่าง", "files": {"README.md": "# คัมภีร์แสงสว่าง\nความรู้ร่วมของจอมเวททุกคนในคลังเวทกลาง\n"}},
		{"author": "Guardian", "message": "ฝากเศษคัมภีร์ชิ้นที่ 10 ไว้ให้ศิษย์ของปรมาจารย์", "files": {"fragment-10.txt": "ความรู้ที่ไม่ถูกแบ่งปัน\n"}},
	],
}
const URL := "https://magic-vault.com/user/light-tome.git"
## ขั้นที่ 2: ที่อยู่เก่าของคลัง (ร้างแล้ว) — ผูกสายได้แต่ไปไม่ถึง ต้อง git remote set-url ไปที่อยู่ใหม่
const OLD_URL := "https://magic-vault.com/user/old-light-tome.git"
const MOVED_TOME := {
	"name": "light-tome",
	"description": "คัมภีร์แสงสว่าง — ความรู้ร่วมของจอมเวททุกคน",
	"retired_url": OLD_URL,
	"commits": [
		{"author": "Guardian", "message": "ก่อตั้งคัมภีร์แสงสว่าง", "files": {"README.md": "# คัมภีร์แสงสว่าง\nความรู้ร่วมของจอมเวททุกคนในคลังเวทกลาง\n" \
				+ "\nประกาศจากผู้พิทักษ์: คลังย้ายไปอยู่ที่ " + URL + "\n"}},
		{"author": "Guardian", "message": "ฝากเศษคัมภีร์ชิ้นที่ 10 ไว้ให้ศิษย์ของปรมาจารย์", "files": {"fragment-10.txt": "ความรู้ที่ไม่ถูกแบ่งปัน\n"}},
	],
}
const IDENTITY := [
	{"run": "git config --global user.name \"Vel\""},
	{"run": "git config --global user.email \"vel@magic-tower.local\""},
]


static func get_data() -> Dictionary:
	return {
		"level_id": 13,
		"title": "ด่านที่ 13: คัมภีร์แสงสว่าง",
		"time_limit": 230.0,
		"max_score": 220,
		"commands": ["git clone", "git remote"],
		"clear_keyword": "git clone <url> คัดลอกคัมภีร์ทั้งเล่มพร้อมประวัติ · git remote -v ดูสายเชื่อม · git remote set-url เปลี่ยนที่อยู่ · git remote remove ตัดสายทิ้ง",

		"intro_sequence": [
			{"speaker": "เวล", "text": "ชั้นนี้ว่างเปล่า ไม่มีคัมภีร์… แต่มองเห็นโดมแก้วของคลังเวทกลางอยู่ไกลลิบ", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ไม่มีคัมภีร์ก็ไม่มีอะไรรองรับคลื่นโกลาหล — แต่ผู้พิทักษ์คลังทิ้งคัมภีร์แสงสว่างไว้ให้นาย", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "มันอยู่ที่ " + URL + " — คัดลอกมาทั้งเล่มเลย ไม่ต้องเดินไปถึงที่นั่น", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 1}
		],

		"part2_intro_sequence": [
			{"speaker": "เวล", "text": "พลังรั่วออกจากคัมภีร์ทุกคลื่นเลย… มีอะไรเกาะอยู่บนสายเชื่อม!", "mewla_anim": "idle"},
			{"speaker": "มิวรา", "text": "ผู้พิทักษ์ฝากข่าวมาว่าคลังย้ายที่ไปแล้ว แต่ origin ของนายยังชี้ที่อยู่เก่า", "mewla_anim": "talk"},
			{"speaker": "มิวรา", "text": "แล้วยังมีสายเชื่อมเงาที่โกลาหลผูกไว้อีก — ย้ายปลายสายไปที่อยู่ใหม่ แล้วตัดสายเงาทิ้งซะ", "mewla_anim": "success"},
			{"type": "open_gameplay", "step": 2}
		],

		"gameplay": {
			1: {
				"title": "คัมภีร์จากคลังเวท",
				"story": "ชั้นนี้ไม่มีคัมภีร์รองรับคลื่น — คัดลอกคัมภีร์แสงสว่างจากคลังเวทกลาง: " + URL,
				# ซ่อนแผนที่มิติและปุ่มคลังเวทจนกว่าจะคัดลอกคัมภีร์ (ปุ่มคลังอยู่บนหัวแผนที่มิติ)
				"panels": ["terminal"],
				# ม้วนคาถาที่แจกตอนเริ่มขั้นนี้ (SpellCatalog)
				"teaches": ["clone", "remote"],
				"setup": IDENTITY,
				"remote": LIGHT_TOME,
				# คัมภีร์ว่างจาก git init ยังไม่มีหน้ารองรับคลื่น — ต้องคัดลอกคัมภีร์ที่มีประวัติมา
				"room": {"hearts": 3, "wave_every": 3, "needs_tome": "pages",
					"items": {
						"README.md": {"kind": "note", "name": "ป้ายคัมภีร์แสงสว่าง"},
						"fragment-10.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 10"}
					}},
				"objectives": [
					{
						"id": "copy",
						"text": "คัดลอกคัมภีร์แสงสว่าง (light-tome) จากคลังเวทกลางมาทั้งเล่ม ก่อนคลื่นจะมาถึง",
						"short": "คัดลอกคัมภีร์แสงสว่างจากคลัง",
						"type": "state",
						"check": "commits_at_least",
						"count": 2,
						"spell": "clone",
						"world": "ลำแสงพุ่งจากโดมแก้วมาที่ห้อง คัมภีร์แสงสว่างปรากฏพร้อมประวัติการจารึกทั้งหมด",
						"hints": [
							"ห้องนี้ไม่มีคัมภีร์ที่มีหน้ารองรับคลื่น — ของที่ผู้พิทักษ์ทิ้งไว้อยู่ในคลังเวทกลาง",
							"คาถาคัดลอกคัมภีร์ ตามด้วยที่อยู่ของคัมภีร์แสงสว่างในคลัง",
							"git clone " + URL
						],
						"near_miss": [
							{"pattern": "^git\\s+init", "message": "คัมภีร์ว่างเปล่าไม่มีหน้าให้รองรับคลื่น — ของที่ผู้พิทักษ์ทิ้งไว้อยู่ในคลัง"}
						]
					},
					{
						"id": "bond",
						"text": "ดูว่าคัมภีร์เล่มนี้ผูกสายเชื่อมกับคลังเวทที่ไหน",
						"short": "ดูสายเชื่อมของคัมภีร์",
						"type": "command",
						"commands": ["git remote -v"],
						"world": "origin คือสายเชื่อมที่คัดลอกสร้างให้เอง ชี้กลับไปยังคลังเวทกลาง — เศษคัมภีร์ชิ้นที่ 10 ลอยขึ้นมา: \"ความรู้ที่ไม่ถูกแบ่งปัน\"",
						"hints": [
							"คัมภีร์ที่คัดลอกมาไม่ได้มาตัวเปล่า — มันผูกสายกลับไปยังที่มาของมัน",
							"คาถาสายเชื่อม ดูว่าคัมภีร์ผูกกับคลังที่ไหน",
							"git remote -v"
						]
					}
				],
				"success_text": "ได้รับเศษคัมภีร์ชิ้นที่ 10!"
			},
			2: {
				"title": "สายเชื่อมที่ขาดและเงาที่เกาะ",
				"story": "คลังเวทย้ายคัมภีร์แสงสว่างไปที่อยู่ใหม่ สายเชื่อม origin ยังชี้ที่อยู่เก่าที่ร้างแล้ว และโกลาหลแอบผูกสายเชื่อมเงา (shadow) ไว้ดูดพลัง",
				"panels": ["terminal", "graph"],
				# ม้วนคาถาใหม่: ย้ายสายเชื่อม (remote set-url) และตัดสายเชื่อม (remote remove)
				"teaches": ["remote_set_url", "remote_remove"],
				"setup": IDENTITY + [
					{"run": "git clone " + URL},
					{"run": "git remote add shadow " + URL},
					{"run": "git fetch shadow"},
					{"run": "git remote set-url origin " + OLD_URL}
				],
				"remote": MOVED_TOME,
				"room": {"hearts": 3, "wave_every": 3, "phantoms": ["shadow/main"],
					"items": {
						"README.md": {"kind": "note", "name": "ป้ายคัมภีร์แสงสว่าง"},
						"fragment-10.txt": {"kind": "fragment", "name": "เศษคัมภีร์ชิ้นที่ 10"}
					}},
				"objectives": [
					{
						"id": "inspect",
						"text": "ดูว่าสายเชื่อมแต่ละเส้นของคัมภีร์ชี้ไปที่ไหน",
						"short": "ตรวจสายเชื่อมทั้งหมด",
						"type": "command",
						"commands": ["git remote -v"],
						"world": "origin ชี้ไปที่อยู่เก่าที่ร้างแล้ว… และมีสายเชื่อมแปลกปลอมชื่อ shadow!",
						"hints": [
							"พลังรั่วออกทางสายเชื่อม — ดูก่อนว่าแต่ละเส้นชี้ไปที่ไหน",
							"คาถาสายเชื่อม (ดูที่อยู่ของทุกเส้น)",
							"git remote -v"
						]
					},
					{
						"id": "move",
						"text": "ย้ายปลายสาย origin ไปยังที่อยู่ใหม่ที่ผู้พิทักษ์ประกาศไว้บนป้ายคัมภีร์",
						"short": "ย้ายสายเชื่อม origin ไปที่อยู่ใหม่",
						"type": "command",
						"commands": ["git remote set-url origin " + URL, "git remote set-url origin " + URL.trim_suffix(".git")],
						"unordered": true,
						"world": "สายเชื่อม origin สว่างวาบ ต่อติดกับโดมแก้วของคลังเวทอีกครั้ง",
						"hints": [
							"ผู้พิทักษ์ประกาศที่อยู่ใหม่ของคลังไว้บนป้ายคัมภีร์ — คลิกอ่านในห้อง",
							"คาถาย้ายสายเชื่อม เปลี่ยนปลายทางของสาย origin ไปที่อยู่ใหม่",
							"git remote set-url origin " + URL
						]
					},
					{
						"id": "cut",
						"text": "ตัดสายเชื่อมเงา shadow ทิ้ง พร้อมเงาของมัน (shadow/main) ที่ดูดพลังนาย",
						"short": "ตัดสายเชื่อม shadow ทิ้ง",
						"type": "state",
						"check": "branch_absent",
						"branch": "shadow/main",
						"spell": "remote",
						"unordered": true,
						"world": "สายเชื่อมเงาขาดสะบั้น เงาดำสลายไปพร้อมเสียงกรีดร้อง",
						"hints": [
							"สายเชื่อมแปลกปลอมที่โกลาหลผูกไว้ยังดูดพลังทุกคลื่น",
							"คาถาตัดสายเชื่อม ตามด้วยชื่อสายเงา",
							"git remote remove shadow"
						]
					}
				],
				"success_text": "คัมภีร์ของนายผูกกับคลังเวทถูกที่แล้ว!"
			}
		},

		"outro_sequence": [
			{"speaker": "เวล", "text": "\"ความรู้ที่ไม่ถูกแบ่งปัน\"… ประโยคของอาจารย์ใกล้จะครบแล้ว", "mewla_anim": "idle"}
		]
	}
