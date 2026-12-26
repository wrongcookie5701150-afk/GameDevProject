# แผนปรับโครงสร้าง UX, จังหวะการเล่น และ Theme สี (v2.1 Overhaul Plan)

## หลักการหลัก (Core Design Invariants)
1. **แบ่งช่วงคุย (Dialogue Box) กับช่วงเล่นเงียบ (Quiet Gameplay) ชัดเจนทั้งเกม:**
   - บทสนทนาเนื้อเรื่องใช้ `Dialogue Box` คุยรวดเดียวจบช่วงแล้วปิดหน้าต่าง
   - ตัดแผงแชทด้านขวาออกจากการเล่นปกติ
   - ปุ่ม **`[Tab]`** เปิด/ปิด **`Universal Item Panel` (`universal_item_panel.tscn`)** ได้ตลอดเวลาในทุกฉาก (ห้องนอน, คอมหลักของเมย์, เต่าดำ)
   - คำใบ้เมื่อติดนานๆ แสดงผ่าน **Bubble ความคิดของเมย์ (`may_thought_bubble.tscn`)**
   - **อิสระเต็มที่:** เข้า-ออกหน้าจอคอมพิวเตอร์หลักและเต่าดำได้ตลอดเวลาโดยสถานะไม่หาย
2. **แยก Theme สีตามอุปกรณ์ 100% (Viewport `960×540`):**
   - **คอมหลักของเมย์ (Normal / Backup / MS Word):** **Light Theme** โทนขาว-ฟ้าสว่าง
   - **คอมหลักใน Safe Mode (`safe_mode_desktop.tscn`):** **Safe Mode Theme** พื้นหลังดำ/เทาวินโดวส์ + ป้าย `Safe Mode` 4 มุมจอ + แถบสถานะชัดเจน
   - **โน้ตบุ๊กชมรม "เต่าดำ" (`Scene 6`):** **Dark Forensic Theme** ล้วน (ไม่มีซีนเช็กลิสต์ Isolate ซ้ำซ้อนใน Scene 5 — อธิบายรวดเดียวตอนหยิบเครื่อง)
3. **หน้าสรุปรายงานใน MS Word ตอนท้าย (`word_incident_flowchart_puzzle.tscn`):**
   - หน้าต่างโปรแกรม MS Word โทนสว่าง ล็อกขนาดพอดีจอ `960×540` (ไม่ยืดล้นจอ)
   - เป็นแผนผัง **Branching / Fork-Merge Incident Response Flowchart** (มีจุดตัดสินใจแยกกิ่งสืบสวน EV-01/เต่าดำ และรวมกิ่งเข้า Safe Mode -> ลบ Task/ไฟล์ -> กู้คืน 3-2-1 Snapshot `18:55`)
