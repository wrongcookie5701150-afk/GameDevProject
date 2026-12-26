class_name KsaEvaluation
extends BasePuzzleUI

## Cinema End Credit & Live Morning-After-Presentation Chat Screen.
## - Pure black backdrop.
## - Right 1/3: In-game Gradient Chat Pane where Mesa & May chat live one bubble at a time
##   (branching across the 3x3 = 9 Pre-test vs Post-test score matrix without revealing numeric scores).
## - Left 2/3: Stays quiet/black during the chat; once the conversation ends, classic white-on-black
##   End Credits (starting from Game Title -> Purpose -> Creators -> Thanks) fade in and scroll upward.
## - Telemetry metrics (Pre/Post/KSA) are still silently submitted via BasePuzzleUI on Main Menu click.

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")

# Editable Credit Metadata (Thai-first with concise English role titles)
const GAME_TITLE_TEXT: String = "CyberSecurityGame"
const GAME_SUBTITLE_TEXT: String = "ปฏิบัติการสืบสวนมัลแวร์และกู้คืนรายงานคืนวิกฤต"

const CREDIT_PURPOSE_LINES: Array[String] = [
	"• เสริมสร้างความตระหนักรู้เกี่ยวกับภัยคุกคามไซเบอร์ เช่น Phishing, Typosquatting และ Macro Malware",
	"• ฝึกกระบวนการรับมือเหตุการณ์ (Incident Response) การแยกเครื่องตรวจสอบ (Isolation) และ Digital Forensics",
	"• ปลูกฝังแนวคิดการตัดวงจรฝังตัว (Persistence) และการสำรอง-กู้คืนข้อมูลตามหลัก 3-2-1 Backup Rule"
]

const CREDIT_TEAM_MEMBERS: Array[Dictionary] = [
	{
		"role": "Lead Developer & System Architect",
		"name": "นายฉัฐพล เลิศมงคลศุภชัย (66080502274)"
	},
	{
		"role": "Game Developer & UI/UX Designer",
		"name": "นางสาวพสชนัน ศรีธรรมมา (66080502263)"
	},
	{
		"role": "Game Artist & Visual Assets",
		"name": "นางสาวฐิติยา งามสอาด (66080502256)"
	}
]

const CREDIT_ADVISOR_NAME: String = "ดร. วุฒิพร เสือเมือง"
const CREDIT_UNIVERSITY_TH: String = "มหาวิทยาลัยเทคโนโลยีพระจอมเกล้าธนบุรี"

const CREDIT_TECH_LINES: Array[String] = [
	"Godot Engine 4.x (GDScript)",
	"Python FastAPI & Analytics Pipeline"
]

const CREDIT_MUSIC_LINES: Array[Dictionary] = [
	{
		"title": "\"Sleepy Cat\" & Sound Effects (Ringtone, Night Ambience, UI/Paper/Switch SFX)",
		"author": "Mixkit Free Stock Music & Sound Effects"
	},
	{
		"title": "\"Deep Haze\", \"Comfortable Mystery 2\", \"Inspired\"",
		"author": "Kevin MacLeod — incompetech.com (CC BY 4.0)"
	},
	{
		"title": "\"Chill Lofi Inspired\"",
		"author": "omfgdude — CC0 (OpenGameArt)"
	}
]

@onready var legacy_panel: Panel = get_node_or_null("Panel") as Panel
@onready var results_label: Label = get_node_or_null("Panel/Content/ResultsLabel") as Label
@onready var acknowledge_button: Button = get_node_or_null("Panel/Content/AcknowledgeButton") as Button

var _credit_root: Control = null
var _credit_stage: Control = null
var _credit_scroll: ScrollContainer = null
var _credit_vbox: VBoxContainer = null
var _credit_controls_bar: HBoxContainer = null
var _pause_scroll_btn: Button = null
var _main_menu_btn: Button = null

var _chat_pane_bg: TextureRect = null
var _chat_status_lbl: Label = null
var _chat_scroll: ScrollContainer = null
var _chat_list_vbox: VBoxContainer = null
var _skip_chat_btn: Button = null

var _credits_started: bool = false
var _credits_finished: bool = false
var _credit_scroll_paused: bool = false
var _credit_scroll_pos: float = 0.0
var _chat_reveal_running: bool = false
var _chat_advance_requested: bool = false
var _chat_reveal_skip_all: bool = false
var _chat_run_id: int = 0

func _ready() -> void:
	super._ready()
	if acknowledge_button and not acknowledge_button.pressed.is_connected(_on_acknowledge_pressed):
		acknowledge_button.pressed.connect(_on_acknowledge_pressed)
	_build_cinema_end_credit_ui()

func start_puzzle() -> void:
	super.start_puzzle()
	if has_node("/root/GlobalSettings") and GlobalSettings.has_method("play_bgm"):
		GlobalSettings.play_bgm("ending_warm", 0.5, 1.0)
	_reset_cinema_sequence()
	_refresh_results()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER]:
			if _chat_reveal_running:
				_chat_advance_requested = true
				get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible or not _credits_started or _credits_finished or _credit_scroll_paused or not is_instance_valid(_credit_scroll):
		return
	var vbar := _credit_scroll.get_v_scroll_bar()
	if not vbar:
		return
	var max_v: float = maxf(0.0, vbar.max_value - vbar.page)
	if max_v <= 2.0:
		return
	_credit_scroll_pos += 40.0 * delta
	if _credit_scroll_pos >= max_v:
		_credit_scroll_pos = max_v
		_credit_scroll.scroll_vertical = int(max_v)
		_credits_finished = true
		if is_instance_valid(_pause_scroll_btn):
			_pause_scroll_btn.text = "เล่นเครดิตซ้ำ"
		return
	_credit_scroll.scroll_vertical = int(clampf(_credit_scroll_pos, 0.0, max_v))

func validate_answer(answer: Variant) -> bool:
	return bool(answer)

func get_submission_metrics() -> Dictionary:
	_sync_stealth_baseline_if_needed()
	var summary: Dictionary = TelemetryManager.get_assessment_summary()
	return {
		"knowledge_score": int(summary.get("knowledge_score", 0)),
		"skills_score": int(summary.get("skills_score", 0)),
		"attitude_score": int(summary.get("attitude_score", 0)),
		"pretest_score": int(summary.get("pretest_score", 0)),
		"posttest_score": int(summary.get("posttest_score", 0)),
		"learning_gain": int(summary.get("learning_gain", 0)),
		"cause_analysis_score": int(summary.get("cause_analysis_score", 0)),
		"problem_solving_score": int(summary.get("problem_solving_score", 0)),
		"prevention_score": int(summary.get("prevention_score", 0)),
		"attempt_count": int(summary.get("attempt_count", 0)),
		"hints_used": int(summary.get("hints_used", 0))
	}

func _sync_stealth_baseline_if_needed() -> void:
	if TelemetryManager.pretest_score >= 0:
		return
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("get_baseline_score"):
		TelemetryManager.pretest_score = int(inv.playground_state.call("get_baseline_score"))

func _build_telemetry_param(
	is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param: AssessmentTelemetryParam = AssessmentTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = is_correct
	param.attempt_count = attempt_count
	param.hint_used = hint_used
	param.metrics = metrics.duplicate(true)
	param.assessment_type = "ksa_evaluation"
	param.sync_metrics()
	return param

func on_solve_success() -> void:
	if acknowledge_button:
		acknowledge_button.disabled = true
	if _main_menu_btn:
		_main_menu_btn.disabled = true

func _on_acknowledge_pressed() -> void:
	submit_puzzle(true)

# ---------------------------------------------------------------------------
# 3x3 Score-Tier Matrix (9 Context-Aware Morning-After-Presentation Dialogues)
# ---------------------------------------------------------------------------
static func _score_tier(score: int) -> String:
	if score >= 8:
		return "high"
	if score >= 5:
		return "mid"
	return "low"

static func build_morning_chat_script(pre_score: int, post_score: int) -> Array[Dictionary]:
	var pre_t: String = _score_tier(pre_score)
	var post_t: String = _score_tier(post_score)
	var key: String = pre_t + "_" + post_t

	var lines: Array[Dictionary] = [
		{
			"sender": "Mesa",
			"time": "09:42",
			"emotion": "smile",
			"text": "เย้!! พรีเซนต์จบซักที โล่งอกมากกก ขอบคุณนะเมย์ที่กู้ไฟล์แล้วปั่นรายงานแก้ให้ทันเมื่อคืน!"
		},
		{
			"sender": "May",
			"time": "09:42",
			"emotion": "tire",
			"text": "เกือบไม่รอดเหมือนกันเมษา เมื่อคืนไฟล์\nโดนมัลแวร์ป่วนจนแทบไม่ได้นอนเลย ฮ่าๆ"
		}
	]

	match key:
		"high_high":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "smile",
				"text": "อาจารย์ชมไม่ขาดปากเลยนะ! เธอนี่เก่งเสมอต้นเสมอปลายเลย คิดถูกแล้วที่โทรไปทวงงานเมื่อวาน!"
			})
			lines.append({
				"sender": "May",
				"time": "09:43",
				"emotion": "smile",
				"text": "ฮ่าๆ ก็มีพื้นฐานอยู่แล้ว บวกกับได้พี่มาร์ชช่วยไกด์ตอนตรวจเต่าดำด้วยแหละ รอดมาได้แบบสวยๆ!"
			})
		"low_high":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "shock",
				"text": "เมื่อกี้ตอนอาจารย์ถามเรื่องมัลแวร์กับ Backup 3-2-1 เธอตอบเป๊ะทุกคำเลย! ไปทำอะไรมาเนี่ย เก่งขึ้นในข้ามคืนเลยอย่างกับคนละคน!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "smile",
				"text": "ของจริงมันสอนเร็วกว่าในตำราเยอะเลยเมษา เจอมากับตัวทั้งคืน จำขึ้นใจทุกขั้นตอนเลยล่ะ!"
			})
		"mid_high":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "smile",
				"text": "โห พรีเซนต์รอบนี้เธอตอบคำถามอาจารย์แน่นมากเลยเมย์! ตอนเย็นยังดูลังเลอยู่เลย เช้านี้โปรสุดๆ!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "smile",
				"text": "ตอนไล่เช็ก Log บนเครื่องเต่าดำกับกู้ Backup มันเห็นภาพจริงหมดเลย พอมาเขียนรายงานเองก็ไหลลื่นเลย!"
			})
		"low_mid":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "smile",
				"text": "เก่งขึ้นเยอะเลยนะเมย์! ตอนเย็นยังตกใจทำอะไรไม่ถูกอยู่เลย เช้านี้พรีเซนต์ผ่านฉลุย จับทางเรื่องไซเบอร์ได้แล้วนะเนี่ย!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "smile",
				"text": "ดีขึ้นเยอะจริงๆ แหละ ถึงจะยังมีบางจุดต้องทวนอีกนิด แต่รอบหน้าไม่หลงกลโดเมนปลอมแน่นอน!"
			})
		"mid_mid":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "normal",
				"text": "พรีเซนต์ผ่านไปได้ด้วยดีเลยเมย์! เนื้อหารายงานโอเคตามมาตรฐานเลย ไว้วันหลังเรามาทวนเรื่องป้องกันแฮกเกอร์ด้วยกันอีกทีนะ"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "smile",
				"text": "ได้เลยเมษา อย่างน้อยรอบนี้เราก็รู้วิธีรับมือและกู้ไฟล์กลับมาส่งอาจารย์ทันเวลาเนอะ!"
			})
		"low_low":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "tired",
				"text": "ไม่เป็นไรนะเมย์ ถึงตอนตอบคำถามอาจารย์จะยังมีงงๆ บ้าง แต่ผ่านวิกฤตเมื่อคืนจนส่งงานทันก็เก่งมากแล้ว ไว้เย็นนี้มานั่งติวกันใหม่นะ!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "tire",
				"text": "ขอบคุณนะเมษา เมื่อคืนตื่นเต้นไปหน่อย เดี๋ยวจะกลับไปทวนโน้ตบนบอร์ดเรื่อง Backup กับมัลแวร์ให้แม่นกว่านี้!"
			})
		"high_mid":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "tired",
				"text": "พรีเซนต์ผ่านแล้วนะเมย์! แต่วันนี้ดูแอบล้าๆ ใช่มั้ย ตอนเย็นยังตอบเป๊ะอยู่เลย อย่าหักโหมจนเบลอนะเพื่อน!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "tire",
				"text": "แหะๆ เมื่อคืนนอนน้อยไปหน่อย สมองเริ่มเบลอตอนเขียนสรุป ขอกลับไปงีบเติมพลังก่อนนะ!"
			})
		"mid_low":
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "tired",
				"text": "เมย์จ๋า พรีเซนต์จบแล้วรีบกลับไปนอนเลยนะ! เมื่อกี้ตอนตอบคำถามดูง่วงจัด ส่งงานเสร็จแล้วพักผ่อนเยอะๆ นะ"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "tire",
				"text": "ง่วงจริงเมษา ตาจะปิดตั้งแต่ตอนเขียน Word แล้ว เดี๋ยวตื่นมาค่อยทวนสรุปอีกทีนะ!"
			})
		_: # high_low
			lines.append({
				"sender": "Mesa",
				"time": "09:43",
				"emotion": "shock",
				"text": "เมย์ไหวป่าวเนี่ย!? เมื่อเย็นยังเทพอยู่เลย สงสัยอดนอนสู้ไวรัสทั้งคืนจนสมองช็อตแล้วใช่มั้ย กลับห้องไปพักด่วนเลย!"
			})
			lines.append({
				"sender": "May",
				"time": "09:44",
				"emotion": "tire",
				"text": "สารภาพเลยว่าแบตหมดกลางอากาศตอนทำรายงาน! ขอไปชาร์จพลังก่อน แล้วค่อยกลับมาแก้มือ!"
			})

	lines.append({
		"sender": "Mesa",
		"time": "09:45",
		"emotion": "smile",
		"text": "ยังไงก็รอดแล้ว! เย็นนี้เดี๋ยวเราเลี้ยงชาบูฉลองจบโปรเจกต์นะ!"
	})
	lines.append({
		"sender": "May",
		"time": "09:45",
		"emotion": "smile",
		"text": "ดีลเลย! แต่ก่อนไปกิน ขอเช็ก Backup งานลง External Drive ก่อนนะ เข็ดแล้ว ฮ่าๆ"
	})
	return lines

# ---------------------------------------------------------------------------
# Cinema End Credit (Left 2/3 Black/White) + Gradient Chat Pane (Right 1/3)
# ---------------------------------------------------------------------------
func _build_cinema_end_credit_ui() -> void:
	if legacy_panel:
		legacy_panel.hide()
	if _credit_root and is_instance_valid(_credit_root):
		return

	_credit_root = Control.new()
	_credit_root.name = "CinemaEndCreditRoot"
	_credit_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credit_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_credit_root)

	# 1. Pure black cinema backdrop
	var black_bg := ColorRect.new()
	black_bg.name = "BlackBackdrop"
	black_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	black_bg.color = Color(0.0, 0.0, 0.0, 1.0)
	_credit_root.add_child(black_bg)

	# =====================================================================
	# LEFT 2/3: Cinema End Credit Stage (Black BG, Pure White Text, NO Scores!)
	# Starts hidden until the live morning chat finishes!
	# =====================================================================
	_credit_stage = Control.new()
	_credit_stage.name = "LeftCreditStage"
	_credit_stage.anchor_left = 0.0
	_credit_stage.anchor_top = 0.0
	_credit_stage.anchor_right = 0.61
	_credit_stage.anchor_bottom = 1.0
	_credit_stage.offset_left = 0.0
	_credit_stage.offset_top = 0.0
	_credit_stage.offset_right = 0.0
	_credit_stage.offset_bottom = 0.0
	_credit_stage.visible = false
	_credit_stage.modulate.a = 0.0
	_credit_root.add_child(_credit_stage)

	var left_margin := MarginContainer.new()
	left_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_margin.add_theme_constant_override("margin_left", 28)
	left_margin.add_theme_constant_override("margin_right", 28)
	left_margin.add_theme_constant_override("margin_top", 22)
	left_margin.add_theme_constant_override("margin_bottom", 18)
	_credit_stage.add_child(left_margin)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 12)
	left_margin.add_child(left_vb)

	var scroll_host := Control.new()
	scroll_host.name = "CreditScrollHost"
	scroll_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_host.clip_contents = true
	left_vb.add_child(scroll_host)

	_credit_scroll = ScrollContainer.new()
	_credit_scroll.name = "CreditScrollContainer"
	_credit_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_credit_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll_host.add_child(_credit_scroll)

	_credit_vbox = VBoxContainer.new()
	_credit_vbox.name = "CreditContentVBox"
	_credit_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credit_vbox.add_theme_constant_override("separation", 10)
	_credit_scroll.add_child(_credit_vbox)
	_populate_credits_content(_credit_vbox)

	# Smooth top & bottom cinema black fade masks so scrolling text never clips harshly
	var top_fade := TextureRect.new()
	top_fade.name = "TopFadeMask"
	top_fade.anchor_left = 0.0
	top_fade.anchor_top = 0.0
	top_fade.anchor_right = 1.0
	top_fade.anchor_bottom = 0.0
	top_fade.offset_bottom = 48.0
	top_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf_grad := Gradient.new()
	tf_grad.colors = PackedColorArray([Color(0, 0, 0, 1.0), Color(0, 0, 0, 0.0)])
	var tf_tex := GradientTexture2D.new()
	tf_tex.gradient = tf_grad
	tf_tex.fill_from = Vector2(0.5, 0.0)
	tf_tex.fill_to = Vector2(0.5, 1.0)
	top_fade.texture = tf_tex
	scroll_host.add_child(top_fade)

	var bot_fade := TextureRect.new()
	bot_fade.name = "BottomFadeMask"
	bot_fade.anchor_left = 0.0
	bot_fade.anchor_top = 1.0
	bot_fade.anchor_right = 1.0
	bot_fade.anchor_bottom = 1.0
	bot_fade.offset_top = -54.0
	bot_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bf_grad := Gradient.new()
	bf_grad.colors = PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 1.0)])
	var bf_tex := GradientTexture2D.new()
	bf_tex.gradient = bf_grad
	bf_tex.fill_from = Vector2(0.5, 0.0)
	bf_tex.fill_to = Vector2(0.5, 1.0)
	bot_fade.texture = bf_tex
	scroll_host.add_child(bot_fade)

	# Subtle bottom controls bar on left side
	_credit_controls_bar = HBoxContainer.new()
	_credit_controls_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_credit_controls_bar.add_theme_constant_override("separation", 16)
	left_vb.add_child(_credit_controls_bar)

	_pause_scroll_btn = Button.new()
	_pause_scroll_btn.text = "หยุดเลื่อน"
	_pause_scroll_btn.custom_minimum_size = Vector2(110, 30)
	_pause_scroll_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pause_scroll_btn.add_theme_font_override("font", FONT_THAI_REG)
	_pause_scroll_btn.add_theme_font_size_override("font_size", 11)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(1, 1, 1, 0.10)
	p_sb.border_width_left = 1
	p_sb.border_width_top = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.border_color = Color(1, 1, 1, 0.35)
	p_sb.corner_radius_top_left = 4
	p_sb.corner_radius_top_right = 4
	p_sb.corner_radius_bottom_left = 4
	p_sb.corner_radius_bottom_right = 4
	var p_sb_h := p_sb.duplicate() as StyleBoxFlat
	p_sb_h.bg_color = Color(1, 1, 1, 0.22)
	_pause_scroll_btn.add_theme_stylebox_override("normal", p_sb)
	_pause_scroll_btn.add_theme_stylebox_override("hover", p_sb_h)
	_pause_scroll_btn.add_theme_stylebox_override("pressed", p_sb_h)
	_pause_scroll_btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_pause_scroll_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	_pause_scroll_btn.pressed.connect(func() -> void:
		if _credits_finished:
			_credits_finished = false
			_credit_scroll_paused = false
			_credit_scroll_pos = 0.0
			if is_instance_valid(_credit_scroll):
				_credit_scroll.scroll_vertical = 0
			_pause_scroll_btn.text = "หยุดเลื่อน"
		else:
			_credit_scroll_paused = not _credit_scroll_paused
			_pause_scroll_btn.text = "เลื่อนต่อ" if _credit_scroll_paused else "หยุดเลื่อน"
	)
	_credit_controls_bar.add_child(_pause_scroll_btn)

	_main_menu_btn = Button.new()
	_main_menu_btn.name = "EndCreditMainMenuButton"
	_main_menu_btn.text = "กลับสู่หน้าหลัก (Main Menu)"
	_main_menu_btn.custom_minimum_size = Vector2(200, 30)
	_main_menu_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_main_menu_btn.add_theme_font_override("font", FONT_THAI)
	_main_menu_btn.add_theme_font_size_override("font_size", 12)
	var m_sb := StyleBoxFlat.new()
	m_sb.bg_color = Color(1, 1, 1, 0.16)
	m_sb.border_width_left = 1
	m_sb.border_width_top = 1
	m_sb.border_width_right = 1
	m_sb.border_width_bottom = 1
	m_sb.border_color = Color(1, 1, 1, 0.85)
	m_sb.corner_radius_top_left = 4
	m_sb.corner_radius_top_right = 4
	m_sb.corner_radius_bottom_left = 4
	m_sb.corner_radius_bottom_right = 4
	var m_sb_h := m_sb.duplicate() as StyleBoxFlat
	m_sb_h.bg_color = Color(1, 1, 1, 0.95)
	_main_menu_btn.add_theme_stylebox_override("normal", m_sb)
	_main_menu_btn.add_theme_stylebox_override("hover", m_sb_h)
	_main_menu_btn.add_theme_stylebox_override("pressed", m_sb_h)
	_main_menu_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_main_menu_btn.add_theme_color_override("font_hover_color", Color(0.05, 0.05, 0.05, 1))
	_main_menu_btn.add_theme_color_override("font_pressed_color", Color(0.05, 0.05, 0.05, 1))
	_main_menu_btn.pressed.connect(_on_acknowledge_pressed)
	_credit_controls_bar.add_child(_main_menu_btn)

	# =====================================================================
	# RIGHT 1/3: In-Game Gradient Chat Pane with Soft Feathered Left-Edge Blend into Black
	# =====================================================================
	var right_pane := Control.new()
	right_pane.name = "RightGradientChatPane"
	right_pane.anchor_left = 0.59
	right_pane.anchor_top = 0.0
	right_pane.anchor_right = 1.0
	right_pane.anchor_bottom = 1.0
	right_pane.offset_left = 0.0
	right_pane.offset_top = 0.0
	right_pane.offset_right = 0.0
	right_pane.offset_bottom = 0.0
	_credit_root.add_child(right_pane)

	# Smooth horizontal-diagonal blend: pure transparent black on left edge -> darkest slate at top-right!
	_chat_pane_bg = TextureRect.new()
	_chat_pane_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chat_pane_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chat_pane_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.08, 0.09, 0.12, 0.35),
		Color(0.18, 0.20, 0.24, 0.78),
		Color(0.11, 0.12, 0.15, 0.96)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.52, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.0, 0.62)
	gtex.fill_to = Vector2(1.0, 0.0)
	_chat_pane_bg.texture = gtex
	right_pane.add_child(_chat_pane_bg)

	# Extra vertical-left alpha feather so the entire left seam (including top-left) melts into #000000
	var left_feather := TextureRect.new()
	left_feather.name = "LeftBlackFeather"
	left_feather.anchor_left = 0.0
	left_feather.anchor_top = 0.0
	left_feather.anchor_right = 0.28
	left_feather.anchor_bottom = 1.0
	left_feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_feather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f_grad := Gradient.new()
	f_grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 1.0),
		Color(0.0, 0.0, 0.0, 0.65),
		Color(0.0, 0.0, 0.0, 0.0)
	])
	f_grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	var f_tex := GradientTexture2D.new()
	f_tex.gradient = f_grad
	f_tex.fill_from = Vector2(0.0, 0.5)
	f_tex.fill_to = Vector2(1.0, 0.5)
	left_feather.texture = f_tex
	right_pane.add_child(left_feather)

	var pane_margin := MarginContainer.new()
	pane_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane_margin.add_theme_constant_override("margin_left", 74)
	pane_margin.add_theme_constant_override("margin_right", 14)
	pane_margin.add_theme_constant_override("margin_top", 12)
	pane_margin.add_theme_constant_override("margin_bottom", 12)
	right_pane.add_child(pane_margin)

	var pane_vb := VBoxContainer.new()
	pane_vb.add_theme_constant_override("separation", 8)
	pane_margin.add_child(pane_vb)

	# Top bar matching PhonePanel's clean tab look
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	pane_vb.add_child(top_bar)

	var chat_tab := Label.new()
	chat_tab.text = "  Chat  "
	chat_tab.add_theme_font_override("font", FONT_THAI)
	chat_tab.add_theme_font_size_override("font_size", 14)
	chat_tab.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	var tab_sb := StyleBoxFlat.new()
	tab_sb.bg_color = Color(1.0, 1.0, 1.0, 0.24)
	tab_sb.content_margin_left = 10.0
	tab_sb.content_margin_right = 10.0
	tab_sb.content_margin_top = 4.0
	tab_sb.content_margin_bottom = 4.0
	chat_tab.add_theme_stylebox_override("normal", tab_sb)
	top_bar.add_child(chat_tab)

	var time_badge := Label.new()
	time_badge.text = "เช้าวันรุ่งขึ้น • หลังพรีเซนต์"
	time_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_badge.add_theme_font_override("font", FONT_THAI_REG)
	time_badge.add_theme_font_size_override("font_size", 11)
	time_badge.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.88))
	top_bar.add_child(time_badge)

	var tab_line := ColorRect.new()
	tab_line.custom_minimum_size = Vector2(0, 1)
	tab_line.color = Color(1.0, 1.0, 1.0, 0.50)
	pane_vb.add_child(tab_line)

	_chat_status_lbl = Label.new()
	_chat_status_lbl.text = "Mesa (เมษา)"
	_chat_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_chat_status_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_chat_status_lbl.add_theme_font_size_override("font_size", 11)
	_chat_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.88))
	pane_vb.add_child(_chat_status_lbl)

	_chat_scroll = ScrollContainer.new()
	_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_chat_scroll.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _chat_reveal_running:
				_chat_advance_requested = true
	)
	pane_vb.add_child(_chat_scroll)

	_chat_list_vbox = VBoxContainer.new()
	_chat_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_list_vbox.add_theme_constant_override("separation", 10)
	_chat_scroll.add_child(_chat_list_vbox)

	var chat_footer := HBoxContainer.new()
	chat_footer.add_theme_constant_override("separation", 6)
	chat_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	pane_vb.add_child(chat_footer)

	var hint_lbl := Label.new()
	hint_lbl.text = "คลิกแชท / [Space] เร่งข้อความ"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", FONT_THAI_REG)
	hint_lbl.add_theme_font_size_override("font_size", 10)
	hint_lbl.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94, 0.72))
	chat_footer.add_child(hint_lbl)

	_skip_chat_btn = Button.new()
	_skip_chat_btn.name = "SkipChatButton"
	_skip_chat_btn.text = "ข้ามแชท ⏭"
	_skip_chat_btn.custom_minimum_size = Vector2(78, 24)
	_skip_chat_btn.focus_mode = Control.FOCUS_NONE
	_skip_chat_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_chat_btn.add_theme_font_override("font", FONT_THAI_REG)
	_skip_chat_btn.add_theme_font_size_override("font_size", 10)
	var sk_sb := StyleBoxFlat.new()
	sk_sb.bg_color = Color(1, 1, 1, 0.14)
	sk_sb.border_color = Color(1, 1, 1, 0.38)
	sk_sb.set_border_width_all(1)
	sk_sb.set_corner_radius_all(4)
	sk_sb.content_margin_left = 8.0
	sk_sb.content_margin_right = 8.0
	var sk_sb_h := sk_sb.duplicate() as StyleBoxFlat
	sk_sb_h.bg_color = Color(1, 1, 1, 0.28)
	_skip_chat_btn.add_theme_stylebox_override("normal", sk_sb)
	_skip_chat_btn.add_theme_stylebox_override("hover", sk_sb_h)
	_skip_chat_btn.add_theme_stylebox_override("pressed", sk_sb_h)
	_skip_chat_btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 0.95))
	_skip_chat_btn.pressed.connect(func() -> void:
		_chat_reveal_skip_all = true
		_chat_advance_requested = true
		_skip_chat_btn.hide()
	)
	chat_footer.add_child(_skip_chat_btn)

func _add_credit_divider(container: VBoxContainer) -> void:
	var sp_top := Control.new()
	sp_top.custom_minimum_size = Vector2(0, 18)
	container.add_child(sp_top)
	var center := CenterContainer.new()
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(180, 1)
	line.color = Color(0.65, 0.82, 1.0, 0.28)
	center.add_child(line)
	container.add_child(center)
	var sp_bot := Control.new()
	sp_bot.custom_minimum_size = Vector2(0, 14)
	container.add_child(sp_bot)

func _add_credit_section_header(container: VBoxContainer, title_text: String) -> void:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", FONT_THAI)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	container.add_child(lbl)

func _populate_credits_content(container: VBoxContainer) -> void:
	# Starting spacer so credits glide smoothly upward from below the fold
	var start_pad := Control.new()
	start_pad.custom_minimum_size = Vector2(0, 290)
	container.add_child(start_pad)

	var gt := Label.new()
	gt.text = GAME_TITLE_TEXT
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gt.add_theme_font_override("font", FONT_MONO)
	gt.add_theme_font_size_override("font_size", 28)
	gt.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	container.add_child(gt)

	var gs := Label.new()
	gs.text = GAME_SUBTITLE_TEXT
	gs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gs.add_theme_font_override("font", FONT_THAI)
	gs.add_theme_font_size_override("font_size", 13)
	gs.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 0.95))
	container.add_child(gs)

	# 1. จุดประสงค์ของเกม
	_add_credit_divider(container)
	_add_credit_section_header(container, "จุดประสงค์ของเกม")
	for p_line: String in CREDIT_PURPOSE_LINES:
		var lbl := Label.new()
		lbl.text = p_line
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", FONT_THAI_REG)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96, 0.92))
		container.add_child(lbl)

	# 2. คณะผู้จัดทำ (Role สีฟ้าอ่อน -> ชื่อ-นามสกุล สีขาวชัด)
	_add_credit_divider(container)
	_add_credit_section_header(container, "คณะผู้จัดทำ")
	for member: Dictionary in CREDIT_TEAM_MEMBERS:
		var m_box := VBoxContainer.new()
		m_box.add_theme_constant_override("separation", 2)
		var role_lbl := Label.new()
		role_lbl.text = str(member.get("role", ""))
		role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		role_lbl.add_theme_font_override("font", FONT_MONO)
		role_lbl.add_theme_font_size_override("font_size", 11)
		role_lbl.add_theme_color_override("font_color", Color(0.56, 0.84, 1.0, 0.96))
		m_box.add_child(role_lbl)

		var name_lbl := Label.new()
		name_lbl.text = str(member.get("name", ""))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_override("font", FONT_THAI)
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		m_box.add_child(name_lbl)

		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		m_box.add_child(gap)
		container.add_child(m_box)

	# 3. อาจารย์ผู้สอน / ที่ปรึกษา & มหาวิทยาลัย
	_add_credit_divider(container)
	_add_credit_section_header(container, "อาจารย์ผู้สอน / ที่ปรึกษา")
	var adv_lbl := Label.new()
	adv_lbl.text = CREDIT_ADVISOR_NAME
	adv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adv_lbl.add_theme_font_override("font", FONT_THAI)
	adv_lbl.add_theme_font_size_override("font_size", 15)
	adv_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	container.add_child(adv_lbl)

	var uni_lbl := Label.new()
	uni_lbl.text = CREDIT_UNIVERSITY_TH
	uni_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uni_lbl.add_theme_font_override("font", FONT_THAI_REG)
	uni_lbl.add_theme_font_size_override("font_size", 13)
	uni_lbl.add_theme_color_override("font_color", Color(0.86, 0.91, 0.98, 0.95))
	container.add_child(uni_lbl)

	# 4. เครื่องมือและเทคโนโลยีที่ใช้
	_add_credit_divider(container)
	_add_credit_section_header(container, "เครื่องมือและเทคโนโลยีที่ใช้")
	for tech_line: String in CREDIT_TECH_LINES:
		var t_lbl := Label.new()
		t_lbl.text = tech_line
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_override("font", FONT_THAI_REG)
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 0.92))
		container.add_child(t_lbl)

	# 5. ดนตรีประกอบ (Music Credits)
	_add_credit_divider(container)
	_add_credit_section_header(container, "ดนตรีประกอบ (Music Credits)")
	for m_entry: Dictionary in CREDIT_MUSIC_LINES:
		var mus_box := VBoxContainer.new()
		mus_box.add_theme_constant_override("separation", 1)
		var mt_lbl := Label.new()
		mt_lbl.text = str(m_entry.get("title", ""))
		mt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mt_lbl.add_theme_font_override("font", FONT_THAI)
		mt_lbl.add_theme_font_size_override("font_size", 12)
		mt_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 0.96))
		mus_box.add_child(mt_lbl)

		var ma_lbl := Label.new()
		ma_lbl.text = str(m_entry.get("author", ""))
		ma_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ma_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ma_lbl.add_theme_font_override("font", FONT_THAI_REG)
		ma_lbl.add_theme_font_size_override("font_size", 11)
		ma_lbl.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90, 0.88))
		mus_box.add_child(ma_lbl)
		container.add_child(mus_box)

	# Final Closing Card (scroll settles cleanly here and holds!)
	_add_credit_divider(container)
	var end_sp := Control.new()
	end_sp.custom_minimum_size = Vector2(0, 26)
	container.add_child(end_sp)

	var thx_title := Label.new()
	thx_title.text = "ขอบคุณที่ร่วมเล่นและเรียนรู้ไปด้วยกัน"
	thx_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thx_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thx_title.add_theme_font_override("font", FONT_THAI)
	thx_title.add_theme_font_size_override("font_size", 16)
	thx_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	container.add_child(thx_title)

	var thx_sub := Label.new()
	thx_sub.text = "Stay Safe, Verify Domains,\nand Always Keep a 3-2-1 Backup."
	thx_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thx_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thx_sub.add_theme_font_override("font", FONT_MONO)
	thx_sub.add_theme_font_size_override("font_size", 13)
	thx_sub.add_theme_color_override("font_color", Color(0.56, 0.86, 1.0, 0.95))
	container.add_child(thx_sub)

	var bot_pad := Control.new()
	bot_pad.custom_minimum_size = Vector2(0, 165)
	container.add_child(bot_pad)

func _create_chat_card_row(entry: Dictionary) -> Control:
	var sender: String = str(entry.get("sender", "Mesa"))
	var time_str: String = str(entry.get("time", "09:42"))
	var body_text: String = str(entry.get("text", ""))
	var emo: String = str(entry.get("emotion", "smile"))
	var is_may: bool = sender.to_lower() == "may"

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)

	var avatar: TextureRect = EmotionAvatarClass.new(sender, emo, Vector2(46, 56))

	# Match PhonePanelController dark rounded card style
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.14, 0.15, 0.17, 0.94)
	csb.corner_radius_top_left = 8
	csb.corner_radius_top_right = 8
	csb.corner_radius_bottom_left = 8
	csb.corner_radius_bottom_right = 8
	csb.content_margin_left = 10.0
	csb.content_margin_right = 10.0
	csb.content_margin_top = 7.0
	csb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", csb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var name_lbl := Label.new()
	name_lbl.text = "May" if is_may else "Mesa"
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_override("font", FONT_THAI)
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.96))
	hdr.add_child(name_lbl)

	var time_lbl := Label.new()
	time_lbl.text = time_str
	time_lbl.add_theme_font_override("font", FONT_THAI_REG)
	time_lbl.add_theme_font_size_override("font_size", 10)
	time_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 0.82))
	hdr.add_child(time_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1.0, 1.0, 1.0, 0.16)
	vb.add_child(sep)

	var body_lbl := Label.new()
	body_lbl.text = body_text
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_override("font", FONT_THAI_REG)
	body_lbl.add_theme_font_size_override("font_size", 12)
	body_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
	vb.add_child(body_lbl)

	if is_may:
		row.add_child(avatar)
		row.add_child(card)
	else:
		row.add_child(card)
		row.add_child(avatar)
	return row

func _reset_cinema_sequence() -> void:
	_chat_run_id += 1
	_credits_started = false
	_credits_finished = false
	_credit_scroll_paused = false
	_credit_scroll_pos = 0.0
	_chat_reveal_running = false
	_chat_advance_requested = false
	_chat_reveal_skip_all = false
	if _skip_chat_btn:
		_skip_chat_btn.visible = true
	if _pause_scroll_btn:
		_pause_scroll_btn.text = "หยุดเลื่อน"
	if _credit_stage:
		_credit_stage.visible = false
		_credit_stage.modulate.a = 0.0
	if _credit_scroll:
		_credit_scroll.scroll_vertical = 0

func _refresh_results() -> void:
	_sync_stealth_baseline_if_needed()
	var summary: Dictionary = TelemetryManager.get_assessment_summary()
	var pre_score: int = int(summary.get("pretest_score", 0))
	var post_score: int = int(summary.get("posttest_score", 0))

	if _chat_list_vbox:
		for ch in _chat_list_vbox.get_children():
			ch.queue_free()
		var script_lines: Array[Dictionary] = build_morning_chat_script(pre_score, post_score)
		if visible:
			_stream_live_morning_chat(script_lines, _chat_run_id)

func _wait_skippable(seconds: float, run_id: int) -> bool:
	var elapsed: float = 0.0
	while elapsed < seconds:
		if not is_instance_valid(self) or run_id != _chat_run_id:
			return false
		if _chat_reveal_skip_all or _chat_advance_requested:
			_chat_advance_requested = false
			return true
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	return true

func _stream_live_morning_chat(lines: Array[Dictionary], run_id: int) -> void:
	_chat_reveal_running = true

	if not await _wait_skippable(0.55, run_id):
		return

	for i: int in range(lines.size()):
		if not is_instance_valid(self) or run_id != _chat_run_id:
			return
		var entry: Dictionary = lines[i]
		var sender: String = str(entry.get("sender", "Mesa"))
		var text_len: int = str(entry.get("text", "")).length()

		if not _chat_reveal_skip_all:
			if _chat_status_lbl:
				_chat_status_lbl.text = "%s กำลังพิมพ์..." % ("เมย์" if sender.to_lower() == "may" else "เมษา")
			if not await _wait_skippable(0.75, run_id):
				return

		var card_row: Control = _create_chat_card_row(entry)
		card_row.modulate.a = 0.0
		_chat_list_vbox.add_child(card_row)
		var pop_tw := create_tween()
		pop_tw.tween_property(card_row, "modulate:a", 1.0, 0.22)

		if not _chat_reveal_skip_all and has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_chat", 0.04, -5.0)

		if _chat_status_lbl:
			_chat_status_lbl.text = "Mesa (เมษา)"

		if _chat_scroll:
			await get_tree().process_frame
			if is_instance_valid(_chat_scroll):
				_chat_scroll.scroll_vertical = int(_chat_scroll.get_v_scroll_bar().max_value)

		# Give the player natural reading time based on bubble length before next message pops!
		if not _chat_reveal_skip_all:
			var read_pause: float = clampf(1.25 + float(text_len) * 0.018, 1.5, 2.8)
			if not await _wait_skippable(read_pause, run_id):
				return

	_chat_reveal_running = false
	if is_instance_valid(_skip_chat_btn):
		_skip_chat_btn.hide()
	if not await _wait_skippable(0.7, run_id):
		return
	_start_left_cinema_credits()

func _start_left_cinema_credits() -> void:
	if not is_instance_valid(_credit_stage):
		return
	_credits_started = true
	_credit_scroll_pos = 0.0
	if _credit_scroll:
		_credit_scroll.scroll_vertical = 0
	_credit_stage.visible = true
	_credit_stage.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_credit_stage, "modulate:a", 1.0, 0.9)
