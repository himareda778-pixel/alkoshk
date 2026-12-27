extends CanvasLayer
## ui.gd — كل النصوص العربية في اللعبة (RTL بخط عربي مرفق). الرسم في game.gd.

const C_TEXT := Color("#f7ecdc")
const C_DIM := Color("#9aa7bd")
const C_WARM := Color("#ffd39b")
const C_GOLD := Color("#ffc85e")

var fb: Font
var fr: Font

var score_num: Label
var score_cap: Label
var best_lbl: Label
var combo_lbl: Label
var level_lbl: Label
var mute_lbl: Label
var hud: Array = []

var bubbles: Array = []
var item_names: Array = []
var station_steps: Array = []

var menu: Array = []
var title_lbl: Label
var sub_lbl: Label
var desc_lbl: Label
var menu_best: Label
var menu_prompt: Label
var menu_keys: Label
var menu_hint: Label

var over: Array = []
var over_title: Label
var over_score: Label
var over_lines: Label
var over_prompt: Label

var pause: Array = []
var pause_title: Label
var pause_hint: Label


func _mk(text: String, pos: Vector2, sz: Vector2, fsize: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER, bold: bool = true, outline: int = -1) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", fb if bold else fr)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", maxi(3, int(fsize / 6.0)) if outline < 0 else outline)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.92))
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.size = sz
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l


func setup(font_bold: Font, font_reg: Font) -> void:
	fb = font_bold
	fr = font_reg
	layer = 5

	# ---------- HUD ----------
	score_cap = _mk("النقاط", Vector2(26, 624), Vector2(120, 18), 13, C_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	score_num = _mk("0", Vector2(22, 636), Vector2(200, 34), 30, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	best_lbl = _mk("", Vector2(150, 644), Vector2(220, 22), 14, C_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	combo_lbl = _mk("", Vector2(330, 634), Vector2(160, 30), 24, C_GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	level_lbl = _mk("", Vector2(870, 638), Vector2(220, 24), 15, C_DIM, HORIZONTAL_ALIGNMENT_RIGHT, false)
	mute_lbl = _mk("صامت", Vector2(540, 640), Vector2(200, 22), 14, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	hud = [score_cap, score_num, best_lbl, combo_lbl, level_lbl, mute_lbl]

	# ---------- أسامي الأغراض تحت العدّاد ----------
	var xs := [220.0, 480.0, 800.0, 1060.0]
	for i in range(4):
		var l := _mk("", Vector2(xs[i] - 80.0, 566.0), Vector2(160, 20), 15, Color("#e8d6ba"))
		item_names.append(l)
		var st := _mk("", Vector2(xs[i] - 94.0, 584.0), Vector2(188, 26), 18, Color("#ffd27a"))
		station_steps.append(st)

	# ---------- فقاعات الطلب (٤ خانات) ----------
	for i in range(4):
		var b := _mk("", Vector2(-400, -400), Vector2(112, 58), 22, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		b.visible = false
		bubbles.append(b)

	# ---------- شاشة البداية ----------
	title_lbl = _mk("الكشك", Vector2(0, 34), Vector2(1280, 140), 100, C_WARM)
	sub_lbl = _mk("شيفت الليل", Vector2(0, 178), Vector2(1280, 38), 28, C_TEXT)
	desc_lbl = _mk("الزباين جايين من كل ناحية، وكل واحد طالب حاجة وله صبر.\nادّيله الحاجة الصح بالمفتاح بتاعها قبل ما صبره يخلص.\nتلات زباين يمشوا زعلانين… والشيفت يخلص.", Vector2(140, 216), Vector2(1000, 128), 21, Color("#dfe6f2"), HORIZONTAL_ALIGNMENT_CENTER, false)
	menu_keys = _mk("1 شاي        2 ساندوتش        3 مياه        4 سيجارة", Vector2(0, 348), Vector2(1280, 32), 22, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	menu_best = _mk("", Vector2(0, 384), Vector2(1280, 28), 20, C_GOLD)
	menu_prompt = _mk("اضغط Enter", Vector2(0, 410), Vector2(1280, 40), 30, C_TEXT)
	menu_hint = _mk("Esc وقفة   ·   M صوت   ·   F11 شاشة كاملة", Vector2(0, 664), Vector2(1280, 26), 16, Color("#8a7a68"), HORIZONTAL_ALIGNMENT_CENTER, false)
	desc_lbl.add_theme_constant_override("line_spacing", -15)
	menu = [title_lbl, sub_lbl, desc_lbl, menu_keys, menu_best, menu_prompt, menu_hint]

	# ---------- شاشة النهاية ----------
	over_title = _mk("خلص الشيفت", Vector2(0, 188), Vector2(1280, 80), 60, C_WARM)
	over_score = _mk("", Vector2(0, 276), Vector2(1280, 54), 42, C_TEXT)
	over_lines = _mk("", Vector2(0, 338), Vector2(1280, 40), 21, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	over_prompt = _mk("Enter تلعب تاني", Vector2(0, 420), Vector2(1280, 40), 26, C_TEXT)
	over = [over_title, over_score, over_lines, over_prompt]

	# ---------- الوقفة ----------
	pause_title = _mk("وقفة", Vector2(0, 296), Vector2(1280, 80), 68, C_WARM)
	pause_hint = _mk("Esc تكمل", Vector2(0, 380), Vector2(1280, 36), 24, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	pause = [pause_title, pause_hint]

	hide_all()


func _show_group(g: Array, on: bool) -> void:
	for l in g:
		l.visible = on


func hide_all() -> void:
	_show_group(hud, false)
	_show_group(menu, false)
	_show_group(over, false)
	_show_group(pause, false)
	for b in bubbles:
		b.visible = false


func show_menu(best: int) -> void:
	hide_all()
	_show_group(menu, true)
	menu_best.text = ("أفضل نتيجة: %d" % best) if best > 0 else ""


func show_hud() -> void:
	hide_all()
	_show_group(hud, true)


func show_over(score: int, best: int, combo: int, is_new_best: bool) -> void:
	hide_all()
	_show_group(over, true)
	over_score.text = "نتيجتك: %d" % score
	var line := "أعلى كومبو: %d" % combo
	if is_new_best:
		line += "        رقم قياسي جديد!"
	else:
		line += "        أفضل نتيجة: %d" % best
	over_lines.text = line


func show_pause() -> void:
	_show_group(pause, true)


func hide_pause() -> void:
	_show_group(pause, false)


func set_hud(score: int, best: int, combo: int, level: int, muted: bool) -> void:
	score_num.text = str(score)
	best_lbl.text = ("أفضل: %d" % best) if best > 0 else ""
	if combo >= 2:
		combo_lbl.text = "×%d" % combo
		var s := 1.0 + clampf(float(combo) / 40.0, 0.0, 0.35)
		combo_lbl.pivot_offset = Vector2(0, 17)
		combo_lbl.scale = Vector2(s, s)
	else:
		combo_lbl.text = ""
	level_lbl.text = "مستوى %d" % level
	mute_lbl.visible = muted and score_cap.visible


func set_item_names(items: Array) -> void:
	for i in range(item_names.size()):
		var l: Label = item_names[i]
		l.text = String(items[i]["name"]) if i < items.size() else ""


func set_station_steps(labels: Array) -> void:
	for i in range(station_steps.size()):
		var l: Label = station_steps[i]
		if i < labels.size():
			l.text = String(labels[i])
			var txt := String(labels[i])
			if txt == "جاهز":
				l.add_theme_color_override("font_color", Color("#8ff0a8"))
			elif txt == "فاضي":
				l.add_theme_color_override("font_color", Color("#7d6d5c"))
			else:
				l.add_theme_color_override("font_color", Color("#ffd27a"))


func set_bubbles(list: Array) -> void:
	for i in range(bubbles.size()):
		var b: Label = bubbles[i]
		if i < list.size() and bool(list[i].get("visible", false)):
			var d: Dictionary = list[i]
			b.visible = true
			b.text = String(d.get("text", ""))
			b.position = Vector2(float(d["x"]) + 56.0, float(d["y"]))
			b.size = Vector2(104, 58)
			b.modulate = Color(1, 1, 1, float(d.get("alpha", 1.0)))
		else:
			b.visible = false
