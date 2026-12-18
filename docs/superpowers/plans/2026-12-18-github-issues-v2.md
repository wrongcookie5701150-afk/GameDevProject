# แผนการสร้าง GitHub Issues — Cybersecurity Story Game v2.0

> **อ้างอิงสเปก:** [README.md](../../../README.md) | **AI Skill:** [.agents/skills/v2-game-redesign/SKILL.md](../../../.agents/skills/v2-game-redesign/SKILL.md)  
> **หมายเหตุเลข Issue:** ใน GitHub มี Issue เดิมแล้ว `#1`–`#3` ดังนั้นชุด Issue ใหม่ของ v2.0 จึงเริ่มที่ **`#4` ถึง `#14`** (รวม 11 Issues)  
> **หลักการจัด Wave:** ทำ **Wave 0 (Shared Foundation: `#4`–`#6`)** และ Merge เข้า `main` ก่อน จากนั้นแตก Branch ทำ **Wave 1 (`#7`–`#13`)** พร้อมกันได้ทุก Issue โดย **ไม่แก้ไฟล์ชนกัน (Zero Merge Conflict)** แล้วปิดท้ายด้วย **Wave 2 (`#14`)**

---

## ตารางสรุปภาพรวมทุก GitHub Issue (`#4`–`#14`)

| Wave | Issue | ประเภทงาน | Branch แนะนำ | สิ่งที่สร้าง/แก้เพื่อปิด Issue | นำมาแทนที่ของเดิมส่วนไหน |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Wave 0** | **#4** Controls & Session State v2 | `งานแก้ (Modify)` | `feat/v2-controls-state` | ผูกปุ่ม `WASD/Space/Tab` + ฟิลด์ Flashback/Baseline + คู่มือภาคสนามใน `InventoryManager` | แทนที่การแยกปุ่มควบคุมหลายปุ่ม (`P/C/T/I/E/Q`) และการไม่มี state เก็บ Baseline/Items |
| **Wave 0** | **#5** 3-Tab Panel (`Items`) & Hint API | `งานสร้าง + แก้` | `feat/v2-unified-panel` | สร้างแท็บ `Items` (ดูโน้ต/เอกสาร/คู่มือ) + API ปุ่ม `ขอคำใบ้` และปุ่ม Action ท้ายแชท | แทนที่แถบ `InventoryBar` ด้านล่าง และการสร้างปุ่มแชทแยกซ้ำซ้อนในแต่ละซีน |
| **Wave 0** | **#6** 2D Mood Lighting, Audio & Breathers | `งานสร้าง + แก้` | `feat/v2-atmosphere-props` | สร้างระบบแสง `CanvasModulate` + `PointLight2D`, เสียง Ambient กลางคืน, Floating Bark 1 บรรทัด และ Breather Props ที่โต้ตอบได้จริง | แทนที่ห้องนอน 2D แบนไร้แสงเงา และวัตถุตกแต่งที่กดโต้ตอบไม่ได้/ไม่มีจุดพักสมอง |
| **Wave 1** | **#7** Cold Open (`21:30`) + Flashback Cutscene | `งานสร้าง + แก้` | `feat/v2-cold-open-cutscene` | สร้างฉากเปิด Cold Open 3–4 บรรทัด + คัตซีนย้อนอดีต `18:50` ทำงานจนติดไวรัสอัตโนมัติ (ค้าง 3 วิ) | แทนที่ `Scene_01_Intro` เดิม และ **ตัด Pre-test ข้อสอบยาวใน Scene 3 ช่วงเปิดออกทั้งหมด** |
| **Wave 1** | **#8** Playable Flashback Bedroom + Tutorial | `งานแก้ (Modify)` | `feat/v2-flashback-bedroom` | ปรับ `Scene_02` เป็นช่วงสำรวจย้อนอดีต + Diegetic Tutorial (`WASD`/`Space`/`Tab`) + ปุ่มจบ Flashback กลับ `21:30` | แทนที่ `Scene_02` แบบเส้นตรงเดิมที่บังคับแค่กด `[P]` อ่านแชทเมษาแล้วเดินไปโต๊ะคอม |
| **Wave 1** | **#9** PC Flashback Self-Triage Apps | `งานสร้าง + แก้` | `feat/v2-pc-triage-apps` | สร้างแอปใหม่ **`EventViewerLite`** + โหมด Drive Activity Triage + บันทึก `self_initiated_actions` (Stealth Baseline) | แทนที่การเริ่มเกมด้วยข้อสอบ Pre-test (`Puzzle_Typing_Game`) โดยใช้วัด Baseline จากการลงมือจริง |
| **Wave 1** | **#10** Scene 4 Adaptive Convergence (`21:30`) | `งานแก้ (Modify)` | `feat/v2-adaptive-convergence` | ปรับแชท Scene 4 ให้เมย์เล่าตามสิ่งที่ทำจริงใน Flashback และพี่มาร์ชทักเฉพาะขั้นตอนกักกันที่ยังขาด | แทนที่บทสนทนาตายตัวแบบเส้นตรงใน Scene 4 ที่สั่งปิด Wi-Fi/Auto-Sync ซ้ำแม้ผู้เล่นทำไปแล้ว |
| **Wave 1** | **#11** Scene 6 Non-Linear Case Board + 3-Tier Hints | `งานสร้าง + แก้` | `feat/v2-scene6-caseboard` | สร้างระบบ **Case Board 3 คำถามอิสระ (Q1–Q3)** + ช้อยส์ยืนยันเหตุผล 1 คลิก + ปุ่มขอคำใบ้ 3 ระดับ (`hint_tier_reached`) | แทนที่ลำดับบังคับเส้นตรง 1→6, **แทนที่ Idle Auto-Hint/ไฟกระพริบอัตโนมัติ**, และนำ T12 ออกจาก Scene 6 |
| **Wave 1** | **#12** Scene 7A Safe Mode Cleanup + 7B State-Aware Hint | `งานสร้าง + แก้` | `feat/v2-scene7-safemode` | สร้างแอปใหม่ **`TaskSchedulerApp`** + โหมด **Safe Mode Reboot** (มัลแวร์บล็อกใน Normal Mode) + **State-Aware Hint** ใน GG Disk | แทนที่ด่านเรียงข้อความ 7 ข้อ (`Puzzle_Persistence_Order`) ที่นามธรรม และแทนที่คำใบ้แบบคงที่ใน Scene 7 |
| **Wave 1** | **#13** Visual Circuit Breaker Post-Test | `งานสร้างใหม่ (Create)` | `feat/v2-circuit-breaker` | สร้างด่านใหม่ **`VisualCircuitBreakerPuzzle`** (แผนผังวงจรไฟแดง-เขียว 5 โหนด พร้อมผลดีดกลับเมื่อกดผิดลำดับ) | **แทนที่ข้อสอบ Post-test เขียนรายงานยาว (`Puzzle_Last_Boss_Summary`)** ที่ทำให้ผู้เล่นเหนื่อยล้า |
| **Wave 2** | **#14** Final Integration & E2E QA | `งานแก้ + ทดสอบ` | `feat/v2-integration-qa` | เชื่อม `#13` เข้า `Scene_07_Recovery` + ผูก `posttest_score` เข้า End Credit 3×3 + ทดสอบ E2E และ `pytest` | ปิดรอยต่อระหว่าง Wave 1 ทั้งหมดและยืนยัน Telemetry Contract 11/11 |

---

## รายละเอียดแต่ละ GitHub Issue (`#4`–`#14`)

---

### 🧱 Wave 0 — Shared Foundation (ต้องทำและ Merge เข้า `main` ก่อน)

#### Issue #4: `[Foundation] Minimal Controls (WASD / Space / Tab) & Session State v2`
- **ประเภทงาน:** `งานแก้ (Modify)`
- **Branch แนะนำ:** `feat/v2-controls-state`
- **Feature ที่สร้าง/ปรับ:**
  - ปรับ Input Map กลางให้มาตรฐานเหลือ 3 ชุด (`WASD`, `Space`, `Tab`)
  - ขยาย `PlaygroundSessionState` รองรับข้อมูล Flashback, Stealth Baseline (`self_initiated_actions`), `hint_tiers_used`, `safe_mode_active`, `persistence_cleaned` และคลังไอเทมใน Panel
  - เพิ่มข้อมูลการ์ด **คู่มือภาคสนาม (Forensic Field Manual)** และนามบัตร/โน้ตลงใน `InventoryManager`
- **นำมาแทนที่อะไร:** แทนที่การแยกปุ่มควบคุมหลายปุ่ม (`P`/`C`/`T`/`I`/`E`/`Q`) และการไม่มีโครงสร้าง state กลางสำหรับระบบ Flashback/Stealth Assessment
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/project.godot`
  - `game_client/scripts/core/playground_session_state.gd`
  - `game_client/autoload/InventoryManager.gd`
- **Acceptance Criteria:**
  - กด `Tab` / `Space` / `WASD` แมปตรงใน `project.godot`
  - `PlaygroundSessionState` เก็บและคืนค่าสถานะ Flashback + Items ข้ามซีนได้โดยไม่รีเซ็ต
  - `pytest tests/test_analytics_contract.py -v` ผ่านครบ 11/11

---

#### Issue #5: `[Foundation] Unified 3-Tab Panel (Task | Chat | Items) & On-Demand Hint API`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-unified-panel`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างแท็บที่ 3 (`Items`)** ใน `PhonePanelController` พร้อมรายการการ์ดหลักฐาน/โน้ต/คู่มือที่กดเปิดอ่านรายละเอียดได้ + จุดแดง Unread ของแท็บ `Items`
  - **สร้าง API กลางสำหรับ On-Demand Hint** (`set_hint_button_enabled()`, `signal hint_requested`) และปุ่ม Footer Action (`set_footer_action_button()`)
  - ผูกปุ่ม `[Tab]` เปิด/ปิด Panel กลาง (ไม่ทำงานเมื่อกำลังพิมพ์ใน `LineEdit`/`TextEdit`)
- **นำมาแทนที่อะไร:**
  - แท็บ `Items` **แทนที่แถบ `InventoryBar` ด้านล่างหน้าจอ** (ลดความรกและไม่ต้องจำปุ่มกระเป๋าแยก)
  - API ปุ่มขอคำใบ้และ Footer Action **แทนที่การเขียนปุ่มเฉพาะกิจซ้ำซ้อน** ใน `PhonePanel` ลูกแต่ละซีน
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/ui/os_simulation/phone_panel.gd`
  - `game_client/ui/overlays/inventory_bar.gd`
- **Acceptance Criteria:**
  - Panel ขวาแสดง 3 แท็บ `Task | Chat | Items` สวยงามไม่ล้นและกดสลับได้
  - `InventoryBar` ด้านล่างถูกซ่อนเมื่อใช้แท็บ `Items`
  - กด `[Tab]` เปิด/ปิด Panel ได้ปกติ และไม่ขัดการพิมพ์ข้อความ

---

#### Issue #6: `[Foundation] 2D Mood Lighting, Night Ambience Audio & Room Breather Props`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-atmosphere-props`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างระบบ Mood Lighting (`CanvasModulate` + `PointLight2D`)** ที่จอคอม โคมไฟ หน้าต่าง และเงาใต้ตัวละคร/เฟอร์นิเจอร์ พร้อม API `set_room_mood("evening_warm" | "night_tense" | "morning_warm")`
  - **สร้างระบบเสียงบรรยากาศและเสียงเดิน** (Ambient กลางคืน + `footstep_wood_01/02`)
  - **สร้างระบบ Floating Bark (ฟองคำพูด 1 บรรทัดเหนือหัวเมย์)** + **โหมด Breather Props** สำหรับของเล่น, หนังสือ, โคมไฟ (เปิด-ปิดไฟในห้องได้จริง), และเทป/ลำโพง (สลับ/ปิดเพลง BGM เบาๆ ได้จริง)
- **นำมาแทนที่อะไร:** แทนที่ฉากห้องนอน 2D แบบแบนไร้แสงเงาและไร้เสียงบรรยากาศ รวมถึงแทนที่เฟอร์นิเจอร์ตกแต่งที่เคยกดโต้ตอบไม่ได้ให้กลายเป็นจุดพักสมอง
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/world_scenes/BaseWorldScene.gd`
  - `game_client/scenes/initial/room.tscn`
  - `game_client/scenes/common/interact_object/interact_object.gd`
  - `game_client/scenes/common/interact_object/{lamp,book,speaker,plant_pot}.tscn`
- **Acceptance Criteria:**
  - ฉากห้องนอนมีแสงเงาชัดเจนและเปลี่ยนโทนตาม `set_room_mood()` ได้จริง
  - กด `Space` ที่โคมไฟเปลี่ยนแสงห้องได้, กดที่ลำโพงสลับเสียงได้, กดที่หนังสือ/ของเล่นขึ้นฟองคำพูด 1 บรรทัดโดยไม่ล็อกการเดิน

---

### 🚀 Wave 1 — Scene & Feature Issues (แตก Branch ทำพร้อมกันได้ทุก Issue — Zero Conflict)

#### Issue #7: `[Act 0 & 1A] Cold Open (21:30) + Flashback Incident Cutscene (18:50)`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-cold-open-cutscene`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างช่วงเปิด Cold Open (`21:30`)** คุยสั้น 3–4 บรรทัดระหว่างเมย์กับพี่มาร์ชในบรรยากาศตึงเครียด
  - **สร้างป้ายย้อนเวลา (`3 ชั่วโมงก่อนหน้า — 18:50`)** ต่อเนื่องเข้าคัตซีนเมย์นอนบนเตียง → เมษาโทร → ลุกไปทำงานและกด Save → เปิดไฟล์ขู่ → ไฟล์ค่อยๆ ถูกล็อกทีละไฟล์ → ค้างจังหวะอึ้ง 3 วินาที → ตัดเข้า `Scene_02_Tutorial.tscn`
- **นำมาแทนที่อะไร:** แทนที่ `Scene_01_Intro` เดิม และ **ตัดช่วงเล่น Pre-test ยาวๆ (`Puzzle_Typing_Game`) ออกจากต้นเกมทั้งหมด** เพื่อให้เกมเปิดฉากด้วย Hook ทันที
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/scene_01_intro/Scene_01_Intro.tscn`
  - `game_client/scenes/scene_01_intro/cutscene_01_intro.gd`
- **Acceptance Criteria:**
  - กด `New Game` แล้วไหลครบ Cold Open → ป้าย `18:50` → คัตซีนติดไวรัส → ค้าง 3 วิ → เข้า `Scene_02_Tutorial` ได้โดยไม่มี Pre-test มาคั่น

---

#### Issue #8: `[Act 1B] Playable Flashback Bedroom + Diegetic Tutorial (WASD / Space / Tab)`
- **ประเภทงาน:** `งานแก้ (Modify)`
- **Branch แนะนำ:** `feat/v2-flashback-bedroom`
- **Feature ที่สร้าง/ปรับ:**
  - ปรับฉากเริ่มให้เมย์ยืนหน้าโต๊ะคอมในโหมด Flashback (`night_tense`, ไม่มีแชทเด้งรบกวน)
  - **สร้าง Diegetic Micro-Tutorial** แบบค่อยๆ ขึ้นและจางหายเอง: `[WASD]` (หายเมื่อเดิน >0.5 วิ) → `[Space]` (ขึ้นเมื่อเข้าใกล้วัตถุ) → `[Tab]` (ขึ้นเมื่อเก็บของชิ้นแรกเข้าแท็บ `Items`)
  - เพิ่มปุ่ม Footer **`เล่าต่อให้พี่มาร์ชฟัง`** ใน Panel เพื่อจบ Flashback ไป `Scene_04` (`21:30`) เมื่อพร้อม
- **นำมาแทนที่อะไร:** แทนที่ `Scene_02` แบบเส้นตรงเดิมที่บังคับให้ผู้เล่นกด `[P]` อ่านแชทเมษาแล้วเดินไปโต๊ะคอมทันทีโดยไม่มีอิสระในการสำรวจ
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/world_scenes/scene_02_tutorial/Scene_02_Tutorial.tscn`
  - `game_client/scenes/world_scenes/scene_02_tutorial/scene_02_tutorial.gd`
- **Acceptance Criteria:**
  - Tutorial ขึ้นทีละขั้นตามการกระทำจริงและไม่บังจอ
  - เก็บโน้ต/เอกสาร/นามบัตรลงแท็บ `Items` ได้, กด `Space` ที่โต๊ะคอมเข้า PC ได้อิสระ, และกดจบ Flashback ข้ามไป Scene 4 พร้อมคงสถานะครบ

---

#### Issue #9: `[Act 1B PC] Flashback Self-Triage Desktop Apps (Event Viewer Lite & Drive Activity)`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-pc-triage-apps`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างแอป Desktop ใหม่ `EventViewerLite`** (`event_viewer_lite.gd`) แสดงอาการเบื้องต้นช่วง `19:02` (ระดับ Triage ไม่สปอยล์คำตอบเชิงลึกของ Scene 6)
  - เพิ่มมุมมอง **Drive Activity เบื้องต้น** ใน `GG Disk` ให้สังเกตไฟล์ `Report_Final.docx` ตอน `18:58` และสถานะ Auto-Sync
  - บันทึกพฤติกรรมที่ผู้เล่นคิดทำเอง (`wifi_off`, `autosync_paused`, `event_checked`, `drive_checked`) เป็น **Stealth Baseline (`T02`/`T03`/`T04`)**
- **นำมาแทนที่อะไร:** **แทนที่ `Scene_03` ช่วงทำข้อสอบ Pre-test เดิม** เปลี่ยนเป็นหน้าจอ PC สำหรับลองตรวจอาการและกักกันเองในช่วง Flashback เพื่อวัดความรู้พื้นฐานแบบเนียนๆ
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/scene_03_incident/Scene_03_Incident.gd`
  - `game_client/scenes/scene_03_incident/Scene_03_Incident.tscn`
  - `game_client/ui/os_simulation/Application/gg_disk.gd` *(เฉพาะฟังก์ชัน Activity Triage)*
  - **ไฟล์ใหม่:** `game_client/ui/os_simulation/Application/event_viewer_lite.gd`
- **Acceptance Criteria:**
  - ทำทุกอย่างบน PC สลับลำดับได้อิสระ ไม่บังคับ และสถานะถูกบันทึกลง `PlaygroundSessionState` ครบถ้วน

---

#### Issue #10: `[Act 2] Scene 4 Adaptive Convergence (21:30)`
- **ประเภทงาน:** `งานแก้ (Modify)`
- **Branch แนะนำ:** `feat/v2-adaptive-convergence`
- **Feature ที่สร้าง/ปรับ:**
  - เพิ่มป้ายตัดกลับเวลา **`ปัจจุบัน — 21:30`**
  - **สร้างระบบบทสนทนาแบบ Adaptive Recap:** เมย์สรุปเฉพาะสิ่งที่ผู้เล่นทำจริงใน Flashback
  - พี่มาร์ชตรวจเช็กอัตโนมัติ: ถ้าขาดปิด Wi-Fi หรือหยุด Auto-Sync → ทักและเพิ่ม Task **เฉพาะข้อที่ขาด**; ถ้าทำครบแล้ว → ชมและปลดล็อกชั้นหนังสือ (หยิบเต่าดำ + `EV-01` → ทำ Forensic Image → เข้า Scene 5) ทันที
- **นำมาแทนที่อะไร:** แทนที่บทสนทนาเส้นตรงแบบตายตัวใน Scene 4 เดิมที่บังคับให้ผู้เล่นไปปิด Wi-Fi/Auto-Sync ซ้ำแม้เคยทำมาแล้ว
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/world_scenes/scene_04_investigation_intro/scene_04_investigation_intro.gd`
  - `game_client/ui/os_simulation/phone_panel_investigation.gd`
- **Acceptance Criteria:**
  - ทดสอบครบทั้ง 2 เส้นทาง: (A) ทำครบใน Flashback → พี่มาร์ชชมและปลดล็อกเต่าดำทันที, (B) ลืมทำบางข้อ → พี่มาร์ชทักเฉพาะข้อที่ขาดและปลดล็อกเมื่อทำครบ

---

#### Issue #11: `[Act 3B] Scene 6 Non-Linear Case Board + On-Demand 3-Tier Hints`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-scene6-caseboard`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างโครงสร้าง Case Board 3 คำถามหลัก (Q1 Hash | Q2 Timeline & Typosquatting | Q3 Macro & Decode)** ที่ผู้เล่นทำ **สลับลำดับได้อย่างอิสระ (Non-Linear)**
  - **สร้างช้อยส์ยืนยันเหตุผล 1 คลิก** หลังปักหมุด Q2/Q3 (พร้อม Feedback เชิงเหตุผลเมื่อเลือกผิด โดยไม่เฉลยทันที)
  - **สร้างระบบ On-Demand 3-Tier Hint** ผ่านปุ่ม `ขอคำใบ้พี่มาร์ช` (Tier 1 แนวคิด → Tier 2 ชี้แหล่ง → Tier 3 วิธีทำ) พร้อมเก็บ `hint_tier_reached`
  - ย้าย T12 Persistence ออกจาก Scene 6 และปิดท้ายซีนด้วยช่วงพักสั้น 2–3 บรรทัดก่อนไป Scene 7
- **นำมาแทนที่อะไร:**
  - **แทนที่การบังคับเส้นตรงทีละขั้น 1→6** ที่ให้พี่มาร์ชสั่งคำสั่ง/ชื่อไฟล์ตรงๆ
  - **ลบและแทนที่ Idle Auto-Hint (20วิ/35วิ) และไฟกระพริบอัตโนมัติ** ที่ทำให้ผู้เล่นกดตามโดยไม่ได้คิด
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.gd`
  - `game_client/ui/os_simulation/phone_panel_taodam.gd`
  - `game_client/ui/os_simulation/Application/inspector_app.gd`
- **Acceptance Criteria:**
  - ไข Q1, Q2, Q3 สลับลำดับกันได้จริง; ถ้าข้าม Q1 แล้วทำ Q2–Q3 ครบ เมย์จะเตือนเรื่อง Chain of Custody
  - ไม่มี Auto-Hint หรือไฟกระพริบเด้งเอง; กดขอคำใบ้ไล่ระดับ Tier 1→2→3 ได้จริงและส่ง `hint_tier_reached` ลง Telemetry

---

#### Issue #12: `[Act 4A/4B] Scene 7A Hands-on Safe Mode Cleanup (T12) & 7B State-Aware Hint (T13)`
- **ประเภทงาน:** `งานสร้างใหม่ + แก้ไข (Create + Modify)`
- **Branch แนะนำ:** `feat/v2-scene7-safemode`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้างโหมด Safe Mode Reboot บน Desktop PC ของเมย์** (Normal Mode ลบ `Office_Update_Helper.dat` ไม่ได้ → ขึ้น `Access Denied`; รีบูตเข้า Safe Mode จอเปลี่ยนโทนเข้มพร้อมลายน้ำ `Safe Mode` และหยุดโปรเซส)
  - **สร้างแอปใหม่ `TaskSchedulerApp`** (`task_scheduler_app.gd`) ให้ผู้เล่นกด Disable & Delete Scheduled Task `Office_Update_Helper` จริง + กักกัน `Office_Update_Helper.dat` (บันทึก Telemetry `T12` และ Error Patterns)
  - **สร้าง State-Aware On-Demand Hint ใน Scene 7B** ที่รู้ขั้นตอนย่อยปัจจุบัน 5 ระดับ (Safe Mode → เปิด GG Disk → กดนาฬิกา → เลือก `v2: 18:55` → เปิดโฟลเดอร์/MS Word)
- **นำมาแทนที่อะไร:**
  - **แทนที่ด่านเรียงการ์ดข้อความ 7 ข้อ (`Puzzle_Persistence_Order`)** ที่ผู้เล่นมองไม่เห็นภาพ ให้กลายเป็นการลงมือตัดวงจรจริงที่เห็นมัลแวร์โต้กลับ
  - **แทนที่คำใบ้แบบตายตัว (Static Hint) ใน Scene 7** ที่เดิมไม่ตอบสนองตามความก้าวหน้าจริง
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`
  - `game_client/scenes/scene_07_recovery/Scene_07_Recovery.tscn`
  - **ไฟล์ใหม่:** `game_client/ui/os_simulation/Application/task_scheduler_app.gd`
- **Acceptance Criteria:**
  - ลองลบไฟล์ใน Normal Mode โดนบล็อกจริง, รีบูต Safe Mode → ลบ Task → กักกันไฟล์ผ่านและบันทึก `T12`
  - คำใบ้ใน 7A และ 7B เปลี่ยนตรงตามสถานะย่อยปัจจุบัน 100%

---

#### Issue #13: `[Act 4C] Visual Circuit Breaker Post-Test Component (T14 / T15)`
- **ประเภทงาน:** `งานสร้างใหม่ (Create)`
- **Branch แนะนำ:** `feat/v2-circuit-breaker`
- **Feature ที่สร้าง/ปรับ:**
  - **สร้าง Standalone Puzzle Scene ใหม่ `VisualCircuitBreakerPuzzle`** (`visual_circuit_breaker_puzzle.gd` + `.tscn`)
  - แสดงแผนผังวงจรมัลแวร์ 5 โหนดเชื่อมด้วยเส้นไฟสีแดง/เขียว: `[Entry Vector]` → `[OS Boot / Safe Mode]` → `[Scheduled Task]` → `[Payload FILE_WIPE & Auto-Sync]` → `[Clean Restore < 19:02]`
  - คลิกผิดลำดับ → เส้นไฟดีดกลับพร้อมเหตุผลสั้น 1 บรรทัดและบันทึก Misconception
  - ตัดวงจรสำเร็จ → คำนวณ `posttest_score` (0–10) จากความแม่นยำครั้งแรกและเวลาคิด แล้ว emit `circuit_completed(posttest_score, metrics)`
- **นำมาแทนที่อะไร:** **แทนที่ข้อสอบ Post-test แบบเขียนรายงานยาว (`Puzzle_Last_Boss_Summary` / `incident_report_puzzle.gd`)** ที่ผู้เล่นอ่านแล้วเหนื่อยล้า เปลี่ยนเป็นการวัด Transfer of Learning แบบภาพใน ~1 นาที
- **ไฟล์ที่เป็นเจ้าของ (Exclusive):**
  - **ไฟล์ใหม่:** `game_client/ui/puzzles/visual_circuit_breaker_puzzle.gd`
  - **ไฟล์ใหม่:** `game_client/ui/puzzles/visual_circuit_breaker_puzzle.tscn`
- **Acceptance Criteria:**
  - รันทดสอบฉากเดี่ยวได้สมบูรณ์ ตัดครบทั้ง 5 โหนดได้, กดผิดลำดับดีดกลับพร้อมคำอธิบายถูกต้อง, ส่ง `posttest_score` และ `metrics` ครบถ้วน

---

### ✅ Wave 2 — Final Integration & End-to-End QA (ทำหลัง Wave 1 Merge ครบ)

#### Issue #14: `[Integration & QA] Wire Visual Circuit Breaker into Scene 7 + E2E Verification`
- **ประเภทงาน:** `งานแก้ + ทดสอบ (Modify & QA)`
- **Branch แนะนำ:** `feat/v2-integration-qa`
- **Feature ที่สร้าง/ปรับ:**
  - เชื่อม `VisualCircuitBreakerPuzzle` (`#13`) เข้ากับจุดเปิด **`MS Word`** ใน `Scene_07_Recovery.gd`
  - ส่งค่า Baseline (`#9`) + `posttest_score` (`#13`) เข้า `ksa_evaluation.gd` เพื่อให้แชทเมย์–เมษาใน End Credit เลือกบทพูด 3×3 ได้ตรงตามพัฒนาการจริง (โดยไม่โชว์ตัวเลขคะแนน)
  - ทำการทดสอบ End-to-End ครบทุกซีนใน Godot + ตรวจภาพหน้าจอ + รัน `pytest`
- **นำมาแทนที่อะไร:** ปิดรอยต่อแทนการเรียก `incident_report_puzzle` เดิมใน Scene 7 และยืนยันความเข้ากันได้ทั้งระบบ
- **ไฟล์เป้าหมาย:**
  - `game_client/scenes/scene_07_recovery/Scene_07_Recovery.gd`
  - `game_client/ui/puzzles/ksa_evaluation.gd`
- **Acceptance Criteria:**
  - เล่นต่อเนื่องจาก `New Game` → `End Credit` ได้ไม่มี script error หรือโหนดขาด
  - `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` **ผ่านครบ 11/11**
