extends RefCounted
## world.gd — رسم الشارع والكشك والعداد والأثر البصري. بياخد حالة اللعبة كمرجع ومش بيغيّرها.

const Art = preload("res://scripts/art.gd")

const C_WARM := Color("#ffb45e")
const C_WARM_HI := Color("#ffd9a0")


static func draw_background(g) -> void:
	g.draw_texture_rect(g.tex_sky, Rect2(0, 0, 1280, 480), false, Color.WHITE)
	# نجوم
	for s in g.stars:
		var a: float = float(s["a"]) * (0.62 + 0.38 * sin(float(g.t) * 1.5 + float(s["ph"])))
		g.draw_circle(s["p"], float(s["s"]), Color(1.0, 0.96, 0.86, a))
	# قمر
	var mc := Vector2(196, 96)
	Art.glow(g, g.tex_glow, mc, 110.0, Color(1.0, 0.92, 0.74, 0.13))
	g.draw_circle(mc, 23.0, Color("#f4e6c4"))
	g.draw_circle(mc + Vector2(-6, 5), 4.0, Color("#e6d3ab"))
	g.draw_circle(mc + Vector2(7, -6), 2.6, Color("#ead9b4"))
	g.draw_circle(mc + Vector2(4, 9), 2.0, Color("#ead9b4"))
	# ضباب دافي عند الأفق
	Art.glow(g, g.tex_glow, Vector2(640, 470), 620.0, Color(0.55, 0.34, 0.22, 0.10))
	Art.glow(g, g.tex_glow, Vector2(180, 466), 320.0, Color(0.60, 0.36, 0.20, 0.07))
	Art.glow(g, g.tex_glow, Vector2(1100, 466), 320.0, Color(0.60, 0.36, 0.20, 0.07))
	# عمارات
	for b in g.skyline:
		var bx: float = float(b["x"])
		var bw: float = float(b["w"])
		var bh: float = float(b["h"])
		var near: bool = bool(b["near"])
		var base_y := 486.0
		var top := base_y - bh
		var col := Art.C_BLDG_NEAR if near else Art.C_BLDG_FAR
		g.draw_rect(Rect2(bx, top, bw, bh), col)
		# سطوح
		g.draw_rect(Rect2(bx - 3.0, top, bw + 6.0, 5.0), col.lightened(0.06))
		if not near:
			for w in b["wins"]:
				var wp: Vector2 = Vector2(bx + float(w.x), top + float(w.y))
				var lit := 0.55 + 0.45 * sin(float(g.t) * 0.7 + wp.x * 0.3)
				g.draw_rect(Rect2(wp, Vector2(11, 15)), Color(Art.C_WIN_WARM.r, Art.C_WIN_WARM.g, Art.C_WIN_WARM.b, 0.72 * lit))
		else:
			for w in b["wins"]:
				var wp2: Vector2 = Vector2(bx + float(w.x), top + float(w.y))
				g.draw_rect(Rect2(wp2, Vector2(15, 19)), Color(0.55, 0.66, 0.85, 0.10))
		# تفاصيل سطح
		if not near:
			var rk: float = fmod(bx, 3.0)
			if rk < 1.0:
				g.draw_line(Vector2(bx + bw * 0.7, top), Vector2(bx + bw * 0.7, top - 26.0), col.lightened(0.08), 2.0)
				ci_dish(g, Vector2(bx + bw * 0.7, top - 30.0), 7.0, col.lightened(0.10))
			elif rk < 2.0:
				g.draw_rect(Rect2(bx + bw * 0.25, top - 16.0, 20.0, 15.0), col.lightened(0.07))
			else:
				g.draw_line(Vector2(bx + bw * 0.35, top), Vector2(bx + bw * 0.35, top - 20.0), col.lightened(0.08), 2.0)
				g.draw_line(Vector2(bx + bw * 0.35, top - 18.0), Vector2(bx + bw * 0.35 + 10.0, top - 18.0), col.lightened(0.08), 2.0)
		# خزان مية على السطح
		if near and bh > 240.0:
			g.draw_rect(Rect2(bx + bw * 0.3, top - 22.0, 26.0, 20.0), col.lightened(0.10))
			g.draw_line(Vector2(bx + bw * 0.3 + 13.0, top - 22.0), Vector2(bx + bw * 0.3 + 13.0, top - 34.0), col.lightened(0.10), 2.0)
	# مأذنة بعيدة
	var mx := 1122.0
	g.draw_rect(Rect2(mx, 120.0, 15.0, 370.0), Color("#0b1120"))
	g.draw_rect(Rect2(mx - 7.0, 300.0, 29.0, 8.0), Color("#0b1120"))
	Art.ellipse(g, Vector2(mx + 7.5, 118.0), 13.0, 15.0, Color("#0b1120"))
	g.draw_line(Vector2(mx + 7.5, 104.0), Vector2(mx + 7.5, 88.0), Color("#0b1120"), 2.0)


static func ci_dish(g, c: Vector2, r: float, col: Color) -> void:
	Art.ellipse(g, c, r, r * 0.55, col)
	Art.ellipse(g, c + Vector2(0, -1.0), r * 0.75, r * 0.40, col.lightened(0.06))


static func draw_street(g) -> void:
	# رصيف
	g.draw_rect(Rect2(0, 470, 1280, 118), Art.C_PAVE)
	for i in range(4):
		var y := 470.0 + float(i) * 33.0
		g.draw_line(Vector2(0, y), Vector2(1280, y), Color(0.13, 0.16, 0.21, 0.55), 1.0)
	for i in range(17):
		var x := float(i) * 80.0
		g.draw_line(Vector2(x, 470.0), Vector2(x - 26.0, 588.0), Color(0.11, 0.14, 0.19, 0.45), 1.0)
	# بروز الرصيف
	g.draw_rect(Rect2(0, 582, 1280, 8), Color("#1d232e"))
	g.draw_line(Vector2(0, 582), Vector2(1280, 582), Color(0.35, 0.30, 0.24, 0.35), 1.0)

	# عمود نور شمال
	_lamp(g, 104.0, 1.0)
	_lamp(g, 1176.0, -1.0)

	# قطة قاعدة
	var cat := Vector2(986, 578)
	g.draw_colored_polygon(PackedVector2Array([cat, cat + Vector2(0, -18), cat + Vector2(14, -18), cat + Vector2(16, 0)]), Color(0.05, 0.05, 0.07, 0.95))
	Art.ellipse(g, Vector2(cat.x + 7.0, cat.y - 20.0), 8.0, 7.0, Color(0.05, 0.05, 0.07, 0.95))
	g.draw_colored_polygon(PackedVector2Array([Vector2(cat.x + 1.0, cat.y - 26.0), Vector2(cat.x + 4.0, cat.y - 33.0), Vector2(cat.x + 7.0, cat.y - 25.0)]), Color(0.05, 0.05, 0.07, 0.95))
	g.draw_colored_polygon(PackedVector2Array([Vector2(cat.x + 9.0, cat.y - 25.0), Vector2(cat.x + 12.0, cat.y - 33.0), Vector2(cat.x + 14.0, cat.y - 26.0)]), Color(0.05, 0.05, 0.07, 0.95))
	g.draw_line(Vector2(cat.x + 16.0, cat.y - 2.0), Vector2(cat.x + 26.0, cat.y - 10.0), Color(0.05, 0.05, 0.07, 0.95), 2.5)
	g.draw_circle(Vector2(cat.x + 4.0, cat.y - 21.0), 1.2, Color(0.85, 0.80, 0.45, 0.9))
	g.draw_circle(Vector2(cat.x + 10.0, cat.y - 21.0), 1.2, Color(0.85, 0.80, 0.45, 0.9))

	# برواز الكشك: سقف + عمودين (إحنا جوه الكشك)
	g.draw_rect(Rect2(0, 0, 1280, 46), Color("#1b1008"))
	Art.vgrad(g, Rect2(0, 0, 1280, 46), Color("#0f0904"), Color("#2a1a10"))
	g.draw_line(Vector2(0, 46), Vector2(1280, 46), Color(0.72, 0.46, 0.24, 0.45), 2.0)
	# سلسلة لمبات صغيرة
	for i in range(23):
		var lx := 24.0 + float(i) * 56.0
		var sag := 7.0 + 5.0 * sin(float(i) * 0.8)
		var ly := 50.0 + sag
		Art.glow(g, g.tex_glow, Vector2(lx, ly + 4.0), 26.0, Color(1.0, 0.70, 0.34, 0.16))
		g.draw_circle(Vector2(lx, ly + 3.0), 3.4, Color(1.0, 0.88, 0.62, 0.92))
		g.draw_line(Vector2(lx, 46.0), Vector2(lx, ly + 1.0), Color(0.25, 0.18, 0.12, 0.8), 1.0)
	for side in [0.0, 1244.0]:
		g.draw_rect(Rect2(side, 46, 36, 548), Color("#160d07"))
		Art.vgrad(g, Rect2(side, 46, 36, 548), Color("#241509"), Color("#0d0704"))
		var inner: float = side + 36.0 if side < 640.0 else side
		g.draw_line(Vector2(inner, 46), Vector2(inner, 590), Color(0.78, 0.50, 0.26, 0.35), 2.0)
	# رف صغير على العمود الشمال
	g.draw_rect(Rect2(36, 250, 46, 5), Color("#3a2413"))
	for i in range(4):
		g.draw_rect(Rect2(42.0 + float(i) * 10.0, 232.0, 7.0, 18.0), Color(0.55, 0.30, 0.14, 0.85))

	# لمبة معلّقة
	var bulb := Vector2(640, 150)
	g.draw_line(Vector2(640, 46), bulb, Color(0.10, 0.08, 0.06), 3.0)
	g.draw_rect(Rect2(632, 132, 16, 10), Color("#2a1d12"))
	Art.glow(g, g.tex_glow, bulb, 240.0, Color(1.0, 0.72, 0.36, 0.20))
	Art.glow(g, g.tex_glow, bulb, 90.0, Color(1.0, 0.85, 0.55, 0.55))
	g.draw_circle(bulb, 13.0, Color("#fff0c8"))
	g.draw_circle(bulb, 8.0, Color("#ffffff"))
	# مخروط النور على الرصيف
	g.draw_colored_polygon(PackedVector2Array([
		Vector2(600, 168), Vector2(680, 168), Vector2(1010, 588), Vector2(270, 588),
	]), Color(1.0, 0.74, 0.40, 0.022))
	g.draw_colored_polygon(PackedVector2Array([
		Vector2(616, 168), Vector2(664, 168), Vector2(880, 588), Vector2(400, 588),
	]), Color(1.0, 0.80, 0.48, 0.016))
	# بقع نور على الرصيف
	Art.glow(g, g.tex_glow, Vector2(640, 578), 340.0, Color(1.0, 0.68, 0.32, 0.14))
	Art.glow(g, g.tex_glow, Vector2(104, 580), 210.0, Color(1.0, 0.66, 0.30, 0.10))
	Art.glow(g, g.tex_glow, Vector2(1176, 580), 210.0, Color(1.0, 0.66, 0.30, 0.10))


static func _lamp(g, x: float, dir: float) -> void:
	var pole_top := 236.0
	g.draw_rect(Rect2(x - 3.0, pole_top, 6.0, 360.0), Color("#0a0d13"))
	g.draw_rect(Rect2(x - 3.0, pole_top, 2.0, 360.0), Color("#161c26"))
	g.draw_line(Vector2(x, pole_top), Vector2(x + dir * 34.0, pole_top - 6.0), Color("#0a0d13"), 5.0)
	var head := Vector2(x + dir * 34.0, pole_top - 4.0)
	g.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-14, -4), head + Vector2(14, -4), head + Vector2(9, 8), head + Vector2(-9, 8)
	]), Color("#12161d"))
	Art.glow(g, g.tex_glow, head + Vector2(0, 6), 130.0, Color(1.0, 0.72, 0.40, 0.22))
	Art.ellipse(g, head + Vector2(0, 7), 10.0, 4.0, Color(1.0, 0.92, 0.70, 0.85))
	g.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-10, 8), head + Vector2(10, 8), head + Vector2(66, 584), head + Vector2(-66, 584)
	]), Color(1.0, 0.74, 0.42, 0.035))


static func draw_counter(g, items: Array) -> void:
	# سطح العدّاد
	Art.vgrad(g, Rect2(0, 588, 1280, 76), Color("#5a3720"), Color("#2e1a0e"))
	g.draw_line(Vector2(0, 588), Vector2(1280, 588), Color(1.0, 0.74, 0.42, 0.75), 3.0)
	g.draw_line(Vector2(0, 592), Vector2(1280, 592), Color(0.85, 0.52, 0.24, 0.35), 2.0)
	# الواجهة
	Art.vgrad(g, Rect2(0, 664, 1280, 56), Color("#2a1709"), Color("#120a05"))
	for i in range(26):
		var gx := float(i) * 50.0 + 8.0
		g.draw_line(Vector2(gx, 666), Vector2(gx + 12.0, 720), Color(0, 0, 0, 0.22), 1.0)
	g.draw_line(Vector2(0, 664), Vector2(1280, 664), Color(0.62, 0.38, 0.18, 0.70), 2.0)
	# إضاءة دافية على العدّاد
	Art.glow(g, g.tex_glow, Vector2(640, 600), 420.0, Color(1.0, 0.70, 0.34, 0.16))
	Art.glow(g, g.tex_glow, Vector2(250, 612), 110.0, Color(1.0, 0.78, 0.46, 0.10))
	Art.glow(g, g.tex_glow, Vector2(1030, 612), 110.0, Color(1.0, 0.78, 0.46, 0.10))

	var xs := [250.0, 500.0, 780.0, 1030.0]
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var cx: float = xs[i]
		var id := String(it["id"])
		Art.glow(g, g.tex_glow, Vector2(cx, 618), 82.0, Color(1.0, 0.82, 0.52, 0.16))
		Art.ellipse(g, Vector2(cx, 650), 40.0, 8.0, Color(0, 0, 0, 0.32))
		Art.draw_item(g, id, Vector2(cx, 620.0), 58.0, 1.0)
		var kp := Vector2(cx - 40.0, 600.0)
		Art.rrect(g, Rect2(kp.x - 14.0, kp.y - 14.0, 28.0, 28.0), 9.0, Color(0.05, 0.04, 0.06, 0.94))
		Art.rrect(g, Rect2(kp.x - 14.0, kp.y - 14.0, 28.0, 28.0), 9.0, Color(0.98, 0.84, 0.60, 0.30))
		g.draw_string(ThemeDB.fallback_font, kp + Vector2(-14.0, 6.5), str(int(it.get("key", i + 1))), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 18, Color("#ffe9c4"))


static func draw_effects(g, pops: Array, flights: Array, bursts: Array) -> void:
	for b in bursts:
		var k: float = 1.0 - float(b["ttl"]) / float(b["life"])
		var n: int = int(b["n"])
		for i in range(n):
			var a := TAU * float(i) / float(n) + float(b["seed"])
			var r := 8.0 + k * 34.0
			var p: Vector2 = Vector2(b["pos"]) + Vector2(cos(a), sin(a) * 0.7) * r
			var col: Color = b["col"]
			g.draw_circle(p, 2.6 * (1.0 - k) + 0.6, Color(col.r, col.g, col.b, (1.0 - k) * 0.85))
	for f in flights:
		var k2: float = 1.0 - float(f["ttl"]) / float(f["life"])
		var a2: Vector2 = f["from"]
		var b2: Vector2 = f["to"]
		var p2: Vector2 = a2.lerp(b2, k2) + Vector2(0, -70.0 * sin(k2 * PI))
		Art.draw_item(g, String(f["id"]), p2, 34.0 * (1.0 - 0.35 * k2), 1.0 - k2 * 0.35)
	for p in pops:
		var k3: float = 1.0 - float(p["ttl"]) / float(p["life"])
		var col3: Color = p["col"]
		var sz: int = int(p["size"])
		g.draw_string(ThemeDB.fallback_font, Vector2(p["pos"]) + Vector2(-30.0, 0), String(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, sz, Color(col3.r, col3.g, col3.b, 1.0 - k3 * k3))


static func draw_hud_shapes(g, hearts: int, heart_max: int, heart_flash: float, _shake: float) -> void:
	if int(g.state) == 0:
		return
	for i in range(heart_max):
		var c := Vector2(1204.0 - float(i) * 44.0, 76.0)
		var filled := i < hearts
		var col := Color("#ff5f6d")
		var s := 34.0
		if not filled:
			Art.draw_heart(g, c, s, col, false)
		else:
			if heart_flash > 0.01 and i == hearts:
				s += 6.0 * heart_flash
				col = col.lerp(Color.WHITE, heart_flash * 0.5)
			Art.glow(g, g.tex_glow, c, 34.0, Color(1.0, 0.35, 0.42, 0.14))
			Art.draw_heart(g, c, s, col, true)


static func draw_overlays(g) -> void:
	var st: int = int(g.state)
	# وميض أحمر عند الغلط
	if float(g.flash) > 0.01:
		var fc: Color = g.flash_col
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(fc.r, fc.g, fc.b, float(g.flash) * 0.20))
	if st == 0:
		# شاشة البداية: تعتيم متدرّج + هالة دافية ورا العنوان
		Art.vgrad(g, Rect2(0, 0, 1280, 720), Color(0.02, 0.03, 0.06, 0.62), Color(0.02, 0.03, 0.06, 0.22), 40)
		Art.glow(g, g.tex_glow, Vector2(640, 190), 430.0, Color(1.0, 0.64, 0.30, 0.20))
	elif st == 3:
		# شاشة النهاية: لوح
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.04, 0.62))
		Art.rrect(g, Rect2(258, 148, 764, 330), 22.0, Color(0.04, 0.05, 0.08, 0.94))
		Art.rrect(g, Rect2(258, 148, 764, 330), 22.0, Color(0.95, 0.66, 0.34, 0.30))
		Art.rrect(g, Rect2(262, 152, 756, 322), 20.0, Color(0.03, 0.04, 0.07, 0.96))
		Art.glow(g, g.tex_glow, Vector2(640, 196), 300.0, Color(1.0, 0.60, 0.26, 0.12))
	elif st == 2:
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.04, 0.66))
		Art.rrect(g, Rect2(420, 268, 440, 180), 20.0, Color(0.04, 0.05, 0.08, 0.95))
		Art.rrect(g, Rect2(420, 268, 440, 180), 20.0, Color(0.95, 0.66, 0.34, 0.28))
	# فينييت
	g.draw_texture_rect(g.tex_vignette, Rect2(-40, -40, 1360, 800), false, Color(1, 1, 1, 0.85))
