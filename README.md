# Git-Diwaa Game

ระบบแกนกลางสำหรับเกมจำลองการทำงานของ Git ด้วย Git จริง เขียนด้วย GDScript ทั้งหมดบน Godot 4 ออกแบบให้ทดสอบผ่าน Terminal ได้โดยไม่ต้องเปิดเกม และไม่ผูก domain logic เข้ากับ UI

## ดาวน์โหลดและติดตั้ง (ผู้เล่น)

1. **ติดตั้ง Git ก่อน (รุ่น 2.23 ขึ้นไป)** เกมใช้ Git จริงในเครื่อง ไม่มี Git = เล่นด่านไม่ได้
   ดาวน์โหลดที่ <https://git-scm.com/downloads> แล้วตรวจในหน้าต่าง Terminal / Command Prompt ด้วย
   ```sh
   git --version
   ```
2. ดาวน์โหลดเกมจากหน้า [Releases](https://github.com/PetchAuisui/Demo-Game-Git-Diwaa/releases) เลือกไฟล์ตามระบบปฏิบัติการ
   - **Windows** (`Git-Diwaa-<รุ่น>-windows.zip`): แตก zip แล้วรัน `Git-Diwaa.exe`
     ถ้าขึ้นหน้าต่าง SmartScreen ให้กด **More info → Run anyway** (เกมยังไม่ได้เซ็นรับรอง)
   - **macOS** (`Git-Diwaa-<รุ่น>-macos.zip`): แตก zip แล้วลาก `Git-Diwaa.app` เข้าโฟลเดอร์ Applications
     แอปไม่ได้ผ่าน notarize ของ Apple จึงต้องเปิดครั้งแรกด้วย **คลิกขวา → Open**
     (macOS 15 ขึ้นไป: เปิดหนึ่งครั้งแล้วไปที่ System Settings → Privacy & Security → **Open Anyway**)
     หรือปลดล็อกด้วย Terminal:
     ```sh
     xattr -dr com.apple.quarantine /Applications/Git-Diwaa.app
     ```
     เกมเรียกคำสั่ง `git` ตาม PATH ของตัวแอป แอปที่เปิดจาก Finder/Dock ได้แค่ PATH พื้นฐานของระบบ
     (`/usr/bin:/bin:/usr/sbin:/sbin`) ไม่ใช่ PATH ของ Terminal จึงไม่เห็น Git ที่ติดตั้งผ่าน Homebrew
     (`/opt/homebrew/bin` หรือ `/usr/local/bin`) แต่จะใช้ `/usr/bin/git` ของ Apple ซึ่งต้องมี Command Line Tools
     ถ้ายังไม่มี (เกมแจ้งว่าต้องติดตั้ง Git หรือ macOS ถามให้ติดตั้ง developer tools) ให้ติดตั้งแล้วเปิดเกมใหม่:
     ```sh
     xcode-select --install
     ```
   - **Linux** (`Git-Diwaa-<รุ่น>-linux.zip`): แตก zip แล้วให้สิทธิ์รันก่อนเปิด
     ```sh
     chmod +x Git-Diwaa.x86_64
     ./Git-Diwaa.x86_64
     ```
3. v1.0 เล่นแบบ "ผู้เยี่ยมชม" (หน้าจอ "เล่นแบบไม่ล็อกอิน") เท่านั้น เพราะยังไม่มี server สำหรับเข้าสู่ระบบ
   ตั้งชื่อในเกมแล้วเริ่มเล่นได้เลย ความคืบหน้า (save) เก็บไว้ในเครื่องนี้เท่านั้น
4. ภาค 1 มี 15 ชั้น

> หมายเหตุ: Git ในเครื่องจริงบางเครื่องตั้งชื่อกิ่งแรกเป็น `master` แทน `main`
> ถ้าอยากให้ตรงกับในเกมเวลาฝึกกับโปรเจกต์ของตัวเอง ตั้งค่าครั้งเดียวด้วย
> ```sh
> git config --global init.defaultBranch main
> ```

## สถานะปัจจุบัน

- Godot Sandbox UI (GDScript) ใช้โครงสร้าง OOP แบบโมดูลและเชื่อมกับ repository จำลองที่ใช้ Git จริง
- ประกอบด้วยคอมโพเนนต์ Terminal, Files panel, Git Graph panel, Top Bar panel และ Sandbox Orchestrator View
- Files/Workspace แสดงโครงสร้างไฟล์และโฟลเดอร์ พร้อมสร้าง เปลี่ยนชื่อ ลบ เปิด แก้ไข บันทึก และแจ้งสถานะ unsaved
- ฐานระบบ Real Git engine, Terminal CLI และ integration tests พร้อมใช้งาน ทุกส่วนเป็น GDScript และไม่ต้องติดตั้ง .NET

## โครงสร้าง

```text
game/                            Godot 4 project (GDScript)
├── engine/                      logic ที่ไม่ผูกกับ UI
│   ├── core/                    contracts และ models ที่ CLI/UI ใช้ร่วมกัน
│   ├── real_git/                adapter สำหรับ Git จริงและ sandbox ของผู้เล่น
│   └── cli/                     โปรแกรมทดสอบผ่าน Terminal
├── features/                    แต่ละฟีเจอร์เก็บ scene + script ไว้ด้วยกัน
│   ├── sandbox/                 หน้า Sandbox (Terminal, Files, Git Graph) + services/ + view_models/
│   ├── remote_repo/             หน้า Remote Repository จำลอง GitHub (theme, diff, markdown)
│   ├── start/                   หน้าเริ่มเกมและห้องแต่งตัว
│   └── cutscene/                cutscene
├── common/                      ของที่ใช้ร่วมกัน (theme tokens, dialog style, window controls)
└── assets/                      art, audio, fonts, icons
tests/
└── engine/                      integration tests กับ Git จริง (run_tests.gd)
docs/                            เอกสาร
```

## สิ่งที่ต้องมี

- Godot 4.7 (รุ่นมาตรฐาน ไม่ต้องใช้รุ่น .NET/Mono)
- Git CLI

ระบบไม่ใช้ package ภายนอก

ในตัวอย่างด้านล่างใช้ `godot` แทน path ของโปรแกรม Godot บนเครื่อง (เช่น `/Applications/Godot.app/Contents/MacOS/Godot` บน macOS)

## เตรียมโปรเจกต์ (ครั้งแรกหลัง clone)

Godot ต้อง import โปรเจกต์หนึ่งครั้งเพื่อสร้าง class cache ของสคริปต์

```sh
godot --headless --path game --import
```

## เปิดเกม Godot Sandbox UI

```sh
godot --path game
```

หรือทดสอบ headless mode:
```sh
godot --headless --path game --quit-after 5
```

## เปิดห้องทดลอง Terminal

```sh
godot --headless --path game --script res://engine/cli/cli_main.gd
```

ตัวอย่าง one-shot สำหรับตรวจ Git จริงและดู state ที่ UI จะได้รับ (option ของ CLI อยู่หลัง `--`):

```sh
godot --headless --path game --script res://engine/cli/cli_main.gd -- \
  --workspace /tmp/git-diwaa-lab \
  --attempt demo-1 \
  --command "git init" \
  --snapshot
```

ดู options ทั้งหมด:

```sh
godot --headless --path game --script res://engine/cli/cli_main.gd -- --help
```

## ทดสอบ

```sh
godot --headless --path game --script "$PWD/tests/engine/run_tests.gd"
```

ชุดทดสอบสร้าง repository จริงใต้ cache directory ของระบบ และลบเฉพาะพื้นที่ทดสอบของตัวเองเมื่อจบ จบด้วย exit code 0 เมื่อผ่านทั้งหมด

## ทดสอบ Files/Workspace ด้วยตนเอง

1. เปิด Godot Sandbox UI แล้วใช้ปุ่ม `+ ไฟล์` หรือ `+ โฟลเดอร์`
2. เลือกไฟล์และกด `เปิด` หรือดับเบิลคลิก จากนั้นแก้ข้อความและตรวจ badge `ยังไม่บันทึก`
3. กด `บันทึก` แล้วพิมพ์ `git status` ใน Terminal เพื่อยืนยันว่า Git เห็นการเปลี่ยนแปลง
4. ทดสอบ `เปลี่ยนชื่อ` และ `ลบ` แล้วตรวจ confirmation, feedback และ `git status` อีกครั้ง
5. ลองเปิดหรือปิด editor ขณะมีเนื้อหาที่ยังไม่บันทึก เพื่อตรวจ dialog ป้องกันข้อมูลสูญหาย

## เอกสาร

- [Game Design v2 — LM-GM, อุปมาโลกเวท, การออกแบบด่าน](docs/game-design.md)
- [สถาปัตยกรรม](docs/architecture.md)
- [สถานะระบบและงานถัดไป](docs/implementation-status.md)
- [ทดสอบผ่าน Terminal](docs/testing-terminal.md)
- [สถาปัตยกรรม Godot Sandbox UI](docs/godot-integration.md)
- [รายการและการใช้งานฟอนต์](docs/fonts.md)
- [คู่มือระบบควบคุมคัตซีน](docs/cutscene-controls.md)
- [คัตซีนภายในหอคอยเวท (Inside Tower Cutscene)](docs/inside-tower-cutscene.md)
- [คัตซีนหอคอยเวทกลาง (Central Tower Cutscene)](docs/central-tower-cutscene.md)
