# สารบัญซีน `.tscn` ทั้งหมดและจุด Trigger (คู่มือเปิดตกแต่งใน Godot 4 Editor — v2.1 UX & Theme Overhaul)

เอกสารนี้สรุปโครงซีน `.tscn` ทั้งหมดที่สร้างและอัปเกรดใน **v2.1 (14-Point UX, Pacing & Light/Dark Theme Overhaul)** เพื่อให้เปิดแต่ละไฟล์ใน **Godot 4 2D Editor** ย้ายตำแหน่ง ปรับขนาด เปลี่ยนสี/ฟอนต์/ภาพพื้นหลังตกแต่งต่อได้ทันทีภายใต้ความละเอียดโปรเจกต์ **`960 × 540`**

> **กฎสำคัญเวลาตกแต่งใน Godot Editor:**  
> - **ขนาดหน้าจอโปรเจกต์คือ `960 × 540`** — หน้าต่างป๊อปอัปทุกใบควรมีขนาดไม่เกิน **`880 × 480`** เพื่อไม่ให้ล้นขอบจอหรือยืดทับ Taskbar
> - **การแยกธีมชัดเจน:**
>   - **คอมหลักของเมย์ (`DesktopScreen`, `TaskScheduler`, `MalwareQuarantine`, `Puzzle_321_Backup`, `RecoveredFolder`, `WordIncidentFlowchart`)** ใช้ **โทนสว่าง (Windows Light Theme)** ตัดบนพื้นหลัง **Safe Mode สีดำ (`SafeModeDesktop`)**
>   - **โน้ตบุ๊กชมรม "เต่าดำ" (`NotebookScreen`, `ForensicCaseBoard`, `CMD`, `Inspector`, `Decoder`)** ใช้ **โทนมืด (Dark Forensic Theme)**
> - สามารถปรับ `StyleBoxFlat`, `Texture`, ฟอนต์, ขนาด และตำแหน่งได้อิสระ **เพียงห้ามเปลี่ยนชื่อโหนดที่มี `%UniqueName` และห้ามถอด Script ออกจาก Root ของซีน**

---

## 1. ตารางภาพรวมซีน `.tscn` สำหรับเปิดตกแต่งทั้งหมด (14 ซีนหลัก)

| ลำดับ | ไฟล์ `.tscn` | ธีม | หน้าที่ในเกม | ถูกวาง (Instantiate) ไว้ที่ไหน |
| :---: | :--- | :---: | :--- | :--- |
| **1** | `res://ui/overlays/cold_open_intro.tscn` | Dark Cyber Thriller | ฉากเปิดเรื่องระทึกขวัญเวลา `21:30 น.` (ไฟเตือนกระพริบ, เส้นสแกน, เสียงหัวใจเต้น, นาฬิกาย้อนเวลา `21:30 -> 20:15 -> 18:50`) | `Scene_01_Intro.tscn` (`%ColdOpenIntro`) |
| **2** | `res://scenes/scene_01_intro/Scene_01_Intro.tscn` | Night Bedroom + Light PC | คัตซีนเต็มรูปแบบ: รับสายเมษา -> เมย์เดินจากเตียงไปโต๊ะคอม (`MayWalkSprite`) -> เมาส์จำลอง (`%VirtualMouseCursor`) กดโหลด GG Disk, เปิด Macro พิมพ์รายงานใน MS Word, โดนล็อกไฟล์ + แถบเตือน Auto-Sync ซิงค์ไฟล์พังขึ้น Cloud | ซีนแรกหลังกด New Game จาก `MainMenu.tscn` |
| **3** | `res://ui/overlays/tutorial_prompt_overlay.tscn` | Sleek HUD | โหนดสอนปุ่มบังคับแบบแก้ไขแยกโหนดได้ (`%StepWalkNode` WASD, `%StepInteractNode` Spacebar, `%StepTabItemNode` Tab) | `Scene_02_Tutorial.tscn` (`%TutorialPromptOverlay`) |
| **4** | `res://ui/overlays/item_pickup_showcase.tscn` | Translucent Card | หน้าต่างโชว์ไอเทมขนาดใหญ่กลางจอ (`620 × 340`) ตอนหยิบไอเทมสำคัญ พร้อมกล่องอธิบาย **ความสามารถ / การใช้งาน** | `Scene_02_Tutorial.tscn` และ `Scene_04_Investigation_Intro.tscn` (`%ItemPickupShowcase`) |
| **5** | `res://ui/overlays/universal_item_panel.tscn` | Clean Item Bag | กระเป๋าไอเทมกลางกด **`[Tab]` เปิด/ปิดได้ตลอดทั้งเกมทุกซีน** (ดูคู่มือภาคสนาม, เช็กลิสต์บอร์ด, นามบัตรพี่มาร์ช, เต่าดำ, EV-01, โน้ตความรู้ + ปุ่ม `📞 โทรปรึกษาพี่มาร์ช`) | `Scene_02`, `Scene_03`, `Scene_04`, `Scene_06`, `Scene_07` (`%UniversalItemPanel`) |
| **6** | `res://ui/overlays/may_thought_bubble.tscn` | Soft Bubble | บับเบิลความคิดของเมย์ (`MayThoughtBubble`) เด้งใบ้เบาๆ ตามเวลาเมื่อผู้เล่นติดอยู่นาน โดยไม่ขัดจังหวะการเดิน/คลิก | `Scene_02`, `Scene_03`, `Scene_04`, `Scene_06`, `Scene_07` (`%MayThoughtBubble`) |
| **7** | `res://ui/overlays/cutscene_dialogue_box.tscn` | Story Dialogue | กล่องบทสนทนาช่วงคุย (`Dialogue Box`) แยกช่วงอ่านออกจากช่วงเล่นอย่างชัดเจน (คุยจบแล้วปิดหายไป ไม่รกจอ) | `Scene_01`, `Scene_04`, `Scene_06`, `Scene_07` (`%StoryDialogueBox`) |
| **8** | `res://ui/overlays/forensic_case_board.tscn` | Dark Forensic | กระดานสรุปคดี 3 คำถามบนเต่าดำ (`Q1 Hash`, `Q2 Timeline & Phishing`, `Q3 Macro & Payload`) สืบข้อไหนก่อนก็ได้ | `Scene_06_TaoDam_Investigation.tscn` (`%ForensicCaseBoard`) |
| **9** | `res://ui/overlays/evidence_deduction_modal.tscn` | Dark Forensic | ป๊อปอัปยืนยันข้อสันนิษฐาน 1 คลิก (`A / B / C`) เมื่อปักหมุดเบาะแสในแอป Inspector | `Scene_06_TaoDam_Investigation.tscn` (`%EvidenceDeductionModal`) |
| **10** | `res://ui/os_simulation/safe_mode_desktop.tscn` | **Safe Mode Black** | หน้าจอ Desktop พิเศษโหมด **Windows Safe Mode** (พื้นหลังดำ, ป้าย `Safe Mode` 4 มุมจอ, แถบสถานะ Safe Mode, ไอคอน 5 แอป, ปุ่ม `กระเป๋าไอเทม [Tab]` และ `ลุกจากคอม`) | `Scene_07_Recovery.tscn` (`%SafeModeDesktop`) |
| **11** | `res://ui/os_simulation/Application/task_scheduler_app.tscn` | **PC Light Theme** | หน้าต่าง **Task Scheduler** โทนสว่าง สำหรับปิดและลบงานฝังตัว `Office_Update_Helper` | `Scene_07_Recovery.tscn` (`%TaskSchedulerApp`) |
| **12** | `res://ui/os_simulation/Application/malware_quarantine_app.tscn` | **PC Light Theme** | หน้าต่าง **AppData & Quarantine** โทนสว่าง สำหรับกักกันและลบไฟล์ `Office_Update_Helper.dat` | `Scene_07_Recovery.tscn` (`%MalwareQuarantineApp`) |
| **13** | `res://ui/puzzles/Puzzle_321_Backup.tscn` | **PC Light Theme** | หน้าต่าง **GG Disk Cloud Version History & 3-2-1 Backup** โทนสว่าง (`820 × 444`) พร้อมหน้าต่างจำลองผลโทนสว่าง | `Scene_07_Recovery.tscn` (`%Puzzle_321_Backup`) |
| **14** | `res://ui/puzzles/word_incident_flowchart_puzzle.tscn` | **MS Word Light** | หน้าต่าง **MS Word Incident Response Flowchart** (`880 × 476` พอดีจอ `960 × 540`) แผนผัง 6 ช่อง + ทางแยกตัดสินใจ `<ถ้าสืบสวนเชิงลึก>` แยกฟอร์คและรวมฟอร์ค (Merge) | `Scene_07_Recovery.tscn` (`%WordIncidentFlowchartPuzzle`) |

---

## 2. รายละเอียดโหนด `%UniqueName` และจุด Trigger ตามลำดับเนื้อเรื่อง

### A. คัตซีนเปิดเรื่อง — `Scene_01_Intro.tscn` & `cold_open_intro.tscn`
* **`cold_open_intro.tscn`:**
  * `%AlertLed`, `%ScanlineBar`, `%TimestampLabel`, `%MysteryHeadlineLabel`, `%TraceLogLabel`, `%SpeakerAvatar`, `%SpeakerLabel`, `%SuspenseTextLabel`
  * `%RewindPanel`, `%RewindClockLabel`, `%RewindStatusLabel`: แสดงแอนิเมชันย้อนเวลา `21:30 น. -> 20:15 น. -> 18:50 น.`
  * **Trigger:** กด `Spacebar` / คลิกซ้าย เพื่อเลื่อนบทพูด หรือกด `Tab` ข้ามเข้าห้องนอน (`Scene_02_Tutorial`)
* **`Scene_01_Intro.tscn`:**
  * `MayOnBed` -> `MayWalkSprite` (`AnimatedSprite2D`): เดินจากเตียงไปหน้าโต๊ะคอม
  * `CutsceneDesktopScreen` (`desktop_screen.tscn`) + `%VirtualMouseCursor`: เมาส์เลื่อนคลิกโหลดโฟลเดอร์ `งานกลุ่ม`, เปิด `Report_Final.docx`, กด `EnableButton` เปิด Macro, พิมพ์เนื้อหารายงานอัตโนมัติ, กด `SaveButton`, โดนล็อกไฟล์พร้อมแบนเนอร์เตือน **Wi-Fi + Auto-Sync กำลังอัปโหลดไฟล์พังทับ Cloud**

### B. ห้องนอนช่วง Flashback & คอมหลัก — `Scene_02_Tutorial.tscn`, `room.tscn`, `Scene_03_Incident.tscn`
* **`room.tscn`:**
  * `RoomBounds` (`StaticBody2D`: `BottomWall`, `TopWall`, `LeftWall`, `RightWall`): กำแพงกันเดินทะลุออกนอกห้องทุกทิศทาง
* **`tutorial_prompt_overlay.tscn`:**
  * `%PromptAnchor` -> `%StepWalkNode` (`WASD`), `%StepInteractNode` (`Spacebar`), `%StepTabItemNode` (`Tab`) — ตกแต่งกรอบปุ่มแต่ละอันแยกกันใน Godot Editor ได้เลย
* **ตำแหน่งไอเทมในห้อง (`Scene_02_Tutorial`):**
  * **`NoteBoard` (`กระดานโน้ตบอร์ด`)**: หยิบ **`board_checklist`** (*ตารางงาน & เช็กลิสต์ฉุกเฉินบนบอร์ด*) -> เด้ง `%ItemPickupShowcase`
  * **`BookShelf` (`ชั้นหนังสือ`)**: หยิบ **`march_card`** (*นามบัตรพี่มาร์ช ชมรม Cybersecurity* — ไม่มีโพยคำแนะนำหลังนามบัตร) -> เด้ง `%ItemPickupShowcase`
  * **เงื่อนไขปลดล็อกปุ่ม `%BtnCallMarch` (`📞 โทรปรึกษาพี่มาร์ช`) ใน `%UniversalItemPanel`:** ต้องเจอนามบัตรพี่มาร์ชก่อน และเปิด `[Tab]` เลื่อนอ่านไอเทมที่เก็บมาครบ (หรือยืนรอหลังเก็บไอเทมครบจนบับเบิลความคิดเมย์เตือน) กดแล้วตัดเข้าสู่เวลาปัจจุบัน `21:30 น.` (`Scene_04`)

### C. ห้องนอนเวลาปัจจุบัน 21:30 & โน้ตบุ๊กเต่าดำ — `Scene_04_Investigation_Intro.tscn` & `Scene_06_TaoDam_Investigation.tscn`
* **`Scene_04_Investigation_Intro.tscn`:**
  * `%StoryDialogueBox`: เปิดฉากคุยสายโทรศัพท์กับพี่มาร์ช (*"ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช แต่หนู..."*) และพี่มาร์ชถามอย่างสมจริงว่าโน้ตบุ๊กชมรม **'เต่าดำ'** กับแฟลชไดรฟ์ยังอยู่ที่ห้องเมย์ไหม จบแล้วกล่องสนทนาปิดทันที
  * **`BookShelf` (`ชั้นหนังสือ`)**: หยิบ **`taodam_notebook`** + **`ev_drive`** -> เด้ง `%ItemPickupShowcase` อธิบายครั้งเดียวชัดเจนว่า **เต่าดำ** เป็นคอมสืบสวนที่อยู่ในสภาพแวดล้อม **Isolated** ตัดขาดอินเทอร์เน็ตภายนอก
  * **`Desktop` (`คอมหลัก`)**: กักกัน Wi-Fi / Auto-Sync (ถ้ายังไม่ได้ทำ) และสร้างสำเนา `EV-01` แบบ Read-Only
  * **`Notebook` (`เต่าดำบนโต๊ะ`)**: กดแล้ว **ข้ามเช็กลิสต์ซ้ำซ้อนของ Scene 5 เข้าสู่ `Scene_06_TaoDam_Investigation.tscn` ทันที**
* **`Scene_06_TaoDam_Investigation.tscn`:**
  * ซ่อนแผงแชทด้านขวาถาวรเพื่อให้พื้นที่สืบสวนบนเต่าดำโล่งเต็มตา; กด **`[Tab]`** (หรือปุ่ม `กระเป๋า [Tab]` บน Taskbar) เปิด `%UniversalItemPanel` ดูคู่มือภาคสนามได้ตลอดเวลา; กดปุ่ม `💡 นึกเบาะแส` เพื่อให้เมย์คิดทบทวนผ่าน `%MayThoughtBubble`; กด `Exit` ลุกกลับห้องนอนได้อิสระทุกเมื่อ

### D. Safe Mode คอมหลัก, Backup โทนสว่าง & MS Word Flowchart — `Scene_07_Recovery.tscn`
* **`safe_mode_desktop.tscn` (`%SafeModeDesktop`):**
  * `%SafeBackdrop`, `%CornerTopLeft`, `%CornerTopRight`, `%CornerBottomLeft`, `%CornerBottomRight` (`Safe Mode`), `%SafeBuildBanner`
  * ไอคอนบนจอ: `%IconTaskScheduler`, `%IconAppData`, `%IconGGDisk`, `%IconGroupFolder`, `%IconMSWord`
  * Taskbar: `%SafeTaskStatusPill`, `%BtnOpenItems` (`กระเป๋าไอเทม [Tab]`), `%BtnLeavePC` (`ลุกจากคอม` กลับห้องนอน `Scene_04` ได้อิสระตลอดเวลา!)
* **`word_incident_flowchart_puzzle.tscn` (`%WordIncidentFlowchartPuzzle`):**
  * `%WordWindowPanel` (ล็อกขนาด **`880 × 476`** อยู่กึ่งกลางจอ `960 × 540` ไม่มีทางยืดล้นจอ), `%ChoicePoolVBox`, `%FlowchartPageVBox`
  * ช่องวางการ์ดทั้ง **6 ช่อง (พร้อมทางแยก Decision Diamond `<ถ้าสืบสวนเชิงลึก>` แยกฟอร์ค & รวมฟอร์ค Merge)**:
    1. `%Slot1Containment` (กักกันเบื้องต้น: ตัด Wi-Fi & หยุด Cloud Auto-Sync)
    2. `%Slot2Triage` (ตรวจสอบประวัติเบื้องต้น: Event Viewer & ประวัติคลาวด์)
    3. `%Slot3AForensicImage` (กิ่งสืบสวน 3A: ทำสำเนา Read-Only ลง EV-01)
    4. `%Slot3BIsolatedLab` (กิ่งสืบสวน 3B: สืบสวนบนเต่าดำในสภาพแวดล้อมปิด)
    5. `%Slot4SafeModeCleanup` (หลังรวมฟอร์ค ขั้นที่ 4: เข้า Safe Mode -> ลบ Scheduled Task -> กักกันไฟล์ร้าย)
    6. `%Slot5Restore321` (ขั้นที่ 5: กู้ Snapshot สะอาด 18:55 ลงไดรฟ์แยกตามกฎ 3-2-1)
  * `%BtnResetFlow` (`ล้างจัดใหม่`), `%BtnCloseWord` (`✕`), และ **`%BtnSaveReport` (`💾 Save บันทึกรายงาน`)**: **Trigger จบเกม (`T14`)** ส่งเข้าฉาก **End Credit & แชทเช้าวันรุ่งขึ้นกับเมษา (`%KSA_Evaluation_UI` / `T15`)**
