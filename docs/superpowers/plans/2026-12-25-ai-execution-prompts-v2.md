# คู่มือ Prompt สั่งงาน AI แบบไม่ทับรอยกัน (Scene-First `.tscn` Skeletons) + แนะนำโมเดล Gemini

> **สถานะปัจจุบันบน `main` (`9df820c`):** Wave 0 (`#25`–`#27`) และ Wave 1 Track C (`#28`–`#31`: Cold Open → Flashback Bedroom → PC Triage → Scene 4 Adaptive Convergence) **ทำเสร็จและรวมเข้า `main` แล้ว**  
> **งานที่เหลือจริง:** เหลือเพียง **4 งาน (`Job 1` – `Job 4` / Issues `#32`–`#35`)** โดย **`Job 1`, `Job 2`, `Job 3` ไม่แก้ไฟล์ซ้ำกันเลย** สามารถเปิด **3 หน้าต่างแชทสั่งรันพร้อมกันได้ทันที** แล้วค่อยรัน **`Job 4`** ปิดท้าย

---

## ตารางเลือกโมเดล Gemini และระดับความซับซ้อน (Thinking Level)

| ลำดับงาน | Issue | ขอบเขตงานหลัก | ความซับซ้อน | โมเดลที่แนะนำ (อันดับ 1) | ทางเลือกสำรอง (ประหยัดโควต้า) | เหตุผลในการเลือก |
| :--- | :---: | :--- | :---: | :--- | :--- | :--- |
| **Job 1**<br>*(รันขนานได้)* | `#32` | **Scene 6:** Non-Linear Case Board (`.tscn`) + ช้อยส์เหตุผล 1 คลิก (`.tscn`) + 3-Tier Hint | **กลาง–สูง**<br>*(Medium–High)* | **`Gemini Neon (High)`** | `Gemini Carbon (Medium)` | ต้องปรับ State Machine ของ Scene 6 จากเส้นตรงเป็นอิสระ 3 คำถาม โดยห้ามแตะโครง `notebook_screen.tscn` และรักษาสัญญาณ Telemetry `T06`–`T11` |
| **Job 2**<br>*(รันขนานได้)* | `#33` | **Scene 7A/7B:** Safe Mode Menu (`.tscn`) + Task Scheduler (`.tscn`) + Quarantine Panel (`.tscn`) + State-Aware Hint | **สูง**<br>*(High)* | **`Gemini Neon (High)`**<br>หรือ `Orchestrator (Neon)` | `Gemini Carbon (Medium)` | มีการโต้ตอบข้าม 3 หน้าต่าง `.tscn` (Normal Mode บล็อกการลบ → รีบูต Safe Mode → ลบ Task → กักกันไฟล์) + Hint 5 สถานะย่อย |
| **Job 3**<br>*(รันขนานได้)* | `#34` | **Scene 7C Post-test:** Visual Circuit Breaker (`.tscn`) + Node Card (`.tscn`) แบบ Standalone | **กลาง**<br>*(Medium)* | **`Gemini Carbon (Medium)`** | `Gemini Neon (Medium)` / `Gemini Helium (High)` | เป็นการสร้างไฟล์ `.tscn` + `.gd` ใหม่ล้วน 100% ไม่พันกับโค้ดเก่า เน้นวางโครง UI 5 โหนดและเส้นเชื่อมให้เข้าไปแต่งต่อใน Godot Editor ง่ายที่สุด |
| **Job 4**<br>*(รันหลัง 1–3 เสร็จ)* | `#35` | **Integration + Deep Clean:** เชื่อม Job 3 เข้า Scene 7 + ผูก End Credit + ลบโหนดเก่า (Deep Clean) + E2E QA | **สูง**<br>*(High)* | **`Gemini Carbon (High)`** | `Gemini Neon (High)` | ต้องตรวจสอบรอยต่อทั้งเกมตั้งแต่ `MainMenu` → `End Credit`, ทำ Deep Clean ถอดโหนดซ่อนที่ไม่ใช้ และยืนยัน `pytest` 11/11 |

---

## ตารางกันชนไฟล์ (Zero-Overlap File Ownership Matrix)

| งาน | ไฟล์ `.tscn` ที่ต้องสร้างใหม่ (สำหรับเข้าไปแต่ง UI ใน Godot Editor) | ไฟล์เดิมที่อนุญาตให้แก้ไข (ห้ามแตะนอกรายการนี้) |
| :--- | :--- | :--- |
| **Job 1 (`#32`)** | • `res://ui/overlays/forensic_case_board.tscn` (+ `.gd`)<br>• `res://ui/overlays/evidence_deduction_modal.tscn` (+ `.gd`) | • `scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.gd` & `.tscn`<br>• `ui/os_simulation/phone_panel_taodam.gd`<br>• `ui/os_simulation/Application/inspector_app.gd` |
| **Job 2 (`#33`)** | • `res://ui/os_simulation/Application/safe_mode_status_bar.tscn` (+ `.gd`)<br>• `res://ui/os_simulation/Application/task_scheduler_app.tscn` (+ `.gd`)<br>• `res://ui/os_simulation/Application/malware_quarantine_app.tscn` (+ `.gd`) | • `scenes/scene_07_recovery/Scene_07_Recovery.gd` & `.tscn` |
| **Job 3 (`#34`)** | • `res://ui/puzzles/visual_circuit_breaker_puzzle.tscn` (+ `.gd`)<br>• `res://ui/puzzles/components/circuit_breaker_node.tscn` (+ `.gd`) | **ห้ามแก้ไฟล์เดิมใดๆ ทั้งสิ้น** (สร้างเป็น Standalone 100%) |
| **Job 4 (`#35`)** | *(ไม่มี — เป็นงานเชื่อมระบบ + Deep Clean + ทดสอบครบวงจร)* | • `scenes/scene_07_recovery/Scene_07_Recovery.gd` & `.tscn`<br>• `ui/puzzles/ksa_evaluation.gd`<br>• ไฟล์ที่ต้องถอดโหนดเก่าในขั้นตอน Deep Clean |

---

## Prompt 1 — สำหรับ Job 1 (Issue `#32`: Scene 6 Non-Linear Case Board & 3-Tier Hints)
> **โมเดลที่แนะนำ:** `Gemini Neon (High)` (หรือ `Gemini Carbon (Medium)`)

```text
อ่านและทำตาม skill `.agents/skills/v2-game-redesign/SKILL.md`, `AGENTS.md`, และสเปก Act 3B (Scene 6) ใน `README.md` เพื่อทำ Issue #32 (Tasks V2-09 และ V2-10) ให้สมบูรณ์

### กฎเหล็กของงานนี้ (สำคัญมาก)
1. ขอบเขตไฟล์เดิมที่อนุญาตให้แก้ไขมีเฉพาะ:
   - `game_client/scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.gd`
   - `game_client/scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn`
   - `game_client/ui/os_simulation/phone_panel_taodam.gd`
   - `game_client/ui/os_simulation/Application/inspector_app.gd`
   ห้ามแก้ไฟล์ของ Scene 7 หรือไฟล์กลางอื่น เพื่อไม่ให้ชนกับงานอื่น และห้ามรื้อโครงสร้างโหนดใน `notebook_screen.tscn` เด็ดขาด
2. **Scene-First UI Skeleton (`.tscn`):** ส่วน UI/Panel ที่ผู้เล่นมองเห็นต้องสร้างเป็นไฟล์ `.tscn` ที่มีโครงโหนดชัดเจน (ไม่เขียน `Panel.new()` / `Button.new()` รกๆ ในโค้ด) และอ้างอิงโหนดปุ่ม/ข้อความสำคัญผ่าน `%UniqueName` (`unique_name_in_owner = true`) เพื่อให้นักพัฒนาเปิดไฟล์ `.tscn` ใน Godot Editor ย้ายตำแหน่ง ปรับขนาด เปลี่ยนสี/ภาพพื้นหลังตกแต่งต่อได้เองโดยโค้ดไม่พัง

### สิ่งที่ต้องสร้างและปรับปรุง
1. สร้างซีนโครง UI ใหม่ 2 ซีน:
   - `res://ui/overlays/forensic_case_board.tscn` (+ `.gd`): แถบ/กระดานสรุปความคืบหน้าคดี 3 การ์ด (`%CardQ1Hash`, `%CardQ2TimelinePhishing`, `%CardQ3MacroPayload`, `%ProgressLabel`) แสดงสถานะ `? รอตรวจสอบ` -> `✓ ไขแล้ว` ให้เห็นความก้าวหน้าชัดเจน ไม่ทับหน้าต่างแอปและไม่ทับ Panel ขวา
   - `res://ui/overlays/evidence_deduction_modal.tscn` (+ `.gd`): หน้าต่างป๊อปอัปช้อยส์ยืนยันความเข้าใจสั้นๆ 1 คลิกหลังปักหมุดหลักฐาน (`%QuestionLabel`, `%EvidenceQuoteLabel`, `%BtnChoiceA`, `%BtnChoiceB`, `%BtnChoiceC`, `%FeedbackLabel`, `%BtnClose`) ถ้าตอบผิดให้ขึ้นเหตุผลสั้นๆ ใน `%FeedbackLabel` โดยไม่เฉลยทันที ถ้าตอบถูกให้ส่ง signal ยืนยันหลักฐานนั้น
2. ปรับ `Scene_06_TaoDam_Investigation` และ `phone_panel_taodam.gd` เป็น **Non-Linear Active Investigation**:
   - พี่มาร์ชคุย Brief เปิดฉากสั้นๆ 3 บรรทัดแล้วเงียบ (ไม่สั่งคำสั่ง `certutil` หรือชื่อไฟล์ตรงๆ)
   - ปลดล็อกให้ผู้เล่นทำ **Q1 (`T08` CMD `certutil` MD5)**, **Q2 (`T06` Event Log `19:02:10` + `T07` Drive Log `@universcity.example`)**, และ **Q3 (`T09` `word/vbaProject.bin` + `T10/T11` Decoder `Office_Update_Helper` & `FILE_WIPE`)** สลับลำดับก่อน-หลังกันได้อย่างอิสระ
   - เมื่อปักหมุดบรรทัดที่ถูกใน Q2A, Q2B, Q3A ให้เปิด `evidence_deduction_modal.tscn` ถามเหตุผล 1 คลิกก่อนผ่าน
   - หากผู้เล่นไข Q2 และ Q3 ครบแล้วแต่ยังไม่ได้เช็ก Hash (Q1) ให้เมย์เตือนสั้นๆ เรื่องการยืนยันความสมบูรณ์หลักฐาน (Chain of Custody) ก่อนปิดคดี
   - ย้ายด่าน T12 Persistence ออกจากเงื่อนไขจบ Scene 6: เมื่อครบ Q1 + Q2 + Q3 ให้เข้าบทสนทนาพักสรุปสั้นๆ 2–3 บรรทัดกับพี่มาร์ช (มอบโน้ต `note_malware_payload` เข้าแท็บ `Items`) แล้วแสดงปุ่มจบซีนใน `CompletionPanel` เพื่อกลับไปกู้เครื่อง PC (เข้า Scene 7)
3. ตัด Auto-Hint & ไฟกระพริบออกทั้งหมด และเชื่อม **On-Demand 3-Tier Hint**:
   - ลบ `_idle_seconds` (20s/35s) และ `_emphasize_target_control()` กระพริบไอคอนอัตโนมัติออกทั้งหมด
   - เปิดใช้ปุ่มขอคำใบ้บน `PhonePanelTaoDam` (`set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช")` และเชื่อม `hint_requested`)
   - เมื่อกดขอคำใบ้ ให้ตรวจว่าผู้เล่นยังติดคำถามไหนอยู่ (Q1, Q2A, Q2B, Q3A, หรือ Q3B) แล้วไล่ระดับคำใบ้ 3 ขั้น (Tier 1 กระตุ้นแนวคิด -> Tier 2 ชี้แหล่งไฟล์/คู่มือในแท็บ Items -> Tier 3 ชี้วิธีทำ) พร้อมบันทึก `playground_state.record_hint_tier(topic_id, tier)` และส่งค่า `hint_tier_reached` ลง Telemetry ของ Puzzle นั้นๆ

### การตรวจสอบและรายงานผล
1. รันทดสอบ Godot headless/windowed ยืนยันว่าทำ Q3 -> Q2 -> Q1 ย้อนลำดับได้จริง, ช้อยส์ 1 คลิกทำงานถูกต้อง, ขอคำใบ้ 3 ระดับทำงานถูกต้อง, และจบ Scene 6 ไหลไปต่อได้โดยไม่มี script error
2. รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` ต้องผ่านครบ 11/11
3. **รายงานสรุปท้ายงานเป็นตารางบังคับ:**
   - รายชื่อไฟล์ `.tscn` ที่สร้างใหม่ทั้งหมด | หน้าที่ของแต่ละซีน | ถูกวาง/Instantiate ไว้ที่โหนดไหนใน Scene Tree
   - รายชื่อโหนด `%UniqueName` และปุ่มสำคัญในแต่ละ `.tscn` ว่ากดแล้ว Trigger อะไรเพื่อไปต่อ (เพื่อให้นักพัฒนาเข้าไปตกแต่ง UI ใน Godot Editor ได้โดยไม่เผลอเปลี่ยนชื่อปุ่มสำคัญ)
```

---

## Prompt 2 — สำหรับ Job 2 (Issue `#33`: Scene 7A Hands-on Safe Mode Cleanup & 7B State-Aware Hint)
> **โมเดลที่แนะนำ:** `Gemini Neon (High)` หรือ `Orchestrator (Neon)`

```text
อ่านและทำตาม skill `.agents/skills/v2-game-redesign/SKILL.md`, `AGENTS.md`, และสเปก Act 4A–4B (Scene 7A & 7B) ใน `README.md` เพื่อทำ Issue #33 (Tasks V2-11 และ V2-12) ให้สมบูรณ์

### กฎเหล็กของงานนี้ (สำคัญมาก)
1. ขอบเขตไฟล์เดิมที่อนุญาตให้แก้ไขมีเฉพาะ:
   - `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`
   - `game_client/scenes/scene_07_recovery/Scene_07_Recovery.tscn`
   ห้ามแก้ไฟล์ของ Scene 6, ห้ามแก้ `ksa_evaluation.gd`, และยังไม่ต้องสร้าง `visual_circuit_breaker_puzzle` (ส่วนนั้นอยู่อีกงานหนึ่ง ให้คงจุดเรียก `_open_ms_word_posttest` เดิมไว้เป็นฮุกสะอาดๆ รอเชื่อมในรอบ Integration)
2. **Scene-First UI Skeleton (`.tscn`):** หน้าต่างแอป แถบสถานะ และเมนูรีบูตทั้งหมดต้องสร้างเป็นไฟล์ `.tscn` แยกเป็นสัดส่วน ใช้ `%UniqueName` (`unique_name_in_owner = true`) สำหรับปุ่มและป้ายข้อความสำคัญทั้งหมด เพื่อให้นักพัฒนาเปิดตกแต่งความสวยงามใน Godot Editor ต่อได้เองโดยโค้ดไม่พัง

### สิ่งที่ต้องสร้างและปรับปรุง
1. สร้างซีนโครง UI ใหม่ 3 ซีนสำหรับ **Phase 7A — Hands-on Safe Mode Persistence Cleanup (`T12`)**:
   - `res://ui/os_simulation/Application/safe_mode_status_bar.tscn` (+ `.gd`): แถบ/วิดเจ็ตสถานะระบบและเมนู Power/Restart บน Desktop ของเมย์ มีโหนดสำคัญ เช่น `%ModeBadgeLabel` (`Normal Mode` สีแดงเตือนโปรเซส `Office_Update_Helper [RUNNING]` vs `Safe Mode` สีเขียว/เทา), `%SafeModeWatermark` (กรอบ/ลายน้ำมุมจอเมื่อเข้า Safe Mode), `%BtnRebootSafeMode` (ปุ่มรีบูตเข้า Safe Mode)
   - `res://ui/os_simulation/Application/task_scheduler_app.tscn` (+ `.gd`): หน้าต่างแอป **Task Scheduler** บน Desktop ของเมย์ แสดงรายการ Task ของระบบ (มี Task ปกติ 2–3 ตัวหลอกตา และมี `Office_Update_Helper` Trigger: `OnIdle`, Action: `%APPDATA%\Microsoft\Office_Update_Helper.dat --mode=FILE_WIPE`) พร้อมปุ่ม `%BtnDisableTask` และ `%BtnDeleteTask` + `%TaskStatusLabel`
   - `res://ui/os_simulation/Application/malware_quarantine_app.tscn` (+ `.gd`): หน้าต่างโฟลเดอร์ระบบ/Quarantine (`%APPDATA%\Microsoft\`) แสดงไฟล์ `Office_Update_Helper.dat` พร้อมปุ่ม `%BtnQuarantineDelete` และป้ายแจ้งผล `%AlertBannerLabel`
2. ผูกกลไก **Cause-and-Effect (Productive Failure)** ใน `Scene_07_Recovery.gd` ให้รันไหลลื่นตามเนื้อเรื่อง:
   - เริ่ม Scene 7 ใน **Normal Mode** (เพิ่มไอคอน Desktop สำหรับเปิด `Task Scheduler` และ `AppData / Quarantine` หรือเข้าจาก Start Menu/แถบสถานะ)
   - **ถ้ากดลบ/กักกัน `Office_Update_Helper.dat` ขณะยังอยู่ Normal Mode:** บล็อกทันที! แสดงข้อความโต้กลับ `Access Denied — โปรเซส Office_Update_Helper กำลังทำงานล็อกไฟล์อยู่!` + บันทึกจำนวนครั้งที่ลองผิด
   - **ถ้ากดเปิดกู้คืนไฟล์ใน GG Disk ขณะยังไม่ได้กำจัด Persistence (Task ยังอยู่หรือไฟล์มัลแวร์ยังอยู่):** เตือนทันทีว่าหากกู้ตอนนี้ โหมด `FILE_WIPE` จะทำลายไฟล์ที่กู้มาซ้ำ!
   - **ถ้ากดลบ `Office_Update_Helper.dat` ใน Safe Mode โดยยังไม่ลบ Scheduled Task:** เตือนว่าตัวตั้งเวลาปลุกใน Task Scheduler ยังค้างอยู่ (หรืออนุญาตให้ทำสลับระหว่างลบ Task กับกักกันไฟล์ภายใน Safe Mode ได้ แต่ต้องทำครบทั้งคู่ก่อนจบ 7A โดยหากยังไม่ลบ Task ให้ขึ้นเตือนชัดเจนว่าวงจรฝังตัวยังไม่ขาด)
   - **เมื่อทำครบ 3 เงื่อนไข (`เข้า Safe Mode` + `Disable/Delete Task Office_Update_Helper` + `Quarantine Office_Update_Helper.dat`):** วงจรสีแดงดับสนิท ส่ง Telemetry ของ **`T12`** (`SequenceTelemetryParam` / `scene_id = "Scene_05"`, `task_id = "T12"`, `sequence_steps` สอดคล้องกับ `tests/test_analytics_contract.py`), มอบโน้ต `note_persistence_stop` เข้าแท็บ `Items`, และปลดล็อกเข้าสู่ **Phase 7B (GG Disk 3-2-1 Recovery)** ต่อทันที
3. เพิ่มระบบ **State-Aware On-Demand Hint** ใน `Scene_07_Recovery.gd`:
   - เปิดปุ่มขอคำใบ้บน `DesktopPhonePanel` (`set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช")` เชื่อม `hint_requested`)
   - เมื่อผู้เล่นกดขอคำใบ้ ให้ตรวจสถานะจริง ณ วินาทีนั้นแล้วตอบให้ตรงจุด 100%:
     1. ยังอยู่ Normal Mode -> ใบ้เรื่องทำไมลบไฟล์ที่กำลังรันไม่ได้ (ต้องรีบูตเข้าโหมดไหนที่โหลดเฉพาะระบบพื้นฐาน)
     2. อยู่ Safe Mode แต่ยังไม่ลบ Scheduled Task -> ใบ้ให้ไปตัดตัวตั้งเวลาปลุกใน `Task Scheduler`
     3. ลบ Task แล้วแต่ยังไม่กักกัน `Office_Update_Helper.dat` -> ใบ้ให้ไปกักกันไฟล์เพย์โหลดใน `%APPDATA%`
     4. จบ 7A แล้วแต่ยังไม่เปิด `GG Disk` หรือยังไม่กดปุ่มไอคอนนาฬิกา (Version History) -> ใบ้ตำแหน่งปุ่มนาฬิกาใน `GG Disk`
     5. อยู่หน้า Backup 3-2-1 -> ใบ้ให้เทียบเวลาเกิดเหตุ `19:02` เพื่อเลือกเวอร์ชันสะอาด (`18:55`) และคง Auto-Sync ปิดไว้
     6. กู้คืนเสร็จแล้วแต่ยังไม่เปิดโฟลเดอร์ `งานกลุ่ม` บน Desktop หรือยังไม่กดเข้า `MS Word` -> ใบ้ให้เปิดตรวจไฟล์ในโฟลเดอร์ที่กู้มาแล้วเข้า `MS Word`

### การตรวจสอบและรายงานผล
1. รันทดสอบใน Godot ครบทุกเคส (ลองลบใน Normal Mode โดนบล็อก -> เข้า Safe Mode -> ลบ Task -> กักกันไฟล์ -> ส่ง `T12` -> กู้ GG Disk `v2: 18:55` ส่ง `T13` -> เปิดโฟลเดอร์ -> ปลดล็อก `MS Word` + ทดสอบกดขอคำใบ้ทั้ง 6 สถานะ)
2. รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` ต้องผ่านครบ 11/11
3. **รายงานสรุปท้ายงานเป็นตารางบังคับ:**
   - รายชื่อไฟล์ `.tscn` ที่สร้างใหม่ทั้งหมด | หน้าที่ของแต่ละซีน | ถูกวาง/Instantiate ไว้ที่ไหนใน Scene Tree
   - รายชื่อโหนด `%UniqueName` และปุ่ม Trigger สำคัญทั้งหมดที่ห้ามเปลี่ยนชื่อเวลาเข้าไปตกแต่ง UI ใน Godot Editor
```

---

## Prompt 3 — สำหรับ Job 3 (Issue `#34`: Standalone Visual Circuit Breaker Post-Test `.tscn`)
> **โมเดลที่แนะนำ:** `Gemini Carbon (Medium)` (หรือ `Gemini Neon (Medium)`)

```text
อ่านและทำตาม skill `.agents/skills/v2-game-redesign/SKILL.md`, `AGENTS.md`, และสเปก Act 4C (Visual Circuit Breaker) ใน `README.md` เพื่อทำ Issue #34 (Task V2-13) ให้สมบูรณ์

### กฎเหล็กของงานนี้ (สำคัญมาก)
1. **งานนี้เป็น Standalone Component สร้างไฟล์ใหม่ 100% — ห้ามแก้ไขไฟล์เดิมใดๆ ในโปรเจกต์** (เพื่อไม่ให้ชนกับงานแก้ `Scene_07_Recovery.gd` ที่รันขนานกันอยู่)
2. **Scene-First UI Skeleton (`.tscn`):** ต้องออกแบบเป็นไฟล์ `.tscn` ที่จัดโครงสร้างสวย สะอาด แยกคอมโพเนนต์การ์ดโหนดออกมาเป็น `.tscn` ย่อย เพื่อให้นักพัฒนาเปิดใน Godot 4 2D Editor จัดวางตำแหน่งโหนด แต่งสี/กรอบ/ไอคอน/เส้นไฟได้ง่ายที่สุด โดยใช้ `%UniqueName` (`unique_name_in_owner = true`) ทั้งหมด

### ไฟล์ `.tscn` และ `.gd` ที่ต้องสร้างใหม่
1. `res://ui/puzzles/components/circuit_breaker_node.tscn` (+ `circuit_breaker_node.gd`):
   - คอมโพเนนต์การ์ดโหนดแต่ละจุดในวงจรมัลแวร์ มีโครงโหนดชัดเจน:
     - `%NodeCardPanel` (`PanelContainer`)
     - `%StatusDot` / `%StatusBadgeLabel` (แสดงสถานะ `ACTIVE / DANGER` สีแดง vs `ISOLATED / SAFE` สีเขียว)
     - `%StepTitleLabel` (ชื่อโหนดสั้นๆ อ่านเข้าใจใน 2 วินาที)
     - `%StepSubLabel` (คำอธิบายสั้น 1 บรรทัด)
     - `%BtnAction` (`Button` สำหรับกดตัดวงจร/เปิดใช้งานโหนดนั้น)
2. `res://ui/puzzles/visual_circuit_breaker_puzzle.tscn` (+ `visual_circuit_breaker_puzzle.gd` สืบทอดจาก `BasePuzzleUI`, ตั้ง `scene_id = "Scene_06"`, `task_id = &"T14"`, `puzzle_id = &"P09"`):
   - โครงโหนดหลักใน `.tscn`:
     - `%BackdropDim` (`ColorRect`)
     - `%MainWindowPanel` (`PanelContainer`)
     - `%HeaderTitleLabel`, `%ProgressCounterLabel` (`ตัดวงจรแล้ว 0 / 5`), `%BtnClose` (ซ่อนไว้เป็นค่าเริ่มต้นหรือใช้เฉพาะโหมดทดสอบ)
     - `%CircuitCanvas` (`Control` พื้นที่วางแผนผังวงจร) ภายในมี:
       - โหนดเส้นเชื่อม `%LinksContainer` (`Line2D` 4 เส้นเชื่อมระหว่าง 5 โหนด เปลี่ยนสีจากไฟแดงวิ่ง/สว่าง -> สีเขียว/เทาเมื่อโหนดต้นทางถูกตัดสำเร็จ!)
       - อินสแตนซ์ของ `circuit_breaker_node.tscn` ทั้ง 5 โหนดวางเรียงเห็นความสัมพันธ์ชัดเจน:
         1. `%Node1EntryVector` — ต้นทางฟิชชิง & มาโคร (`@universcity.example` / `vbaProject.bin`) -> ปุ่ม: `บล็อกโดเมนปลอม & ปิดกั้น Macro`
         2. `%Node2SafeMode` — โหมดการทำงานระบบ (`Normal Boot` มัลแวร์รันล็อกไฟล์) -> ปุ่ม: `รีบูตเข้า Safe Mode`
         3. `%Node3ScheduledTask` — ตัวปลุกฝังตัว (`Task: Office_Update_Helper`) -> ปุ่ม: `ปิดและลบ Scheduled Task`
         4. `%Node4PayloadAndSync` — ตัวทำลาย & คลาวด์ (`Helper.dat [FILE_WIPE]` + `Auto-Sync`) -> ปุ่ม: `กักกันไฟล์มัลแวร์ & คงปิด Auto-Sync`
         5. `%Node5CleanRestore` — กู้คืนข้อมูลตามกฎ 3-2-1 (`Snapshot v2: 18:55 < 19:02`) -> ปุ่ม: `กู้คืนเวอร์ชันสะอาด 18:55`
     - `%FeedbackBanner` + `%FeedbackLabel` (แสดงผลสะท้อนทันที 1 บรรทัดเมื่อกดถูกหรือกดผิดลำดับ)

### กติกาเกมเพลย์และการวัดผล (Transfer of Learning แทนข้อสอบ Post-test)
- ผู้เล่นต้องตัดวงจรตามลำดับเหตุและผล (1 -> 2 -> 3 -> 4 -> 5; อนุญาตให้ทำข้อ 1 ตอนไหนก็ได้ก่อนข้อ 5 แต่ **ห้าม** ลบ Task/กักกันไฟล์ก่อนเข้า Safe Mode [ต้องทำ 2 ก่อน 3 และ 4] และ **ห้าม** กดกู้คืนไฟล์ [5] ก่อนตัด 1, 2, 3, 4 ครบเด็ดขาด!)
- **เมื่อกดผิดลำดับ:** เส้นไฟกระพริบดีดกลับ (Tween สีแดงสั้นๆ), บันทึก `wrong_attempts` และ `misconception_log` (เช่น `tried_cleanup_in_normal_mode`, `tried_quarantine_before_task`, `tried_restore_while_infected`), และแสดงเหตุผลสั้น 1 บรรทัดใน `%FeedbackLabel` ว่าทำไมขั้นนั้นถึงพัง
- **เมื่อตัดครบทั้ง 5 โหนดสำเร็จ:**
  - คำนวณ `posttest_score` (เต็ม 10 คะแนน: เริ่ม 10 หักตามจำนวนครั้งที่กดผิดลำดับ ขั้นต่ำ 4 เมื่อผ่านครบ)
  - บันทึก `TelemetryManager.posttest_score = posttest_score`
  - ส่ง Telemetry มาตรฐานให้ครบสัญญา `T14` (ตรงตามคีย์ใน `tests/test_analytics_contract.py`: `report_answers` / `correct_count` / `posttest_score` เพื่อให้ Backend Contract เดิมผ่าน 100% โดยไม่ต้องแก้ไฟล์เทสต์!)
  - Emit `signal circuit_completed(posttest_score: int, metrics: Dictionary)` และ `puzzle_resolved`

### การตรวจสอบและรายงานผล
1. เขียนสคริปต์ทดสอบชั่วคราวใน scratch รันซีน `visual_circuit_breaker_puzzle.tscn` ใน Godot ทดสอบทั้งเคสกดผิดลำดับ (ตรวจข้อความดีดกลับและการหักคะแนน) และเคสกดถูกครบ 5 โหนดจน emit `circuit_completed`
2. รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` ต้องผ่านครบ 11/11
3. **รายงานสรุปท้ายงานเป็นตารางบังคับ:**
   - รายชื่อไฟล์ `.tscn` ที่สร้างใหม่ทั้งหมด | หน้าที่ของแต่ละซีน | โครงสร้างโหนดภายใน
   - รายชื่อ `%UniqueName` และปุ่ม Trigger ทั้งหมดที่ห้ามเปลี่ยนชื่อเวลาเข้าไปตกแต่งใน Godot Editor
```

---

## Prompt 4 — สำหรับ Job 4 (Issue `#35`: Final Integration + Deep Clean + End-to-End QA)
> **รันหลังจาก Job 1, Job 2, และ Job 3 เสร็จครบแล้วเท่านั้น!**  
> **โมเดลที่แนะนำ:** `Gemini Carbon (High)` (หรือ `Gemini Neon (High)`)

```text
อ่านและทำตาม skill `.agents/skills/v2-game-redesign/SKILL.md`, `AGENTS.md`, และ `README.md` เพื่อทำ Issue #35 (Task V2-14: Final Integration, Deep Clean & End-to-End QA) ให้สมบูรณ์

### สิ่งที่ต้องทำ
1. **เชื่อม `visual_circuit_breaker_puzzle.tscn` เข้ากับ `Scene_07_Recovery`:**
   - ใน `Scene_07_Recovery.tscn` / `Scene_07_Recovery.gd`: เมื่อผู้เล่นกู้คืนไฟล์ 7B เสร็จ เปิดตรวจโฟลเดอร์ `งานกลุ่ม` แล้วคลิกเปิดแอป `MS Word` (`_open_ms_word_posttest`) ให้เปิด `visual_circuit_breaker_puzzle.tscn` แทนข้อสอบเขียนรายงานยาว `Puzzle_Last_Boss_Summary` เดิม
   - เมื่อ `visual_circuit_breaker_puzzle` ส่งสัญญาณผ่าน (`circuit_completed` / `puzzle_resolved`) ให้ส่งคะแนน Baseline จาก `playground_state.get_baseline_score()` (แมปเข้า `TelemetryManager.pretest_score` หากยังเป็น -1) และ `posttest_score` เข้าสู่ `KSA_Evaluation_UI` (`ksa_evaluation.gd`) เพื่อให้ฉาก **End Credit** เลือกบทแชทเมย์–เมษาเช้าวันถัดไปจากตาราง 3×3 ได้ตรงตามพัฒนาการจริง (โดยห้ามแสดงตัวเลขคะแนนบนหน้าจอเด็ดขาด) และส่ง Telemetry `T14` / `T15` ครบถ้วนตาม `tests/test_analytics_contract.py`
2. **อัปเดตสถานะแผนงาน:**
   - ติ๊ก `[x]` งาน `V2-09` ถึง `V2-14` ใน `docs/superpowers/plans/2026-12-18-v2-redesign-master-tasks.md`
3. **ทำ Deep Clean ขั้นสุดท้าย (อย่างระมัดระวัง ห้ามกระทบ Contract Test):**
   - ถอดโหนดซ่อนที่ไม่ได้ใช้งานแล้วออกจาก Scene Tree หลักเพื่อลดภาระ RAM ตอนโหลดซีน (เช่น `Checklist_UI` ใน `Scene_05` และ `Scene_06`, `Puzzle_Typing_Game` ที่ซ่อนค้างใน `ms_word.tscn` หากไม่มีซีนใดเรียกใช้แล้ว) โดยตรวจสอบทุก `@onready` และ `get_node_or_null` ไม่ให้เกิด Null Reference และตรวจสอบว่า `tests/test_analytics_contract.py` ยังคงผ่านครบ 11/11 (หากไฟล์เทสต์ Python มีการตรวจอ่านไฟล์สคริปต์ใดโดยตรง ให้คงไฟล์สคริปต์นั้นไว้และถอดเฉพาะการ Instantiate ที่ซ้ำซ้อนใน `.tscn`)
4. **ทดสอบครบวงจร (Full End-to-End Playthrough Verification):**
   - เขียนสคริปต์ทดสอบ E2E ใน Godot รันไล่ตั้งแต่:
     `MainMenu` -> `Scene_01_Intro` (Cold Open + Flashback Cutscene) -> `Scene_02_Tutorial` (Flashback Bedroom + Items) <-> `Scene_03_Incident` (Self-Triage) -> `Scene_04` (Adaptive Convergence Branch A & B) -> `Scene_05` (TaoDam Isolation) -> `Scene_06` (Non-Linear Case Board Q1/Q2/Q3 + 3-Tier Hint) -> `Scene_07` (7A Safe Mode Cleanup -> 7B GG Disk 18:55 -> 7C Visual Circuit Breaker -> End Credit)
   - รัน `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` ต้องผ่าน 11/11

### การรายงานผลท้ายงาน (บังคับ)
สรุปตารางรวม **ทุกซีน (`.tscn`) ที่สร้างใหม่ใน v2.0 ทั้งหมด** ระบุชัดเจนว่า:
1. Path ของไฟล์ `.tscn`
2. หน้าที่ในเกม
3. ถูกวาง/Instantiate ไว้ที่ไหน
4. โหนดปุ่มสำคัญ (`%UniqueName`) และ Trigger ที่ทำให้เกมเดินเรื่องต่อ (คู่มือสำหรับนักพัฒนาใช้เปิดแต่งความสวยงามใน Godot Editor ขั้นสุดท้าย)
```
