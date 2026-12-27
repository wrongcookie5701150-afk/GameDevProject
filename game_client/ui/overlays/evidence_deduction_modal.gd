extends Control

## 1-Click Comprehension Confirmation Popup for Scene 6 Inspector Findings (Q2A, Q2B, Q3A).
## Verifies why the flagged evidence line matters before marking the sub-question solved.

signal deduction_confirmed(topic_id: String, wrong_attempts: int)
signal modal_cancelled(topic_id: String)

const DEDUCTION_TOPICS: Dictionary = {
	"Q2A": {
		"title": "ยืนยันข้อสันนิษฐาน - เวลาเริ่มเกิดเหตุ (Q2A)",
		"default_quote": "19:02:10 | 1 | WINWORD.EXE | Process start: WINWORD.EXE \"Report_Final.docx\"",
		"question": "ทำไมเวลา 19:02:10 น. จึงเป็นจุดเริ่มต้นของเหตุการณ์ติดมัลแวร์บนเครื่องเมย์?",
		"correct_index": 1,
		"choices": [
			"A. เป็นเวลาที่ไฟล์ถูกดาวน์โหลดลงโฟลเดอร์ Downloads ครั้งแรก",
			"B. เป็นวินาทีที่เปิดไฟล์ Report_Final.docx ด้วย Word ก่อนสคริปต์และ Scheduled Task จะทำงานตามมา",
			"C. เป็นเวลาที่ไฟล์ทั้งหมดในโฟลเดอร์งานถูกเขียนทับพร้อมกันตอน 21:21 น."
		],
		"wrong_feedback": {
			0: "ยังไม่ตรงกับหลักฐาน - ไฟล์ถูกสร้างใน Downloads ตอน 18:58:07 ซึ่งยังไม่ได้ถูกเปิดรันโค้ด",
			2: "ยังไม่ตรงกับหลักฐาน - ตอน 21:21:55 คือผลลัพธ์ปลายทางตอนมัลแวร์ลงมือทำลายไฟล์ ไม่ใช่จุดเริ่มติดเชื้อ"
		}
	},
	"Q2B": {
		"title": "ยืนยันข้อสันนิษฐาน - ต้นตอผู้ส่งไฟล์ปลอม (Q2B)",
		"default_quote": "18:58 | Report_Final.docx | mesasohot.sukj@universcity.example",
		"question": "จุดใดในบันทึกนี้ที่ยืนยันว่าผู้ส่งไฟล์ไม่ใช่บัญชีของเมษาตัวจริง?",
		"correct_index": 0,
		"choices": [
			"A. โดเมนสะกดเลียนแบบเป็น @universcity.example (มีตัว c เกินมา - Typosquatting)",
			"B. เพราะเป็นการแชร์ไฟล์นามสกุล .docx ผ่านระบบ Cloud Drive ในช่วงเย็น",
			"C. เพราะระบบ Auto-Sync ซิงค์ไฟล์ต่ออัตโนมัติในเวลา 19:10 น."
		],
		"wrong_feedback": {
			1: "ยังไม่ตรงกับหลักฐาน - การแชร์ไฟล์เอกสารบน Cloud เป็นเรื่องปกติ ลองสังเกตตัวสะกดโดเมนหลัง @",
			2: "ยังไม่ตรงกับหลักฐาน - Auto-Sync เป็นกลไกซิงค์ของเครื่องเมย์เอง ไม่ใช่ตัวบ่งชี้ผู้ส่งปลอม"
		}
	},
	"Q3A": {
		"title": "ยืนยันข้อสันนิษฐาน - พาหะแฝงในโครงสร้างเอกสาร (Q3A)",
		"default_quote": "[PACKAGE CONTENTS] -> word/vbaProject.bin",
		"question": "ทำไมการพบ word/vbaProject.bin ซ่อนอยู่ในไฟล์ Report_Final.docx จึงเป็นสัญญาณอันตราย?",
		"correct_index": 2,
		"choices": [
			"A. เป็นไฟล์เก็บตารางฟอนต์และสไตล์หน้ากระดาษที่ทำให้ไฟล์มีขนาดใหญ่ผิดปกติ",
			"B. เป็นไฟล์สำรองอัตโนมัติที่โปรแกรม Word สร้างขึ้นทุกครั้งที่กด Save",
			"C. เอกสาร .docx ปกติไม่ควรมีไบนารี VBA Macro แฝง ซึ่งสั่งรันโค้ดอัตโนมัติ (AutoOpen) เมื่อกด Enable Content"
		],
		"wrong_feedback": {
			0: "ยังไม่ตรงกับหลักฐาน - ข้อมูลฟอนต์และสไตล์เก็บใน fontTable.xml และ styles.xml ไม่ใช่ไฟล์ .bin",
			1: "ยังไม่ตรงกับหลักฐาน - เอกสาร .docx มาตรฐานจะไม่มีไบนารีโปรเจกต์ VBA ฝังอยู่ในโครงสร้างไฟล์"
		}
	}
}

@onready var backdrop_dim: ColorRect = %BackdropDim
@onready var modal_panel: PanelContainer = %ModalPanel
@onready var title_label: Label = %TitleLabel
@onready var evidence_quote_label: Label = %EvidenceQuoteLabel
@onready var question_label: Label = %QuestionLabel
@onready var btn_choice_a: Button = %BtnChoiceA
@onready var btn_choice_b: Button = %BtnChoiceB
@onready var btn_choice_c: Button = %BtnChoiceC
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_close: Button = %BtnClose

var _current_topic_id: String = ""
var _correct_index: int = 0
var _wrong_feedback_map: Dictionary = {}
var _wrong_attempts: int = 0

func _ready() -> void:
	if btn_choice_a and not btn_choice_a.pressed.is_connected(_on_choice_pressed.bind(0)):
		btn_choice_a.pressed.connect(_on_choice_pressed.bind(0))
	if btn_choice_b and not btn_choice_b.pressed.is_connected(_on_choice_pressed.bind(1)):
		btn_choice_b.pressed.connect(_on_choice_pressed.bind(1))
	if btn_choice_c and not btn_choice_c.pressed.is_connected(_on_choice_pressed.bind(2)):
		btn_choice_c.pressed.connect(_on_choice_pressed.bind(2))
	if btn_close and not btn_close.pressed.is_connected(cancel_modal):
		btn_close.pressed.connect(cancel_modal)

func open_for_topic(topic_id: String, evidence_quote: String = "") -> bool:
	var key: String = topic_id.to_upper()
	if not DEDUCTION_TOPICS.has(key):
		return false
	var cfg: Dictionary = DEDUCTION_TOPICS[key]
	_current_topic_id = key
	_correct_index = int(cfg.get("correct_index", 0))
	_wrong_feedback_map = (cfg.get("wrong_feedback", {}) as Dictionary).duplicate(true)
	_wrong_attempts = 0

	if title_label:
		title_label.text = str(cfg.get("title", "ยืนยันข้อสันนิษฐานหลักฐาน"))
	if evidence_quote_label:
		var clean_quote: String = evidence_quote.strip_edges()
		evidence_quote_label.text = clean_quote if not clean_quote.is_empty() else str(cfg.get("default_quote", ""))
	if question_label:
		question_label.text = str(cfg.get("question", ""))

	var choices: Array = cfg.get("choices", [])
	var buttons: Array[Button] = [btn_choice_a, btn_choice_b, btn_choice_c]
	for i: int in range(buttons.size()):
		var btn: Button = buttons[i]
		if btn:
			btn.disabled = false
			btn.text = str(choices[i]) if i < choices.size() else ""

	if feedback_label:
		feedback_label.text = ""
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.45, 1.0))

	show()
	move_to_front()
	return true

func get_current_topic_id() -> String:
	return _current_topic_id

func get_correct_choice_index() -> int:
	return _correct_index

func get_wrong_attempts() -> int:
	return _wrong_attempts

func select_choice(choice_index: int) -> bool:
	return _evaluate_choice(choice_index)

func _on_choice_pressed(choice_index: int) -> void:
	_evaluate_choice(choice_index)

func _evaluate_choice(choice_index: int) -> bool:
	if _current_topic_id.is_empty():
		return false

	if choice_index == _correct_index:
		var topic_done: String = _current_topic_id
		var attempts_taken: int = _wrong_attempts
		if feedback_label:
			feedback_label.text = "[OK] ข้อสันนิษฐานสอดคล้องกับหลักฐาน!"
			feedback_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.60, 1.0))
		hide()
		_current_topic_id = ""
		deduction_confirmed.emit(topic_done, attempts_taken)
		return true

	_wrong_attempts += 1
	var buttons: Array[Button] = [btn_choice_a, btn_choice_b, btn_choice_c]
	if choice_index >= 0 and choice_index < buttons.size() and buttons[choice_index]:
		buttons[choice_index].disabled = true

	var reason: String = str(_wrong_feedback_map.get(choice_index, "เหตุผลนี้ยังไม่สอดคล้องกับข้อมูลในบรรทัดหลักฐาน ลองพิจารณาอีกครั้ง"))
	if feedback_label:
		feedback_label.text = reason
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.45, 1.0))
	return false

func cancel_modal() -> void:
	var cancelled_topic: String = _current_topic_id
	hide()
	_current_topic_id = ""
	if not cancelled_topic.is_empty():
		modal_cancelled.emit(cancelled_topic)
