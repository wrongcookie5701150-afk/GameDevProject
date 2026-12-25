# แผนงานพัฒนาเกมเวอร์ชัน v2.0 (Team Task Board & Trigger Checklist)

> **อ้างอิงหลัก:** [README.md](../../../README.md) | **AI Skill:** [.agents/skills/v2-game-redesign/SKILL.md](../../../.agents/skills/v2-game-redesign/SKILL.md)  
> **กฎเหล็ก (`AGENTS.md`):** ห้ามรื้อโครงสร้างโหนดใน `notebook_screen.tscn` | ใช้ path ตัวพิมพ์เล็กใน `res://` | รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` ให้ผ่าน 100% ทุกครั้งก่อนจบงาน

---

## การแบ่งงานแบบทำขนานได้ (Parallel Work Guide สำหรับเพื่อนร่วมทีม)

| สายงาน | Task IDs | ไฟล์หลักที่รับผิดชอบ (ลด Merge Conflict) |
| :--- | :--- | :--- |
| **Track A — Core UI & Controls** | `V2-01`, `V2-02` | `project.godot`, `phone_panel.gd`, `InventoryManager.gd`, `playground_session_state.gd` |
| **Track B — Atmosphere & Bedroom Props** | `V2-03`, `V2-04` | `BaseWorldScene.gd`, `scenes/common/interact_object/*`, `scenes/initial/room.tscn` |
| **Track C — Cold Open & Flashback Flow** | `V2-05`, `V2-06`, `V2-07`, `V2-08` | `scene_01_intro/*`, `scene_02_tutorial/*`, `scene_03_incident/*`, `scene_04_investigation_intro/*`, `desktop_screen.gd` |
| **Track D — Scene 6 Active Forensics** | `V2-09`, `V2-10` | `scene_06_taodam_investigation/*`, `phone_panel_taodam.gd`, `inspector_app.gd`, `terminal.gd` |
| **Track E — Scene 7A Safe Mode & Circuit Breaker** | `V2-11`, `V2-12`, `V2-13`, `V2-14` | `scene_07_recovery/*`, `ui/puzzles/*`, `ksa_evaluation.gd` |

---

## Phase 1 — Core UX, Minimal Controls, Panel `Items` & Atmosphere

### [x] `V2-01` รวมปุ่มควบคุมให้เหลือ `W A S D`, `Space`, `Tab`
- **เป้าหมาย:** ลดภาระจำปุ่มให้ผู้เล่นใช้แค่ `WASD` (เดิน), `Space` (Interact / อ่านต่อ), `Tab` (เปิด/ปิด Panel ขวา)
- **ไฟล์เป้าหมาย:** `game_client/project.godot`, `game_client/scenes/world_scenes/BaseWorldScene.gd`, `game_client/ui/os_simulation/phone_panel.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - กด `Tab` เปิด/ปิด Panel ขวาได้ทุกซีนที่มี Panel (ทั้งห้องนอน, PC ของเมย์, และเต่าดำ) โดยไม่ติดเมื่อกำลังพิมพ์ใน `LineEdit`/`TextEdit`
  - กด `Space` โต้ตอบวัตถุและเลื่อนบทสนทนาได้สม่ำเสมอทุกฉาก
  - ป้ายแนะนำใน UI ทั้งหมดอ้างอิงเฉพาะ `[W A S D]`, `[Space]`, `[Tab]`

### [x] `V2-02` เพิ่มแท็บ `Items` ใน Panel ขวา และถอด Inventory Bar ด้านล่าง
- **เป้าหมาย:** รวมคลังอุปกรณ์/หลักฐาน/โน้ตความรู้/นามบัตร/คู่มือภาคสนามไว้ใน Panel ขวาเป็น 3 แท็บ: **`Task` | `Chat` | `Items`**
- **ไฟล์เป้าหมาย:** `game_client/ui/os_simulation/phone_panel.gd`, `game_client/autoload/InventoryManager.gd`, `game_client/scripts/core/playground_session_state.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - เมื่อเก็บของสำคัญชิ้นใหม่ → เพิ่มเข้าแท็บ `Items` + ขึ้นจุดแดงแจ้งเตือนบนแท็บ `Items`
  - คลิกการ์ดไอเทมในแท็บ `Items` เพื่อเปิดอ่านรายละเอียด/คู่มือได้ทุกเมื่อ
  - ซ่อน/ไม่แสดงแถบ `InventoryBar` ด้านล่างในซีนหลักอีกต่อไป

### [x] `V2-03` ระบบแสงเงาและเสียงบรรยากาศห้องนอน (Atmosphere & Audio)
- **เป้าหมาย:** แก้ปัญหาภาพในเกม "แบน" ไม่เข้ากับภาพปก เพิ่มมิติแสงเงาและเสียงพื้นหลังกลางคืน
- **ไฟล์เป้าหมาย:** `game_client/scenes/initial/room.tscn`, `game_client/scenes/world_scenes/BaseWorldScene.gd`, `game_client/scenes/common/player/Player.tscn`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - มี `CanvasModulate` แยกโทนสีได้ 3 โหมด: `evening_warm` (18:50), `night_tense` (หลังติดไวรัส/21:30), `morning_warm` (ตอนจบ)
  - มี `PointLight2D` จากหน้าจอคอม, โคมไฟตั้งโต๊ะ, และแสงหน้าต่าง + เงาใต้ตัวละคร/เฟอร์นิเจอร์
  - เล่นเสียงเดิน (`footstep_wood_01/02`) ขณะเดิน และเสียง Ambient กลางคืนเบาๆ วนลูปในห้องนอน

### [x] `V2-04` วัตถุพักสมองในห้องแบบโต้ตอบได้ (Environmental Breather Props)
- **เป้าหมาย:** เพิ่มจุดพักสมองในห้องนอนที่ไม่ต้องเก็บเข้ากระเป๋า (ของเล่นเก่า, หนังสือเล่มโปรด, เครื่องเล่นเทป/ลำโพง, โคมไฟ)
- **ไฟล์เป้าหมาย:** `game_client/scenes/common/interact_object/*`, `game_client/scenes/world_scenes/BaseWorldScene.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - เดินเข้าใกล้ขึ้นป้าย `[Space]` → กด `Space` ขึ้นฟองคำพูดสั้น 1 บรรทัดเหนือหัวเมย์ (Floating Bark ไม่ล็อกการเดิน)
  - **โคมไฟ:** กด `Space` เปิด/ปิด `PointLight2D` ในห้องได้จริง
  - **เทป/ลำโพง:** กด `Space` สลับหรือปิดเสียงเพลง BGM เบาๆ ได้จริง

---

## Phase 2 — Cold Open + Playable Flashback + Adaptive Convergence

### [x] `V2-05` สร้าง Cold Open (`21:30`) และคัตซีน Flashback ติดไวรัส (`18:50`)
- **เป้าหมาย:** ตัด Pre-test ออกจากช่วงเปิดเกม เปิดฉากด้วยบทสนทนาวิกฤต 3–4 บรรทัดกับพี่มาร์ช แล้วย้อนอดีตเป็นคัตซีนต่อเนื่องจนไฟล์ถูกล็อก
- **ไฟล์เป้าหมาย:** `game_client/scenes/scene_01_intro/Scene_01_Intro.tscn`, `game_client/scenes/scene_01_intro/cutscene_01_intro.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - `New Game` → เล่น Cold Open 3–4 บรรทัด (`21:30`) → ขึ้นป้าย `3 ชั่วโมงก่อนหน้า — 18:50`
  - คัตซีน: เมย์นอนบนเตียง → เมษาโทร → ลุกไปทำงานและกด Save → เปิดไฟล์ขู่ → ไฟล์ค่อยๆ ถูกล็อกทีละไฟล์ → ค้าง 3 วินาที → ตัดเข้าซีน Playable Flashback ห้องนอนอัตโนมัติ

### [x] `V2-06` Playable Flashback ห้องนอน + Diegetic Micro-Tutorial (`WASD` / `Space` / `Tab`)
- **เป้าหมาย:** เมย์ยืนหน้าโต๊ะคอม สอนปุ่มแบบค่อยๆ โผล่ตามการเล่น และปล่อยผู้เล่นสำรวจห้องอย่างอิสระโดยไม่มีแชทกวน
- **ไฟล์เป้าหมาย:** `game_client/scenes/world_scenes/scene_02_tutorial/scene_02_tutorial.gd`, `game_client/scripts/core/playground_session_state.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - เริ่มซีน → แสดง `[W A S D]` จางๆ รอบตัว → หายเองเมื่อเดิน >0.5 วิ
  - เดินใกล้วัตถุครั้งแรก → แสดง `[Space]` → หายหลังกดใช้งานครั้งแรก
  - เก็บของชิ้นแรก (เช่น โน้ต/นามบัตร) → เข้าแท็บ `Items` + แสดง `[Tab]` → หายหลังเปิด Panel ครั้งแรก
  - มีปุ่ม **`เล่าต่อให้พี่มาร์ชฟัง`** ใน Panel เพื่อจบ Flashback กลับสู่ปัจจุบัน `21:30` เมื่อพร้อม

### [x] `V2-07` แอปตรวจอาการเบื้องต้นบน PC ของเมย์ (Flashback Self-Triage)
- **เป้าหมาย:** ให้ผู้เล่นลองแก้และตรวจอาการเบื้องต้นเองบน PC ก่อนคุยพี่มาร์ช (เก็บเป็น Stealth Baseline แทน Pre-test)
- **ไฟล์เป้าหมาย:** `game_client/ui/os_simulation/desktop_screen.gd`, `game_client/scenes/scene_03_incident/Scene_03_Incident.gd`, แอปใหม่ `event_viewer_lite.gd` / `gg_disk.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - ผู้เล่นเข้า PC ด้วยการกด `Space` ที่โต๊ะคอมเอง (ไม่บังคับตัดภาพ)
  - ทำได้อิสระโดยไม่บังคับลำดับ: ปิด Wi-Fi, หยุด GG Disk Auto-Sync, เปิดดู **Event Viewer (แบบย่อ)** เห็นจุดผิดปกติ `19:02`, เปิดดู **GG Disk Activity** เห็นไฟล์ `Report_Final.docx` ตอน `18:58`
  - บันทึก `self_initiated_actions` ลง `PlaygroundSessionState` และส่ง Baseline Telemetry (`T02`/`T03`/`T04`)

### [x] `V2-08` Adaptive Convergence (`21:30`) ใน Scene 4
- **เป้าหมาย:** เมื่อกลับจาก Flashback มาเวลา `21:30` เมย์สรุปเฉพาะสิ่งที่ผู้เล่นทำจริง และพี่มาร์ชทักเฉพาะสิ่งที่ยังขาด
- **ไฟล์เป้าหมาย:** `game_client/scenes/world_scenes/scene_04_investigation_intro/scene_04_investigation_intro.gd`, `game_client/ui/os_simulation/phone_panel_investigation.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - ขึ้นป้าย `ปัจจุบัน — 21:30` โดยสถานะ Wi-Fi, Auto-Sync และ Items จาก Flashback คงอยู่ 100%
  - ถ้ายังไม่ได้ปิด Wi-Fi หรือหยุด Auto-Sync → พี่มาร์ชทักเฉพาะข้อที่ขาดให้กลับไปปิดก่อน
  - เมื่อครบทั้งคู่ → พี่มาร์ชชม/ยืนยันและปลดล็อกการหยิบเต่าดำ + `EV-01` → ทำ Read-Only Image → เข้า Scene 5

---

## Phase 3 — Scene 6: Active Detective Case Board & On-Demand Hints

### [x] `V2-09` เปลี่ยน Scene 6 เป็น Non-Linear Case Board 3 คำถาม (Q1–Q3) + ย้าย T12 ออก
- **เป้าหมาย:** ให้ผู้เล่นสืบสวน Q1 (Hash), Q2 (Event + Drive Log), Q3 (Macro + Decoder) สลับลำดับได้อย่างอิสระ และจบ Scene 6 ด้วยช่วงพักสั้นๆ 2–3 บรรทัดก่อนไป Scene 7
- **ไฟล์เป้าหมาย:** `game_client/scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.gd`, `game_client/ui/os_simulation/phone_panel_taodam.gd`, `game_client/ui/os_simulation/Application/inspector_app.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - พี่มาร์ช Brief เปิดฉากสั้น 3 บรรทัดแล้วเงียบ
  - สามารถรัน `certutil` (Q1), ปักหมุด `19:02:10` & `@universcity.example` (Q2), ปักหมุด `vbaProject.bin` + ถอดรหัส `Office_Update_Helper` & `FILE_WIPE` (Q3) สลับลำดับกันได้ทันที
  - เพิ่มช้อยส์ยืนยันเหตุผลสั้นๆ 1 คลิกหลังปักหมุด Q2/Q3 เพื่อยืนยันความเข้าใจจริง (ไม่เฉลยทันทีเมื่อตอบผิด)
  - หากทำ Q2–Q3 ครบแต่ข้าม Q1 → เมย์เตือนเรื่อง Chain of Custody ให้เช็ก Hash ก่อนปิดคดี
  - ครบทั้ง 3 คำถาม → แสดง Case Progress 3/3 + ช่วงคุยพักสั้น 2–3 บรรทัด → ปลดล็อกกลับห้องนอนไป Scene 7

### [x] `V2-10` ตัด Auto-Hint/ไฟกระพริบ + เพิ่ม Forensic Field Manual & ปุ่มขอคำใบ้ 3 ระดับ
- **เป้าหมาย:** หยุดการจับมือทำ ให้ผู้เล่นอ่านคู่มือประยุกต์เอง หรือกดขอคำใบ้เองพร้อมเก็บ `hint_tier_reached`
- **ไฟล์เป้าหมาย:** `game_client/scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.gd`, `game_client/ui/os_simulation/phone_panel_taodam.gd`, `game_client/autoload/InventoryManager.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - ตัด `_idle_seconds` Auto-Hint และ `_emphasize_target_control()` กระพริบอัตโนมัติออกทั้งหมด
  - เพิ่มการ์ด **`คู่มือภาคสนาม (Forensic Field Manual)`** ในแท็บ `Items` (สรุปรูปแบบ `certutil`, วิธีสังเกต Base64/Hex, ตัวอย่าง Typosquatting แบบไม่สปอยล์คำตอบ)
  - เพิ่มปุ่ม **`ขอคำใบ้พี่มาร์ช`** ในแชทที่ไล่ระดับ 3 ขั้น (Tier 1 แนวคิด → Tier 2 ชี้แหล่ง → Tier 3 วิธีทำ) ตามคำถามที่ยังไม่เสร็จ และบันทึก `hint_tier_reached` ลง Telemetry

---

## Phase 4 — Scene 7A Safe Mode Cleanup + State-Aware Hint + Visual Circuit Breaker

### [x] `V2-11` สร้าง Scene 7A: Hands-on Safe Mode Persistence Cleanup (`T12`)
- **เป้าหมาย:** เปลี่ยน Persistence จากการเรียงข้อความ 7 ข้อ เป็นการลงมือจัดการจริงบน PC ของเมย์ที่เห็นมัลแวร์โต้กลับเมื่อทำผิดลำดับ
- **ไฟล์เป้าหมาย:** `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`, แอปย่อยใหม่ `game_client/ui/os_simulation/Application/task_scheduler_app.gd` และระบบ Safe Mode บน `desktop_screen.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - เริ่ม Scene 7 ใน **Normal Mode** (มีแถบ/สถานะแจ้งว่า `Office_Update_Helper` กำลังรัน)
  - ลองลบ `Office_Update_Helper.dat` ใน Normal Mode → เด้งบล็อก `Access Denied — โปรเซสกำลังทำงานอยู่` (บันทึก Error Pattern)
  - กดรีบูตเข้า **Safe Mode** → จอเปลี่ยนโทนเข้มพร้อมลายน้ำ `Safe Mode` → โปรเซสหยุดรัน
  - เปิด **Task Scheduler** → Disable & Delete `Office_Update_Helper`
  - กักกัน/ลบ `Office_Update_Helper.dat` → วงจรสีแดงดับสนิท → บันทึก Telemetry `T12` และปลดล็อก Scene 7B (GG Disk Restore)

### [x] `V2-12` ปรับปรุง Scene 7B: State-Aware On-Demand Hint สำหรับ GG Disk 3-2-1 Recovery (`T13`)
- **เป้าหมาย:** แก้ปัญหา Feedback ที่คำใบ้ใน Scene 7 ไม่ตอบสนองตามความก้าวหน้าจริง
- **ไฟล์เป้าหมาย:** `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`, `game_client/ui/os_simulation/Application/gg_disk.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - ปุ่มขอคำใบ้ตรวจสถานะย่อยจริง: (1) ยังไม่ได้จบ Safe Mode Cleanup → (2) ยังไม่ได้เปิด GG Disk → (3) เปิด GG Disk แล้วแต่ยังไม่กดไอคอนนาฬิกา → (4) อยู่หน้า Backup แต่ยังไม่เลือกเวอร์ชัน `v2: 18:55` → (5) กู้คืนแล้วแต่ยังไม่เปิดโฟลเดอร์/MS Word
  - คำใบ้ตอบตรงจุดที่ติดอยู่ 100%

### [x] `V2-13` สร้าง Post-test ใหม่: Visual Circuit Breaker (`T14` / `T15`)
- **เป้าหมาย:** แทนที่ข้อสอบ Post-test ยาวๆ ด้วยด่านแผนผังวงจรมัลแวร์ 4–5 โหนดแบบโต้ตอบเพื่อวัด Transfer of Learning โดยไม่ล้า
- **ไฟล์เป้าหมาย:** `game_client/ui/puzzles/visual_circuit_breaker_puzzle.gd` (+ `.tscn`), `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`, `game_client/ui/puzzles/ksa_evaluation.gd`
- **จุด Trigger & เงื่อนไขผ่าน:**
  - เปิดเมื่อผู้เล่นกดเข้า **`MS Word`** หลังกู้ไฟล์เสร็จใน Scene 7B
  - แสดงแผนผัง 5 โหนดเชื่อมด้วยเส้นไฟสีแดง/เขียว: `[Entry Vector]` → `[OS Boot / Safe Mode]` → `[Scheduled Task]` → `[Payload FILE_WIPE & Auto-Sync]` → `[Clean Restore < 19:02]`
  - คลิกผิดลำดับ → เส้นไฟดีดกลับพร้อมเหตุผลสั้น 1 บรรทัดและบันทึกความเข้าใจผิด
  - ตัดวงจรครบ → คำนวณ `posttest_score` (0–10) จากความแม่นยำครั้งแรก + ส่ง Telemetry `T14`/`T15` → เข้า End Credit (ไม่โชว์ตัวเลขคะแนน)

### [x] `V2-14` ทดสอบครบวงจร (End-to-End Verification & Analytics Contract)
- **เป้าหมาย:** ยืนยันว่าทั้งเกมไหลลื่นตั้งแต่ `New Game` → `End Credit` โดยไม่หลุด Contract ของ Backend
- **คำสั่งและเกณฑ์ตรวจสอบ:**
  - รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` → **ผ่าน 100%**
  - รันสคริปต์ตรวจสอบ Godot ผ่านทุกซีน (Act 0 → Act 1B → Act 2 → Scene 5 → Scene 6 → Scene 7A/B/C → End Credit) ไม่มี script error, ไม่มีโหนดขาด, และตรวจภาพหน้าจอทุกซีนสำคัญ

---

## ตัวอย่างคำสั่งสำหรับเพื่อนร่วมทีมเวลาสั่ง AI

เพื่อนร่วมทีมสามารถเปิดโปรเจกต์แล้วพิมพ์สั่ง AI ของตัวเองได้เลย เช่น:
- `"ใช้ skill v2-game-redesign แล้วเริ่มทำ task V2-01 และ V2-02 พร้อมรันทดสอบให้ครบ"`
- `"อ่าน skill v2-game-redesign และทำ task V2-09 (Scene 6 Non-Linear Case Board) โดยอย่าแก้ไฟล์นอกขอบเขต Track D"`
- `"ทำ task V2-11 (Scene 7A Safe Mode Cleanup) ตามเงื่อนไข trigger ใน README.md และ 2026-12-18-v2-redesign-master-tasks.md"`
