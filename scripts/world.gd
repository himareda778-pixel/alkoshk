extends RefCounted
## world.gd — منظور من ورا الكشك: العدّاد في المقدمة، الزبون كبير على حرفه، الشارع خلفية.

const Art = preload("res://scripts/art.gd")

const C_WARM := Color("#ffb45e")
const C_WARM_HI := Color("#ffd9a0")

const STREET_BASE := 430.0      # أرض الشارع
const COUNTER_FAR := 448.0      # حرف العدّاد البعيد (اللي الزبون واقف عليه)
const COUNTER_NEAR := 620.0     # حرف العدّاد القريب
const STATION_Y := 520.0


static func draw_background(g) -> void:
	g.draw_texture_rect(g.tex_sky, Rect2(0, 0, 1280, STREET_BASE + 20.0), false, Color.WHITE)
	# نجوم
	for s in g.stars:
		var a: float = float(s["a"]) * (0.62 + 0.38 * sin(float(g.t) * 1.5 + float(s["ph"])))
		g.draw_circle(s["p"], float(s["s"]), Color(1.0, 0.96, 0.86, a))
	# قمر
	var mc := Vector2(188, 88)
	Art.glow(g, g.tex_glow, mc, 110.0, Color(1.0, 0.92, 0.74, 0.13))
	g.draw_circle(mc, 23.0, Color("#f4e6c4"))
	g.draw_circle(mc + Vector2(-6, 5), 4.0, Color("#e6d3ab"))
	g.draw_circle(mc + Vector2(7, -6), 2.6, Color("#ead9b4"))
	g.draw_circle(mc + Vector2(4, 9), 2.0, Color("#ead9b4"))
	# ضباب دافي عند الأفق
	Art.glow(g, g.tex_glow, Vector2(640, 430), 620.0, Color(0.55, 0.34, 0.22, 0.10))
	Art.glow(g, g.tex_glow, Vector2(180, 426), 320.0, Color(0.60, 0.36, 0.20, 0.07))
	Art.glow(g, g.tex_glow, Vector2(1100, 426), 320.0, Color(0.60, 0.36, 0.20, 0.07))
	# عمارات
	for b in g.skyline:
		var bx: float = float(b["x"])
		var bw: float = float(b["w"])
		var bh: float = float(b["h"])
		var near: bool = bool(b["near"])
		var top := STREET_BASE - bh
		var col := Art.C_BLDG_NEAR if near else Art.C_BLDG_FAR
		g.draw_rect(Rect2(bx, top, bw, bh), col)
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
		if not near:
			var rk: float = fmod(bx, 3.0)
			if rk < 1.0:
				g.draw_line(Vector2(bx + bw * 0.7, top), Vector2(bx + bw * 0.7, top - 26.0), col.lightened(0.08), 2.0)
				_dish(g, Vector2(bx + bw * 0.7, top - 30.0), 7.0, col.lightened(0.10))
			elif rk < 2.0:
				g.draw_rect(Rect2(bx + bw * 0.25, top - 16.0, 20.0, 15.0), col.lightened(0.07))
			else:
				g.draw_line(Vector2(bx + bw * 0.35, top), Vector2(bx + bw * 0.35, top - 20.0), col.lightened(0.08), 2.0)
				g.draw_line(Vector2(bx + bw * 0.35, top - 18.0), Vector2(bx + bw * 0.35 + 10.0, top - 18.0), col.lightened(0.08), 2.0)
		if near and bh > 240.0:
			g.draw_rect(Rect2(bx + bw * 0.3, top - 22.0, 26.0, 20.0), col.lightened(0.10))
			g.draw_line(Vector2(bx + bw * 0.3 + 13.0, top - 22.0), Vector2(bx + bw * 0.3 + 13.0, top - 34.0), col.lightened(0.10), 2.0)
	# مأذنة
	var mx := 1122.0
	g.draw_rect(Rect2(mx, 90.0, 15.0, 340.0), Color("#0b1120"))
	g.draw_rect(Rect2(mx - 7.0, 268.0, 29.0, 8.0), Color("#0b1120"))
	Art.ellipse(g, Vector2(mx + 7.5, 88.0), 13.0, 15.0, Color("#0b1120"))
	g.draw_line(Vector2(mx + 7.5, 74.0), Vector2(mx + 7.5, 58.0), Color("#0b1120"), 2.0)


static func _dish(g, c: Vector2, r: float, col: Color) -> void:
	Art.ellipse(g, c, r, r * 0.55, col)
	Art.ellipse(g, c + Vector2(0, -1.0), r * 0.75, r * 0.40, col.lightened(0.06))


static func draw_street(g) -> void:
	# أرض الشارع الضيقة ورا العدّاد
	g.draw_rect(Rect2(0, STREET_BASE - 26.0, 1280, 44.0), Art.C_PAVE)
	for i in range(2):
		g.draw_line(Vector2(0, STREET_BASE - 20.0 + float(i) * 14.0), Vector2(1280, STREET_BASE - 20.0 + float(i) * 14.0), Color(0.13, 0.16, 0.21, 0.5), 1.0)
	g.draw_line(Vector2(0, COUNTER_FAR - 4.0), Vector2(1280, COUNTER_FAR - 4.0), Color(0.35, 0.30, 0.24, 0.35), 1.0)

	# عمودين نور في الخلفية
	_lamp(g, 96.0, 1.0)
	_lamp(g, 1184.0, -1.0)
	# قطة
	var cat := Vector2(1000, 428)
	g.draw_colored_polygon(PackedVector2Array([cat, cat + Vector2(0, -16), cat + Vector2(12, -16), cat + Vector2(14, 0)]), Color(0.05, 0.05, 0.07, 0.95))
	Art.ellipse(g, Vector2(cat.x + 6.0, cat.y - 18.0), 7.0, 6.0, Color(0.05, 0.05, 0.07, 0.95))
	g.draw_colored_polygon(PackedVector2Array([Vector2(cat.x + 1.0, cat.y - 23.0), Vector2(cat.x + 3.0, cat.y - 29.0), Vector2(cat.x + 6.0, cat.y - 22.0)]), Color(0.05, 0.05, 0.07, 0.95))
	g.draw_colored_polygon(PackedVector2Array([Vector2(cat.x + 8.0, cat.y - 22.0), Vector2(cat.x + 10.0, cat.y - 29.0), Vector2(cat.x + 12.0, cat.y - 23.0)]), Color(0.05, 0.05, 0.07, 0.95))
	g.draw_line(Vector2(cat.x + 14.0, cat.y - 2.0), Vector2(cat.x + 23.0, cat.y - 9.0), Color(0.05, 0.05, 0.07, 0.95), 2.5)
	g.draw_circle(Vector2(cat.x + 3.5, cat.y - 19.0), 1.1, Color(0.85, 0.80, 0.45, 0.9))
	g.draw_circle(Vector2(cat.x + 9.0, cat.y - 19.0), 1.1, Color(0.85, 0.80, 0.45, 0.9))

	# برواز الكشك
	Art.vgrad(g, Rect2(0, 0, 1280, 46), Color("#0f0904"), Color("#2a1a10"))
	g.draw_line(Vector2(0, 46), Vector2(1280, 46), Color(0.72, 0.46, 0.24, 0.45), 2.0)
	for i in range(23):
		var lx := 24.0 + float(i) * 56.0
		var sag := 7.0 + 5.0 * sin(float(i) * 0.8)
		var ly := 50.0 + sag
		Art.glow(g, g.tex_glow, Vector2(lx, ly + 4.0), 26.0, Color(1.0, 0.70, 0.34, 0.16))
		g.draw_circle(Vector2(lx, ly + 3.0), 3.4, Color(1.0, 0.88, 0.62, 0.92))
		g.draw_line(Vector2(lx, 46.0), Vector2(lx, ly + 1.0), Color(0.25, 0.18, 0.12, 0.8), 1.0)
	for side in [0.0, 1244.0]:
		g.draw_rect(Rect2(side, 46, 36, 404), Color("#160d07"))
		Art.vgrad(g, Rect2(side, 46, 36, 404), Color("#241509"), Color("#0d0704"))
		var inner: float = side + 36.0 if side < 640.0 else side
		g.draw_line(Vector2(inner, 46), Vector2(inner, 450), Color(0.78, 0.50, 0.26, 0.35), 2.0)

	# اللمبة المعلّقة
	var bulb := Vector2(640, 132)
	g.draw_line(Vector2(640, 46), bulb, Color(0.10, 0.08, 0.06), 3.0)
	g.draw_rect(Rect2(632, 114, 16, 10), Color("#2a1d12"))
	Art.glow(g, g.tex_glow, bulb, 260.0, Color(1.0, 0.72, 0.36, 0.20))
	Art.glow(g, g.tex_glow, bulb, 90.0, Color(1.0, 0.85, 0.55, 0.55))
	g.draw_circle(bulb, 13.0, Color("#fff0c8"))
	g.draw_circle(bulb, 8.0, Color("#ffffff"))
	g.draw_colored_polygon(PackedVector2Array([
		Vector2(606, 150), Vector2(674, 150), Vector2(1120, 470), Vector2(160, 470),
	]), Color(1.0, 0.74, 0.40, 0.030))


static func _lamp(g, x: float, dir: float) -> void:
	var pole_top := 150.0
	g.draw_rect(Rect2(x - 3.0, pole_top, 6.0, 280.0), Color("#0a0d13"))
	g.draw_rect(Rect2(x - 3.0, pole_top, 2.0, 280.0), Color("#161c26"))
	g.draw_line(Vector2(x, pole_top), Vector2(x + dir * 34.0, pole_top - 6.0), Color("#0a0d13"), 5.0)
	var head := Vector2(x + dir * 34.0, pole_top - 4.0)
	g.draw_colored_polygon(PackedVector2Array([
		head + Vector2(-14, -4), head + Vector2(14, -4), head + Vector2(9, 8), head + Vector2(-9, 8)
	]), Color("#12161d"))
	Art.glow(g, g.tex_glow, head + Vector2(0, 6), 130.0, Color(1.0, 0.72, 0.40, 0.22))
	Art.ellipse(g, head + Vector2(0, 7), 10.0, 4.0, Color(1.0, 0.92, 0.70, 0.85))
	Art.glow(g, g.tex_glow, Vector2(x + dir * 20.0, 420.0), 120.0, Color(1.0, 0.70, 0.38, 0.10))


static func draw_counter(g, items: Array, stations: Array) -> void:
	# سطح العدّاد بعمق: خطوط أفقية بتقرب من بعضها لفوق
	Art.vgrad(g, Rect2(0, COUNTER_FAR, 1280, COUNTER_NEAR - COUNTER_FAR), Color("#4e2f1b"), Color("#2a1810"))
	for i in range(7):
		var k := float(i) / 6.0
		var y := COUNTER_FAR + 8.0 + pow(k, 1.35) * (COUNTER_NEAR - COUNTER_FAR - 14.0)
		g.draw_line(Vector2(0, y), Vector2(1280, y), Color(0.10, 0.06, 0.04, 0.16), 1.0)
	# عروق الخشب
	for i in range(34):
		var gx := float(i) * 38.0 + fmod(float(i) * 17.0, 11.0)
		var a := 0.05 + 0.04 * sin(float(i) * 2.3)
		g.draw_line(Vector2(gx, COUNTER_FAR + 2.0), Vector2(gx + 6.0, COUNTER_NEAR - 2.0), Color(0.10, 0.05, 0.03, a), 1.0 + fmod(float(i), 3.0) * 0.6)
	# حرف قريب لامع
	g.draw_line(Vector2(0, COUNTER_NEAR), Vector2(1280, COUNTER_NEAR), Color(1.0, 0.74, 0.42, 0.55), 3.0)
	Art.vgrad(g, Rect2(0, COUNTER_NEAR + 3.0, 1280, 720 - COUNTER_NEAR), Color("#2a1709"), Color("#0f0704"))
	for i in range(26):
		var gx := float(i) * 50.0 + 8.0
		g.draw_line(Vector2(gx, COUNTER_NEAR + 4.0), Vector2(gx + 14.0, 720), Color(0, 0, 0, 0.22), 1.0)
	# حرف العدّاد البعيد
	g.draw_line(Vector2(0, COUNTER_FAR), Vector2(1280, COUNTER_FAR), Color(1.0, 0.80, 0.50, 0.65), 2.0)
	# إضاءة اللمبة على العدّاد
	Art.glow(g, g.tex_glow, Vector2(640, 500), 460.0, Color(1.0, 0.72, 0.36, 0.16))
	Art.glow(g, g.tex_glow, Vector2(640, 470), 240.0, Color(1.0, 0.80, 0.48, 0.10))

	# المحطات الأربع
	var xs := [220.0, 480.0, 800.0, 1060.0]
	for i in range(stations.size()):
		var st: Dictionary = stations[i]
		var cx: float = xs[i] if i < xs.size() else 220.0 + float(i) * 260.0
		var ready := String(st.get("state", "")) == "ready"
		# بقعة نور المحطة
		Art.glow(g, g.tex_glow, Vector2(cx, STATION_Y + 18.0), 150.0, Color(1.0, 0.82, 0.52, 0.16))
		if ready:
			Art.glow(g, g.tex_glow, Vector2(cx, STATION_Y + 10.0), 120.0, Color(1.0, 0.86, 0.50, 0.22))
		# الأداة
		Art.draw_tool(g, String(st["item"]), Vector2(cx, STATION_Y), 106.0, st)
		# شريط التقدّم
		var pr := 0.0
		var label_col := Color("#ffd27a")
		if String(st.get("state", "")) == "ready":
			pr = 1.0
			label_col = Color("#8ff0a8")
		else:
			pr = _progress(st)
			label_col = Color("#ffd27a")
		var bar := Rect2(cx - 66.0, STATION_Y + 44.0, 132.0, 9.0)
		Art.rrect(g, bar.grow(2.0), 6.0, Color(0.03, 0.03, 0.05, 0.80))
		if String(st.get("state", "")) == "empty":
			Art.rrect(g, Rect2(bar.position.x, bar.position.y + 3.0, bar.size.x, 3.0), 2.0, Color(0.35, 0.28, 0.22, 0.55))
		else:
			Art.rrect(g, Rect2(bar.position.x, bar.position.y, maxf(2.0, bar.size.x * pr), bar.size.y), 4.0, label_col)
		# شارة المفتاح
		var kp := Vector2(cx - 86.0, STATION_Y - 56.0)
		Art.rrect(g, Rect2(kp.x - 15.0, kp.y - 15.0, 30.0, 30.0), 9.0, Color(0.05, 0.04, 0.06, 0.94))
		Art.rrect(g, Rect2(kp.x - 15.0, kp.y - 15.0, 30.0, 30.0), 9.0, Color(0.98, 0.84, 0.60, 0.30))
		g.draw_string(ThemeDB.fallback_font, kp + Vector2(-15.0, 7.0), str(int(items[i].get("key", i + 1))), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 19, Color("#ffe9c4"))


static func _progress(st: Dictionary) -> float:
	var item := String(st.get("item", ""))
	var R = load("res://scripts/recipes.gd")
	if String(st.get("state", "")) == "empty":
		return 0.0
	var n: int = R.step_count(item)
	if n <= 0:
		return 0.0
	var done := int(st.get("done", 0))
	var cur: float = R.step_duration(item, done)
	var partial := 0.0
	if cur > 0.0001:
		partial = clampf(float(st.get("t", 0.0)) / cur, 0.0, 1.0)
	return clampf((float(done) + partial) / float(n), 0.0, 1.0)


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
		Art.draw_item(g, String(f["id"]), p2, 40.0 * (1.0 - 0.35 * k2), 1.0 - k2 * 0.35)
	for p in pops:
		var k3: float = 1.0 - float(p["ttl"]) / float(p["life"])
		var col3: Color = p["col"]
		var sz: int = int(p["size"])
		g.draw_string(ThemeDB.fallback_font, Vector2(p["pos"]) + Vector2(-30.0, 0), String(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, sz, Color(col3.r, col3.g, col3.b, 1.0 - k3 * k3))


static func draw_hud_shapes(g, hearts: int, heart_max: int, heart_flash: float, _shake: float) -> void:
	if int(g.state) == 0:
		return
	# القلوب على واجهة العدّاد، يمين
	for i in range(heart_max):
		var c := Vector2(1204.0 - float(i) * 44.0, 656.0)
		var filled := i < hearts
		var col := Color("#ff5f6d")
		var s := 34.0
		if not filled:
			Art.draw_heart(g, c, s, col, false)
		else:
			if heart_flash > 0.01 and i == hearts:
				s += 6.0 * heart_flash
				col = col.lerp(Color.WHITE, heart_flash * 0.5)
			Art.glow(g, g.tex_glow, c, 36.0, Color(1.0, 0.35, 0.42, 0.14))
			Art.draw_heart(g, c, s, col, true)


static func draw_overlays(g) -> void:
	var st: int = int(g.state)
	if float(g.flash) > 0.01:
		var fc: Color = g.flash_col
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(fc.r, fc.g, fc.b, float(g.flash) * 0.20))
	if st == 0:
		Art.vgrad(g, Rect2(0, 0, 1280, 720), Color(0.02, 0.03, 0.06, 0.62), Color(0.02, 0.03, 0.06, 0.22), 40)
		Art.glow(g, g.tex_glow, Vector2(640, 190), 430.0, Color(1.0, 0.64, 0.30, 0.20))
	elif st == 3:
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.04, 0.62))
		Art.rrect(g, Rect2(258, 148, 764, 330), 22.0, Color(0.04, 0.05, 0.08, 0.94))
		Art.rrect(g, Rect2(258, 148, 764, 330), 22.0, Color(0.95, 0.66, 0.34, 0.30))
		Art.rrect(g, Rect2(262, 152, 756, 322), 20.0, Color(0.03, 0.04, 0.07, 0.96))
		Art.glow(g, g.tex_glow, Vector2(640, 196), 300.0, Color(1.0, 0.60, 0.26, 0.12))
	elif st == 2:
		g.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.04, 0.66))
		Art.rrect(g, Rect2(420, 268, 440, 180), 20.0, Color(0.04, 0.05, 0.08, 0.95))
		Art.rrect(g, Rect2(420, 268, 440, 180), 20.0, Color(0.95, 0.66, 0.34, 0.28))
	g.draw_texture_rect(g.tex_vignette, Rect2(-40, -40, 1360, 800), false, Color(1, 1, 1, 0.85))
