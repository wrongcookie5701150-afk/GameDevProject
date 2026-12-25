# สารบัญซีน `.tscn` ใหม่ทั้งหมดและปุ่ม Trigger (คู่มือเปิดตกแต่งใน Godot 4 Editor — v2.0)

เอกสารนี้สรุปโครงซีน `.tscn` ทั้งหมดที่สร้างขึ้นสำหรับระบบ **v2.0 (Issues `#32`–`#35`)** เพื่อให้สามารถเปิดแต่ละไฟล์ใน **Godot 4 2D Editor** ย้ายตำแหน่ง ปรับขนาด เปลี่ยนกรอบ/สี/ฟอนต์/ภาพพื้นหลังตกแต่งความสวยงามต่อได้ทันที

> **กฎสำคัญเวลาตกแต่งใน Godot Editor:**  
> สามารถเปลี่ยนสี (`StyleBoxFlat` / `Texture`), ขนาด (`custom_minimum_size` / `offset_*`), ตำแหน่ง, ฟอนต์ และเพิ่มรูปตกแต่ง (`TextureRect` / `NinePatchRect`) ได้อย่างอิสระ **เพียงห้ามเปลี่ยนชื่อโหนดที่มีเครื่องหมาย `%UniqueName` (`Access as Unique Name`) และห้ามถอด Script ออกจาก Root ของซีนนั้น** เพื่อให้ Trigger เนื้อเรื่องและ Telemetry ทำงานต่อเนื่อง 100%

---

## 1. ตารางภาพรวมซีน `.tscn` ที่สร้างใหม่ทั้งหมด (8 ซีน)

| ลำดับ | ไฟล์ `.tscn` (คลิกเปิดใน Godot Editor) | หน้าที่ในเกม | ถูกวาง (Instantiate) ไว้ที่ไหน |
| :---: | :--- | :--- | :--- |
| **1** | `res://ui/overlays/forensic_case_board.tscn` | กระดานสรุปความคืบหน้าคดี 3 คำถาม (`Q1 Hash`, `Q2 Timeline & Phishing`, `Q3 Macro & Payload`) แบบไม่บังคับลำดับ | `Scene_06_TaoDam_Investigation.tscn` ใต้ `CanvasLayer` (`%ForensicCaseBoard`) |
| **2** | `res://ui/overlays/evidence_deduction_modal.tscn` | ป๊อปอัปช้อยส์ยืนยันความเข้าใจ 1 คลิก (`A / B / C`) หลังปักหมุดหลักฐานใน Inspector (`Q2A`, `Q2B`, `Q3A`) | `Scene_06_TaoDam_Investigation.tscn` ใต้ `CanvasLayer` (`%EvidenceDeductionModal`) |
| **3** | `res://ui/os_simulation/Application/safe_mode_status_bar.tscn` | แถบสถานะระบบด้านบนจอ PC ของเมย์ แสดง `Normal Mode (RUNNING)` vs `Safe Mode` + ลายน้ำมุมจอ + เมนูรีบูต | `Scene_07_Recovery.tscn` ใต้ `CanvasLayer` (`%SafeModeStatusBar`) |
| **4** | `res://ui/os_simulation/Application/task_scheduler_app.tscn` | หน้าต่างแอป **Task Scheduler** สำหรับค้นหา ปิดการทำงาน และลบงานฝังตัว `Office_Update_Helper` | `Scene_07_Recovery.tscn` ใต้ `CanvasLayer` (`%TaskSchedulerApp`) เปิดจากไอคอน `%TaskSchedulerIcon` |
| **5** | `res://ui/os_simulation/Application/malware_quarantine_app.tscn` | หน้าต่าง **AppData & Malware Quarantine** (`%APPDATA%\Microsoft\`) สำหรับกักกันและลบ `Office_Update_Helper.dat` | `Scene_07_Recovery.tscn` ใต้ `CanvasLayer` (`%MalwareQuarantineApp`) เปิดจากไอคอน `%QuarantineFolderIcon` |
| **6** | `res://ui/os_simulation/Application/recovered_folder_window.tscn` | หน้าต่างโฟลเดอร์ `D:\External\งานกลุ่ม` หลังกู้ Snapshot `18:55` แสดง 2 ไฟล์ที่กู้มาและเตือนว่ายังขาด `Report.docx` | `Scene_07_Recovery.tscn` ใต้ `CanvasLayer` (`%RecoveredFolderWindow`) เด้งหลังจบ Backup 3-2-1 หรือกดไอคอน `งานกลุ่ม` |
| **7** | `res://ui/puzzles/components/circuit_breaker_node.tscn` | การ์ดโหนดย่อย 1 จุดของวงจรมัลแวร์ (แสดงเลขลำดับ สถานะ `ACTIVE` สีแดง / `CUT` สีเขียว และปุ่มตัดวงจร) | ถูกวาง 5 อินสแตนซ์ (`%Node1EntryVector` .. `%Node5CleanRestore`) ใน `visual_circuit_breaker_puzzle.tscn` |
| **8** | `res://ui/puzzles/visual_circuit_breaker_puzzle.tscn` | ด่านสรุปปิดท้าย **Incident Circuit Breaker** (แทนข้อสอบ Post-test เดิม) แผนผัง 5 โหนดเชื่อมด้วยเส้นไฟ `Line2D` 4 เส้น | `Scene_07_Recovery.tscn` ใต้ `CanvasLayer` (`%VisualCircuitBreakerPuzzle`) เปิดเมื่อคลิก `MS Word` |

---

## 2. รายละเอียดปุ่มและโหนด `%UniqueName` ที่เป็นจุด Trigger ในแต่ละซีน

### A. Scene 6 — `Scene_06_TaoDam_Investigation.tscn`
* **`forensic_case_board.tscn`**
  * `%BoardPanel`, `%HeaderLabel`, `%ProgressLabel` (`สรุปคดี 0 / 3` → `3 / 3`)
  * `%BtnToggleCollapse` (`Button`): ย่อ/ขยายแถบ Case Board (`▲ ย่อ` / `▼ ขยาย`)
  * `%CardQ1Hash`, `%CardQ2TimelinePhishing`, `%CardQ3MacroPayload` (`PanelContainer`): คลิกที่การ์ดเพื่อเปิดแอปที่เกี่ยวข้องกับคำถามนั้นทันที (`CMD` / `Inspector` / `Decoder`) และเปลี่ยนสีสถานะ `? รอตรวจสอบ` → `◐ กำลังตรวจ...` → `✓ ไขแล้ว`
* **`evidence_deduction_modal.tscn`**
  * `%ModalPanel`, `%TitleLabel`, `%EvidenceQuoteLabel`, `%QuestionLabel`, `%FeedbackLabel`
  * `%BtnChoiceA`, `%BtnChoiceB`, `%BtnChoiceC` (`Button`): กดเลือกเหตุผล 1 คลิก — ถ้าผิดจะขึ้นคำอธิบายใน `%FeedbackLabel` โดยไม่เฉลย; ถ้าถูกจะส่ง signal `deduction_confirmed` เพื่อบันทึกผล `T06` / `T07` / `T09` และอัปเดต Case Board
  * `%BtnClose` (`Button`): ปิดป๊อปอัปกลับไปอ่านไฟล์หลักฐานต่อ
* **ปุ่มขอคำใบ้ & ปุ่มจบซีนใน `Scene_06`:**
  * ปุ่ม **`ขอคำใบ้พี่มาร์ช`** บน `PhonePanel` (`%PhonePanel`): ไล่คำใบ้ 3 ระดับ (`Tier 1 แนวคิด` → `Tier 2 แหล่งข้อมูล/คู่มือ Items` → `Tier 3 วิธีทำ`) ตามหัวข้อที่ยังติดอยู่
  * `%CompletionPanel` -> `%RecoveryButton` (`Button`): โผล่เมื่อไขครบ `Q1 + Q2 + Q3 (3/3)` กดเพื่อกลับห้องนอน (`Scene_04`) ไปกู้เครื่อง PC (`Scene_07`)

---

### B. Scene 7A & 7B — `Scene_07_Recovery.tscn`
* **ไอคอนใหม่บน Desktop (`%Phase7ADesktopIcons` ใน `Scene_07_Recovery.tscn`):**
  * `%TaskSchedulerIcon` (`Button`): เปิดหน้าต่าง `%TaskSchedulerApp`
  * `%QuarantineFolderIcon` (`Button`): เปิดหน้าต่าง `%MalwareQuarantineApp`
* **`safe_mode_status_bar.tscn`**
  * `%BarPanel`, `%StatusIndicatorDot`, `%ModeBadgeLabel`, `%SafeModeTintOverlay`, `%SafeModeCornerTopLeft`, `%SafeModeWatermark`
  * `%BtnRebootSafeMode` (`Button`) และ `%BtnBootMenu` -> `%BootMenuPopup` -> `%BtnConfirmSafeBoot` (`Button`): **Trigger ขั้นที่ 1 ของ Phase 7A** — รีบูตเครื่องเมย์เข้า `Safe Mode` เพื่อปลดล็อกโปรเซส `Office_Update_Helper`
* **`task_scheduler_app.tscn`**
  * `%WindowPanel`, `%HeaderBar` (ลากหน้าต่างได้), `%TaskListContainer`, `%SelectedTaskDetailLabel`, `%TaskStatusPanel`, `%TaskStatusLabel`, `%BtnClose`
  * `%RowBenignDefender`, `%RowBenignOneNote` (`Button`): รายการ Task ปกติของระบบ (กดลบจะขึ้นเตือนป้องกันการลบมั่ว)
  * `%RowMaliciousTask` (`Button`): รายการมัลแวร์ `Office_Update_Helper`
  * `%BtnDisableTask`, `%BtnDeleteTask` (`Button`): **Trigger ขั้นที่ 2 ของ Phase 7A** — หากอยู่ Normal Mode จะขึ้น `Access Denied`; เมื่ออยู่ใน Safe Mode กด `%BtnDeleteTask` จะถอนตัวตั้งเวลาปลุกสำเร็จ (`malicious_task_removed`)
* **`malware_quarantine_app.tscn`**
  * `%WindowPanel`, `%HeaderBar` (ลากหน้าต่างได้), `%PathAddressLabel`, `%SelectedFileLabel`, `%AlertBannerPanel`, `%AlertBannerLabel`, `%BtnClose`
  * `%FileRowSystemProtect`, `%FileRowTemplates` (`Button`): ไฟล์ระบบปกติ
  * `%FileRowMalware` (`Button`): ไฟล์เพย์โหลด `Office_Update_Helper.dat`
  * `%BtnQuarantineDelete` (`Button`): **Trigger ขั้นที่ 3 (จบ Phase 7A / ส่ง Telemetry `T12`)** — บล็อกถ้ายังอยู่ Normal Mode หรือยังไม่ลบ Scheduled Task; เมื่อทำตามลำดับครบจะกักกันสำเร็จ มอบโน้ต `note_persistence_stop` เข้าแท็บ `Items` และปลดล็อก `GG Disk` (Phase 7B)
* **`recovered_folder_window.tscn`**
  * `%WindowPanel`, `%HeaderBar`, `%CardPresentation`, `%CardNetworkDiagram`, `%MissingReportLabel`
  * `%BtnAcknowledge` (`Button`): ปิดหน้าต่างโฟลเดอร์ไปกดไอคอน `MS Word` บน Desktop เอง
  * `%BtnOpenWordNow` (`Button`): **Trigger ลัดเข้า Phase 7C** — เปิดด่าน `%VisualCircuitBreakerPuzzle` ทันที

---

### C. Scene 7C Post-test — `visual_circuit_breaker_puzzle.tscn` & `circuit_breaker_node.tscn`
* **`circuit_breaker_node.tscn` (การ์ดโหนดย่อย)**
  * `%NodeCardPanel`, `%StepNumberLabel`, `%StatusBadgeLabel`, `%StepTitleLabel`, `%StepSubLabel`
  * `%BtnAction` (`Button`): ปุ่มกดตัดวงจรประจำโหนดนั้น ส่ง `action_pressed(node_id)`
* **`visual_circuit_breaker_puzzle.tscn` (กระดานวงจรหลัก)**
  * `%BackdropDim`, `%MainWindowPanel`, `%HeaderTitleLabel`, `%HeaderSubtitleLabel`, `%ProgressCounterLabel` (`0 / 5` → `5 / 5`), `%FeedbackBanner`, `%FeedbackLabel`
  * เส้นไฟเชื่อมโหนด (`Line2D` ปรับจุด `points`, ความหนา `width`, สี ใน Godot 2D Editor ได้เลย):
    * `%Wire1To2`, `%Wire2To3`, `%Wire3To4`, `%Wire4To5`
  * โหนดทั้ง 5 จุด (ลากจัดวางตำแหน่งใน `%CircuitCanvas` ได้อิสระ; หากย้ายการ์ดแล้วอยากให้โค้ดลากเส้น `Line2D` ตามขอบการ์ดอัตโนมัติ สามารถติ๊ก `auto_route_wires_to_cards = true` ใน Inspector ของ `VisualCircuitBreakerPuzzle` ได้เลย!):
    1. `%Node1EntryVector` (`entry_vector`) — ทำเมื่อไหร่ก็ได้ก่อนข้อ 5
    2. `%Node2SafeMode` (`safe_mode`) — ต้องทำก่อนข้อ 3 และข้อ 4
    3. `%Node3ScheduledTask` (`scheduled_task`) — ต้องทำหลังข้อ 2 และก่อนข้อ 4
    4. `%Node4PayloadAndSync` (`payload_sync`) — ต้องทำหลังข้อ 3
    5. `%Node5CleanRestore` (`clean_restore`) — ต้องทำเป็นลำดับสุดท้ายหลังตัด 1–4 ครบ
  * `%BtnFinishContinue` (`Button`): โผล่เมื่อตัดครบ `5 / 5` (ส่ง Telemetry `T14` เรียบร้อย) กดเพื่อเข้าสู่ฉาก **End Credit & แชทเช้าวันรุ่งขึ้นกับเมษา (`KSA_Evaluation_UI` / `T15`)**
