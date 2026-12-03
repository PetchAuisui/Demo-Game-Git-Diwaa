class_name AuthConfig
extends RefCounted
## "สมุดที่อยู่" ของ server บัญชีผู้ใช้: บอกว่า server อยู่ที่ไหน และกติกาการคุยกับ server
##
## ข้อควรรู้ด้านความปลอดภัย:
## 1. ตอน debug (กด F6 / รันจาก editor) เกมคุยกับ server ในเครื่องตัวเองผ่าน HTTP ธรรมดา
##    ข้อมูลไม่ได้ออกไปนอกเครื่อง จึงไม่ต้องเข้ารหัส
## 2. เกมตัวจริง (release) ต้องใช้ HTTPS เท่านั้น ไม่อย่างนั้นรหัสผ่านกับ token
##    จะวิ่งผ่านเน็ตแบบไม่เข้ารหัส คนที่อยู่ Wi-Fi เดียวกันดักอ่านได้
## 3. ห้ามใส่ความลับใดๆ ในไฟล์นี้ เพราะผู้เล่นแกะไฟล์เกมอ่านได้ทุกบรรทัด

# ที่อยู่ server ตอนพัฒนา: server ที่รันในเครื่องตัวเองด้วย `dotnet run`
# port 5280 ต้องตรงกับ server/src/GitDiwaa.Server/Properties/launchSettings.json
# (ไม่ใช้ 5000 เพราะโปรแกรมอื่นมักจองไว้ เช่น Flask ของ Python)
const DEV_BASE_URL := "http://127.0.0.1:5280"
# ที่อยู่ server ตัวจริง: TODO แก้เป็นที่อยู่จริงตอนเลือก host ได้แล้ว
# ใช้ .invalid ไว้ก่อน เพราะเป็นโดเมนที่ไม่มีอยู่จริงแน่นอน เกมจึงไม่มีทางส่งข้อมูลไปผิดที่
const RELEASE_BASE_URL := "https://auth.invalid"
# ส่วนต้นของ path ที่ทุก endpoint ของบัญชีใช้ร่วมกัน (ต้องตรงกับ AccountEndpoints.cs)
const API_PREFIX := "/api/v1/accounts"

# รอคำตอบได้นานสุดกี่วินาที ถ้าเกินถือว่าเน็ตมีปัญหา ผู้ใช้จะได้ไม่ต้องรอค้างไปเรื่อยๆ
const REQUEST_TIMEOUT_SEC := 10.0
# สมัคร / ล็อกอินรอนานกว่าคำขออื่น: server ต้องคำนวณ hash รหัสผ่าน (หลายร้อย ms ต่อคน) และรับได้พร้อมกันไม่กี่คน
# ทั้งห้องกดพร้อมกัน คนท้ายคิวอาจรอเกิน 10 วินาที ถ้าเกมเลิกรอก่อน ผู้เล่นจะเห็นว่าเชื่อมต่อไม่ได้ ทั้งที่ server ทำสำเร็จแล้ว
const PASSWORD_REQUEST_TIMEOUT_SEC := 30.0
# ต่ออายุ token รอนานกว่าคำขออื่น: server เปลี่ยน token ให้ทันทีที่ได้รับคำขอ ถ้าเกมเลิกรอก่อนคำตอบมาถึง
# เกมจะยังถือ token ใบเก่าที่ใช้ไม่ได้แล้ว (server ผ่อนผันให้ลองใหม่ได้ 60 วินาที แต่รอให้ได้คำตอบดีกว่า)
const REFRESH_TIMEOUT_SEC := 20.0
# ใช้ตอนเช็คว่า server ยังอยู่ไหม (ตอนเปิดหน้า login) ตั้งให้สั้นกว่า จะได้รู้เร็วว่าต้องขึ้นปุ่มเล่นออฟไลน์หรือเปล่า
const HEALTH_TIMEOUT_SEC := 5.0
# รับคำตอบได้ใหญ่สุดเท่าไหร่ (64 KB) คำตอบจริงของ server เล็กกว่านี้มาก
# กันไม่ให้ server ปลอมส่งข้อมูลก้อนใหญ่มาจนเกมค้าง
const MAX_RESPONSE_BYTES := 64 * 1024


## คืนที่อยู่ server ที่ build นี้ต้องใช้
## ถ้าเป็นเกมตัวจริงแต่ที่อยู่ไม่ขึ้นต้นด้วย https:// จะคืนค่า "" เพื่อให้หยุดส่ง แทนที่จะส่งแบบไม่ปลอดภัย
static func base_url() -> String:
	if OS.is_debug_build():
		return DEV_BASE_URL
	if not RELEASE_BASE_URL.begins_with("https://"):
		push_error("AuthConfig: release builds require an https:// server address.")
		return ""
	return RELEASE_BASE_URL


## เกมตัวจริงที่ยังไม่มี server บัญชี (ที่อยู่ยังเป็น .invalid): เล่นแบบผู้เยี่ยมชม (guest) อย่างเดียว
## หน้าเปิดเกมจะไปฟอร์ม guest ทันที ไม่ติดต่อ server และไม่มีทางไปหน้าเข้าสู่ระบบ / สมัคร
## debug build (รันจาก editor / --headless) คืน false เสมอ จึงทำงานเหมือนเดิมกับ server ในเครื่อง
static func is_offline_release() -> bool:
	return not OS.is_debug_build() and RELEASE_BASE_URL.ends_with(".invalid")
