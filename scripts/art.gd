extends RefCounted
## art.gd — كل الرسم الإجرائي في اللعبة. مفيش صور خارجية خالص.

# ---------- لوحة الألوان ----------
const C_NIGHT := Color("#05070f")
const C_SKY_LO := Color("#18203a")
const C_HAZE := Color("#3a2c3c")
const C_BLDG_FAR := Color("#0d1424")
const C_BLDG_NEAR := Color("#080d18")
const C_WIN_WARM := Color("#f4c56a")
const C_WARM := Color("#ffb45e")
const C_WARM_HI := Color("#ffd9a0")
const C_PAVE := Color("#10141b")
const C_PAVE_L := Color("#191f2a")
const C_WOOD := Color("#331f14")
const C_WOOD_HI := Color("#7a5230")
const C_WOOD_DK := Color("#150c07")
const C_TEXT := Color("#f7ecdc")
const C_INK := Color("#070a12")


# ---------- أشكال أساسية ----------

static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, seg: int = 20) -> void:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, col)


static func rrect(ci: CanvasItem, rect: Rect2, radius: float, col: Color, seg: int = 4) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var r := minf(radius, minf(w, h) * 0.5)
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(x + r, y + r), PI, PI * 1.5],
		[Vector2(x + w - r, y + r), PI * 1.5, TAU],
		[Vector2(x + w - r, y + h - r), 0.0, PI * 0.5],
		[Vector2(x + r, y + h - r), PI * 0.5, PI],
	]
	for c in corners:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		var a1: float = c[2]
		for i in range(seg + 1):
			var a: float = lerpf(a0, a1, float(i) / float(seg))
			pts.append(center + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, col)


static func vgrad(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color, bands: int = 32) -> void:
	var step := rect.size.y / float(bands)
	for i in range(bands):
		var k := float(i) / float(maxi(1, bands - 1))
		ci.draw_rect(Rect2(rect.position.x, rect.position.y + step * float(i), rect.size.x, step + 1.0), top.lerp(bottom, k))


static func glow(ci: CanvasItem, tex: Texture2D, center: Vector2, radius: float, col: Color) -> void:
	if tex == null:
		return
	ci.draw_texture_rect(tex, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


# ---------- نسيج مُولَّد (بدون أي ملفات صور) ----------

static func make_glow_tex(size: int = 128) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var a := pow(maxf(0.0, 1.0 - d), 2.3)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


static func make_vignette_tex(size: int = 192) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var a := clampf((d - 0.55) / 0.75, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(0, 0, 0, a))
	return ImageTexture.create_from_image(img)


static func make_sky_tex(h: int = 256) -> ImageTexture:
	var img := Image.create(2, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var k := float(y) / float(h - 1)
		var col := C_NIGHT.lerp(C_SKY_LO, pow(k, 0.75))
		col = col.lerp(C_HAZE, clampf((k - 0.72) / 0.28, 0.0, 1.0) * 0.55)
		img.set_pixel(0, y, col)
		img.set_pixel(1, y, col)
	return ImageTexture.create_from_image(img)


# ---------- الأغراض الأربعة ----------

static func draw_item(ci: CanvasItem, id: String, c: Vector2, s: float, alpha: float = 1.0) -> void:
	match id:
		"tea":
			_draw_tea(ci, c, s, alpha)
		"sandwich":
			_draw_sandwich(ci, c, s, alpha)
		"water":
			_draw_water(ci, c, s, alpha)
		"cigarette":
			_draw_cigarette(ci, c, s, alpha)
		_:
			ellipse(ci, c, s * 0.35, s * 0.35, Color(1, 1, 1, 0.5 * alpha))


static func _draw_tea(ci: CanvasItem, c: Vector2, s: float, alpha: float) -> void:
	var w := s * 0.56
	var h := s * 0.62
	var top := c.y - h * 0.45
	var bot := c.y + h * 0.55
	ellipse(ci, Vector2(c.x, bot + 2.0), w * 0.95, h * 0.16, Color(0.82, 0.85, 0.88, 0.9 * alpha))
	ellipse(ci, Vector2(c.x, bot), w * 0.80, h * 0.12, Color(0.95, 0.96, 0.98, 0.55 * alpha))
	var glass := PackedVector2Array([
		Vector2(c.x - w * 0.5, top),
		Vector2(c.x + w * 0.5, top),
		Vector2(c.x + w * 0.36, bot),
		Vector2(c.x - w * 0.36, bot),
	])
	ci.draw_colored_polygon(glass, Color(0.85, 0.9, 0.95, 0.30 * alpha))
	var liq := PackedVector2Array([
		Vector2(c.x - w * 0.47, top + h * 0.10),
		Vector2(c.x + w * 0.47, top + h * 0.10),
		Vector2(c.x + w * 0.37, bot - 1.0),
		Vector2(c.x - w * 0.37, bot - 1.0),
	])
	ci.draw_colored_polygon(liq, Color(0.72, 0.32, 0.09, 0.95 * alpha))
	ci.draw_colored_polygon(liq, Color(1.0, 0.62, 0.25, 0.35 * alpha))
	ci.draw_line(Vector2(c.x - w * 0.5, top), Vector2(c.x + w * 0.5, top), Color(1, 1, 1, 0.75 * alpha), 2.0)
	ci.draw_line(Vector2(c.x - w * 0.5, top), Vector2(c.x - w * 0.36, bot), Color(1, 1, 1, 0.35 * alpha), 1.5)
	for i in range(2):
		var sx := c.x + (float(i) - 0.5) * w * 0.42
		ci.draw_line(Vector2(sx, top - 3.0), Vector2(sx + 3.0, top - 9.0), Color(1, 1, 1, 0.30 * alpha), 1.6)
		ci.draw_line(Vector2(sx + 3.0, top - 9.0), Vector2(sx - 2.0, top - 15.0), Color(1, 1, 1, 0.18 * alpha), 1.4)


static func _draw_sandwich(ci: CanvasItem, c: Vector2, s: float, alpha: float) -> void:
	var h := s * 0.62
	var w := s * 0.70
	var top := c.y - h * 0.45
	var bot := c.y + h * 0.45
	ellipse(ci, Vector2(c.x, bot + 1.0), w * 0.45, h * 0.09, Color(0, 0, 0, 0.35 * alpha))
	var bread := PackedVector2Array([
		Vector2(c.x, top),
		Vector2(c.x + w * 0.5, bot),
		Vector2(c.x - w * 0.5, bot),
	])
	ci.draw_colored_polygon(bread, Color(0.87, 0.67, 0.36, alpha))
	ci.draw_line(Vector2(c.x, top), Vector2(c.x + w * 0.5, bot), Color(0.55, 0.36, 0.16, alpha), 3.0)
	ci.draw_line(Vector2(c.x, top), Vector2(c.x - w * 0.5, bot), Color(0.55, 0.36, 0.16, alpha), 3.0)
	ci.draw_line(Vector2(c.x - w * 0.5, bot), Vector2(c.x + w * 0.5, bot), Color(0.55, 0.36, 0.16, alpha), 3.0)
	ci.draw_line(Vector2(c.x - w * 0.36, bot - h * 0.24), Vector2(c.x + w * 0.36, bot - h * 0.24), Color(0.35, 0.66, 0.30, alpha), 3.0)
	ci.draw_line(Vector2(c.x - w * 0.30, bot - h * 0.12), Vector2(c.x + w * 0.30, bot - h * 0.12), Color(0.80, 0.26, 0.22, alpha), 2.5)
	ci.draw_circle(Vector2(c.x - w * 0.06, bot - h * 0.38), s * 0.035, Color(0.95, 0.85, 0.45, alpha))


static func _draw_water(ci: CanvasItem, c: Vector2, s: float, alpha: float) -> void:
	var w := s * 0.40
	var h := s * 0.74
	var top := c.y - h * 0.5
	var bot := c.y + h * 0.5
	ellipse(ci, Vector2(c.x, bot + 1.0), w * 0.62, h * 0.07, Color(0, 0, 0, 0.32 * alpha))
	rrect(ci, Rect2(c.x - w * 0.5, top + h * 0.16, w, h * 0.84), w * 0.30, Color(0.42, 0.72, 0.88, 0.92 * alpha))
	rrect(ci, Rect2(c.x - w * 0.22, top, w * 0.44, h * 0.20), w * 0.12, Color(0.90, 0.93, 0.96, alpha))
	rrect(ci, Rect2(c.x - w * 0.42, top + h * 0.38, w * 0.84, h * 0.56), w * 0.22, Color(0.30, 0.62, 0.85, 0.95 * alpha))
	ci.draw_rect(Rect2(c.x - w * 0.5, top + h * 0.42, w, h * 0.18), Color(0.13, 0.35, 0.58, alpha))
	ci.draw_rect(Rect2(c.x - w * 0.30, top + h * 0.47, w * 0.60, h * 0.05), Color(0.85, 0.94, 1.0, 0.85 * alpha))
	ci.draw_rect(Rect2(c.x - w * 0.34, top + h * 0.24, w * 0.10, h * 0.60), Color(1, 1, 1, 0.35 * alpha))


static func _draw_cigarette(ci: CanvasItem, c: Vector2, s: float, alpha: float) -> void:
	var w := s * 0.52
	var h := s * 0.66
	var top := c.y - h * 0.5
	var bot := c.y + h * 0.5
	ellipse(ci, Vector2(c.x, bot + 1.0), w * 0.58, h * 0.07, Color(0, 0, 0, 0.32 * alpha))
	ci.draw_rect(Rect2(c.x + w * 0.10, top - h * 0.22, w * 0.16, h * 0.30), Color(0.96, 0.96, 0.96, alpha))
	ci.draw_rect(Rect2(c.x + w * 0.10, top - h * 0.22, w * 0.16, h * 0.09), Color(0.85, 0.55, 0.25, alpha))
	rrect(ci, Rect2(c.x - w * 0.5, top, w, h), w * 0.10, Color(0.93, 0.92, 0.90, alpha))
	ci.draw_rect(Rect2(c.x - w * 0.5, top, w, h * 0.26), Color(0.72, 0.16, 0.16, alpha))
	ci.draw_rect(Rect2(c.x - w * 0.5, bot - h * 0.14, w, h * 0.14), Color(0.72, 0.16, 0.16, alpha))
	ci.draw_line(Vector2(c.x - w * 0.26, top + h * 0.40), Vector2(c.x + w * 0.26, top + h * 0.40), Color(0.55, 0.55, 0.58, alpha), 1.6)
	ci.draw_line(Vector2(c.x - w * 0.20, top + h * 0.50), Vector2(c.x + w * 0.20, top + h * 0.50), Color(0.55, 0.55, 0.58, alpha), 1.4)


# ---------- القلب ----------

static func draw_heart(ci: CanvasItem, c: Vector2, s: float, col: Color, filled: bool = true) -> void:
	var r := s * 0.30
	var a := Vector2(c.x - s * 0.22, c.y - s * 0.10)
	var b := Vector2(c.x + s * 0.22, c.y - s * 0.10)
	var tip := Vector2(c.x, c.y + s * 0.44)
	var cc := col if filled else Color(col.r, col.g, col.b, 0.20)
	ellipse(ci, a, r, r, cc)
	ellipse(ci, b, r, r, cc)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(a.x - r * 0.96, a.y + r * 0.28),
		Vector2(b.x + r * 0.96, b.y + r * 0.28),
		tip,
	]), cc)
	if filled:
		ellipse(ci, a + Vector2(-r * 0.18, -r * 0.22), r * 0.30, r * 0.22, Color(1, 1, 1, 0.42))


# ---------- الزبون ----------

static func draw_person(ci: CanvasItem, feet: Vector2, p: Dictionary, mood: float, walk: float, alpha: float = 1.0, rim_side: float = 0.0) -> void:
	var h: float = p.get("h", 160.0)
	var w: float = h * 0.265
	var skin: Color = p.get("skin", Color("#e0b48c"))
	var shirt: Color = p.get("shirt", Color("#3d5a80"))
	var trouser: Color = p.get("trouser", Color("#1c2230"))
	var hair: Color = p.get("hair", Color("#1a1410"))
	var fabric: Color = p.get("fabric", Color("#6b3a4a"))
	var style: int = p.get("style", 0)
	var moving: bool = p.get("moving", false)
	var seed_v: float = p.get("seed", 0.0)
	var bob := sin(walk) * 2.2 if moving else sin(seed_v + walk * 0.6) * 0.8
	var hr := h * 0.135
	var hip_y := feet.y - h * 0.42
	var shoulder_y := feet.y - h * 0.845 + bob
	var head_c := Vector2(feet.x, feet.y - h * 0.925 + bob)
	var torso_h := hip_y - shoulder_y
	var ink := Color(0.02, 0.025, 0.04, 0.90 * alpha)
	var ow := 2.0

	ellipse(ci, Vector2(feet.x, feet.y - 1.5), w * 0.66, 6.0, Color(0, 0, 0, 0.50 * alpha))

	# رجلين
	var sw := sin(walk) * 5.0 if moving else 0.0
	for i in range(2):
		var lx := feet.x - w * 0.30 + (sw * 0.5 if i == 0 else -sw * 0.5) + float(i) * w * 0.34
		var lw := w * 0.26
		ci.draw_rect(Rect2(lx - ow, hip_y - 2.0, lw + ow * 2.0, h * 0.42 + 2.0), ink)
		var tc := trouser if i == 0 else trouser.darkened(0.16)
		ci.draw_rect(Rect2(lx, hip_y, lw, h * 0.42), Color(tc.r, tc.g, tc.b, alpha))
		ci.draw_rect(Rect2(lx - 1.0, feet.y - 7.0, lw + 2.0, 7.0), Color(0.05, 0.06, 0.09, alpha))

	# دراعات
	var arm_col := Color(shirt.darkened(0.22).r, shirt.darkened(0.22).g, shirt.darkened(0.22).b, alpha)
	for i in range(2):
		var ax := feet.x - w * 0.66 if i == 0 else feet.x + w * 0.50
		ci.draw_rect(Rect2(ax - ow, shoulder_y + 2.0, w * 0.16 + ow * 2.0, torso_h * 0.92 + ow), ink)
		ci.draw_rect(Rect2(ax, shoulder_y + 4.0, w * 0.16, torso_h * 0.88), arm_col)
		ellipse(ci, Vector2(ax + w * 0.08, shoulder_y + torso_h * 0.92), w * 0.105, w * 0.105, Color(skin.r, skin.g, skin.b, alpha))

	# جسم
	rrect(ci, Rect2(feet.x - w * 0.5 - ow, shoulder_y - ow, w + ow * 2.0, torso_h + 6.0 + ow), w * 0.30, ink)
	rrect(ci, Rect2(feet.x - w * 0.5, shoulder_y, w, torso_h + 6.0), w * 0.26, Color(shirt.r, shirt.g, shirt.b, alpha))
	rrect(ci, Rect2(feet.x + w * 0.14, shoulder_y + 3.0, w * 0.36, torso_h - 1.0), w * 0.18, Color(0, 0, 0, 0.15 * alpha))
	ci.draw_line(Vector2(feet.x - w * 0.15, shoulder_y + 3.0), Vector2(feet.x + w * 0.15, shoulder_y + 3.0), Color(0, 0, 0, 0.22 * alpha), 2.0)

	# رقبة
	ci.draw_rect(Rect2(feet.x - w * 0.11, head_c.y + hr * 0.62, w * 0.22, h * 0.07), Color(skin.darkened(0.12).r, skin.darkened(0.12).g, skin.darkened(0.12).b, alpha))

	# راس
	ci.draw_circle(head_c, hr + ow, ink)
	ci.draw_circle(head_c, hr, Color(skin.r, skin.g, skin.b, alpha))

	if style == 1:
		ellipse(ci, Vector2(head_c.x, head_c.y + hr * 0.20), hr * 1.22, hr * 1.34, Color(fabric.r, fabric.g, fabric.b, alpha))
		rrect(ci, Rect2(head_c.x - hr * 1.18, head_c.y + hr * 0.45, hr * 2.36, h * 0.15), hr * 0.55, Color(fabric.darkened(0.12).r, fabric.darkened(0.12).g, fabric.darkened(0.12).b, alpha))
		ellipse(ci, Vector2(head_c.x, head_c.y + hr * 0.08), hr * 0.86, hr * 0.94, Color(skin.r, skin.g, skin.b, alpha))
		ci.draw_line(Vector2(head_c.x - hr * 0.86, head_c.y - hr * 0.55), Vector2(head_c.x + hr * 0.86, head_c.y - hr * 0.55), Color(0, 0, 0, 0.18 * alpha), 2.0)
	elif style == 2:
		var cap := Color(fabric.r, fabric.g, fabric.b, alpha)
		ellipse(ci, Vector2(head_c.x, head_c.y - hr * 0.30), hr * 1.02, hr * 0.82, cap)
		rrect(ci, Rect2(head_c.x - hr * 1.15, head_c.y - hr * 0.44, hr * 2.1, hr * 0.20), hr * 0.08, cap)
		ci.draw_line(Vector2(head_c.x - hr * 1.15, head_c.y - hr * 0.34), Vector2(head_c.x + hr * 0.95, head_c.y - hr * 0.34), Color(0, 0, 0, 0.25 * alpha), 1.5)
	elif style == 3:
		var glass := Color(0.06, 0.07, 0.10, 0.85 * alpha)
		ci.draw_arc(Vector2(head_c.x - hr * 0.36, head_c.y + hr * 0.02), hr * 0.27, 0.0, TAU, 14, glass, 1.8)
		ci.draw_arc(Vector2(head_c.x + hr * 0.36, head_c.y + hr * 0.02), hr * 0.27, 0.0, TAU, 14, glass, 1.8)
		ci.draw_line(Vector2(head_c.x - hr * 0.10, head_c.y + hr * 0.02), Vector2(head_c.x + hr * 0.10, head_c.y + hr * 0.02), glass, 1.6)
	else:
		var hc := Color(hair.r, hair.g, hair.b, alpha)
		ellipse(ci, Vector2(head_c.x, head_c.y - hr * 0.26), hr * 1.03, hr * 0.92, hc)
		ellipse(ci, Vector2(head_c.x, head_c.y + hr * 0.12), hr * 0.90, hr * 0.92, Color(skin.r, skin.g, skin.b, alpha))

	# وش
	var fe := Color(0.05, 0.06, 0.09, 0.92 * alpha)
	var eye_y := head_c.y + hr * 0.02
	var eye_dx := hr * 0.33
	var squint := clampf(mood, 0.0, 1.0)
	var eye_ry := maxf(hr * 0.14 * (1.0 - squint * 0.5), hr * 0.035)
	ellipse(ci, Vector2(head_c.x - eye_dx, eye_y), hr * 0.095, eye_ry, fe)
	ellipse(ci, Vector2(head_c.x + eye_dx, eye_y), hr * 0.095, eye_ry, fe)
	ci.draw_circle(Vector2(head_c.x - eye_dx + hr * 0.03, eye_y - eye_ry * 0.35), hr * 0.03, Color(1, 1, 1, 0.55 * alpha))
	ci.draw_circle(Vector2(head_c.x + eye_dx + hr * 0.03, eye_y - eye_ry * 0.35), hr * 0.03, Color(1, 1, 1, 0.55 * alpha))
	var brow_y := head_c.y - hr * 0.26
	var drop := squint * hr * 0.15
	ci.draw_line(Vector2(head_c.x - eye_dx - hr * 0.15, brow_y + drop * 0.25), Vector2(head_c.x - eye_dx + hr * 0.15, brow_y + drop), fe, 2.0)
	ci.draw_line(Vector2(head_c.x + eye_dx - hr * 0.15, brow_y + drop), Vector2(head_c.x + eye_dx + hr * 0.15, brow_y + drop * 0.25), fe, 2.0)
	var mouth_y := head_c.y + hr * 0.50
	if squint > 0.74:
		ellipse(ci, Vector2(head_c.x, mouth_y), hr * 0.19, hr * 0.12, Color(0.16, 0.05, 0.06, alpha))
	elif squint > 0.34:
		ci.draw_arc(Vector2(head_c.x, mouth_y - hr * 0.14), hr * 0.23, PI * 0.12, PI * 0.88, 12, fe, 1.8)
	else:
		ci.draw_arc(Vector2(head_c.x, mouth_y + hr * 0.06), hr * 0.20, PI * 1.15, PI * 1.85, 10, fe, 1.8)
	if squint > 0.66:
		ellipse(ci, Vector2(head_c.x + hr * 1.02, head_c.y - hr * 0.34), hr * 0.09, hr * 0.14, Color(0.60, 0.82, 0.98, 0.80 * alpha))

	# نور دافي على الجنب اللي ناحية الكشك
	if absf(rim_side) > 0.1:
		var rim := Color(1.0, 0.80, 0.48, 0.34 * alpha)
		var ang := 0.0 if rim_side > 0.0 else PI
		ci.draw_arc(head_c, hr + 1.0, ang - 0.95, ang + 0.95, 12, rim, 2.2)
		var ex := feet.x + w * 0.5 * rim_side
		ci.draw_line(Vector2(ex, shoulder_y + 5.0), Vector2(ex, hip_y - 3.0), Color(1.0, 0.82, 0.55, 0.22 * alpha), 2.2)


# ---------- فقاعة الطلب ----------

static func draw_bubble(ci: CanvasItem, rect: Rect2, accent: Color, tail_x: float, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var bg := Color(0.04, 0.05, 0.09, 0.95 * alpha)
	var border := Color(accent.r, accent.g, accent.b, 0.85 * alpha)
	rrect(ci, rect.grow(5.0), 18.0, Color(accent.r, accent.g, accent.b, 0.10 * alpha))
	rrect(ci, rect, 14.0, border)
	rrect(ci, rect.grow(-2.0), 12.0, bg)
	var ty := rect.position.y + rect.size.y - 2.0
	var tail := PackedVector2Array([
		Vector2(tail_x - 11.0, ty),
		Vector2(tail_x + 11.0, ty),
		Vector2(tail_x, ty + 15.0),
	])
	ci.draw_colored_polygon(tail, bg)
	ci.draw_line(Vector2(tail_x - 11.0, ty), Vector2(tail_x, ty + 15.0), border, 2.0)
	ci.draw_line(Vector2(tail_x + 11.0, ty), Vector2(tail_x, ty + 15.0), border, 2.0)


# ---------- شريط الصبر ----------

static func draw_patience(ci: CanvasItem, center: Vector2, w: float, ratio: float, alpha: float) -> void:
	var rect := Rect2(center.x - w * 0.5, center.y - 4.0, w, 8.0)
	rrect(ci, rect.grow(2.5), 6.0, Color(0.02, 0.03, 0.05, 0.80 * alpha))
	var col := Color("#5fd68a").lerp(Color("#ffcc4d"), clampf((1.0 - ratio) * 2.0, 0.0, 1.0))
	col = col.lerp(Color("#e8564f"), clampf((0.5 - ratio) * 2.4, 0.0, 1.0))
	var fw := maxf(2.0, w * clampf(ratio, 0.0, 1.0))
	rrect(ci, Rect2(rect.position.x, rect.position.y, fw, rect.size.y), 4.0, Color(col.r, col.g, col.b, alpha))
	rrect(ci, Rect2(rect.position.x + 1.0, rect.position.y + 1.0, maxf(1.0, fw - 2.0), 2.0), 1.0, Color(1, 1, 1, 0.25 * alpha))


# ---------- أدوات المحطات على العدّاد ----------

static func draw_tool(ci: CanvasItem, id: String, c: Vector2, s: float, st: Dictionary) -> void:
	var done := int(st.get("done", 0))
	var state := String(st.get("state", "empty"))
	var ready := state == "ready"
	var working := state == "working"
	var tt := float(st.get("t", 0.0))
	var shake := float(st.get("shake", 0.0))
	var off := Vector2(sin(tt * 40.0) * 3.0 * shake, 0)
	var p := c + off
	# قاعدة المحطة
	ellipse(ci, Vector2(p.x, p.y + s * 0.44), s * 0.50, s * 0.085, Color(0, 0, 0, 0.16))
	if ready:
		glow(ci, null, p, 0.0, Color(0, 0, 0, 0))
	match id:
		"tea":
			_tool_tea(ci, p, s, done, ready, working, tt)
		"sandwich":
			_tool_sandwich(ci, p, s, done, ready)
		"water":
			_tool_water(ci, p, s, done, ready)
		"cigarette":
			_tool_cigarette(ci, p, s, done, ready)


static func _tool_tea(ci: CanvasItem, p: Vector2, s: float, done: int, ready: bool, working: bool, tt: float) -> void:
	# بوتاجاز
	rrect(ci, Rect2(p.x - s * 0.46, p.y + s * 0.28, s * 0.92, s * 0.14), 4.0, Color("#22262e"))
	rrect(ci, Rect2(p.x - s * 0.42, p.y + s * 0.29, s * 0.84, s * 0.05), 3.0, Color("#33383f"))
	# عين البوتاجاز
	var ring := Color("#4a2a12") if not working else Color("#ff7a2a")
	ellipse(ci, Vector2(p.x, p.y + s * 0.30), s * 0.22, s * 0.055, ring)
	if working:
		ellipse(ci, Vector2(p.x, p.y + s * 0.28), s * 0.16, s * 0.04, Color("#ffb457"))
	# براد
	var body := Color("#c9ced6") if done < 3 else Color("#e8edf4")
	rrect(ci, Rect2(p.x - s * 0.28, p.y - s * 0.10, s * 0.56, s * 0.40), s * 0.10, body)
	rrect(ci, Rect2(p.x - s * 0.24, p.y - s * 0.06, s * 0.20, s * 0.30), s * 0.06, Color(1, 1, 1, 0.35))
	# الغطا والمقبض
	rrect(ci, Rect2(p.x - s * 0.09, p.y - s * 0.18, s * 0.18, s * 0.09), 3.0, Color("#aeb4bd"))
	ci.draw_arc(Vector2(p.x + s * 0.30, p.y + s * 0.04), s * 0.16, -PI * 0.45, PI * 0.45, 12, Color("#9aa0a8"), 4.0)
	# بوز
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(p.x - s * 0.27, p.y - s * 0.02), Vector2(p.x - s * 0.44, p.y - s * 0.10),
		Vector2(p.x - s * 0.42, p.y + s * 0.02), Vector2(p.x - s * 0.26, p.y + s * 0.08),
	]), body)
	# بخار
	if working or ready:
		for i in range(3):
			var ph := fmod(tt * 1.6 + float(i) * 0.33, 1.0)
			var y := p.y - s * 0.20 - ph * s * 0.34
			var x := p.x - s * 0.08 + float(i) * s * 0.09 + sin(ph * 6.0 + float(i)) * s * 0.03
			ci.draw_circle(Vector2(x, y), s * (0.030 + 0.020 * ph), Color(1, 1, 1, 0.30 * (1.0 - ph)))
	# لمبة حمرا لما يبقى جاهز
	if ready:
		ci.draw_circle(Vector2(p.x + s * 0.34, p.y - s * 0.16), s * 0.045, Color("#ff5f4a"))
		ci.draw_circle(Vector2(p.x + s * 0.34, p.y - s * 0.16), s * 0.10, Color(1.0, 0.35, 0.25, 0.25))


static func _tool_sandwich(ci: CanvasItem, p: Vector2, s: float, done: int, ready: bool) -> void:
	# لوح تقطيع
	rrect(ci, Rect2(p.x - s * 0.50, p.y + s * 0.16, s * 1.00, s * 0.22), 6.0, Color("#8a5a30"))
	rrect(ci, Rect2(p.x - s * 0.50, p.y + s * 0.16, s * 1.00, s * 0.07), 5.0, Color("#a9703e"))
	ci.draw_line(Vector2(p.x + s * 0.30, p.y + s * 0.18), Vector2(p.x + s * 0.30, p.y + s * 0.36), Color(0, 0, 0, 0.25), 2.0)
	# الطبقات
	var base_y := p.y + s * 0.14
	if done >= 1:
		rrect(ci, Rect2(p.x - s * 0.30, base_y - s * 0.08, s * 0.60, s * 0.10), 4.0, Color("#e0b072"))
	if done >= 2:
		rrect(ci, Rect2(p.x - s * 0.28, base_y - s * 0.16, s * 0.56, s * 0.08), 3.0, Color("#f2cf6a"))
	if done >= 3:
		rrect(ci, Rect2(p.x - s * 0.26, base_y - s * 0.23, s * 0.52, s * 0.08), 3.0, Color("#79b04a"))
		rrect(ci, Rect2(p.x - s * 0.30, base_y - s * 0.29, s * 0.60, s * 0.07), 4.0, Color("#d8a35c"))
	if done >= 1 and done < 3:
		ci.draw_circle(Vector2(p.x + s * 0.05, base_y - s * 0.19), s * 0.02, Color(1, 1, 1, 0.5))
	if ready:
		glow_small(ci, p + Vector2(0, -s * 0.10), s * 0.55, Color(1.0, 0.85, 0.45, 0.30))


static func _tool_water(ci: CanvasItem, p: Vector2, s: float, done: int, ready: bool) -> void:
	# تلاجة
	rrect(ci, Rect2(p.x - s * 0.36, p.y - s * 0.40, s * 0.72, s * 0.80), s * 0.08, Color("#b9c3cc"))
	rrect(ci, Rect2(p.x - s * 0.31, p.y - s * 0.35, s * 0.62, s * 0.70), s * 0.06, Color("#cdd6de"))
	# باب مفتوح لو فيه ميه جاهزة
	var door_x := p.x - s * 0.31
	var door_w := s * 0.62
	if ready:
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(door_x, p.y - s * 0.35), Vector2(door_x - s * 0.30, p.y - s * 0.42),
			Vector2(door_x - s * 0.30, p.y + s * 0.24), Vector2(door_x, p.y + s * 0.35),
		]), Color("#e6edf3"))
		rrect(ci, Rect2(p.x - s * 0.16, p.y - s * 0.10, s * 0.20, s * 0.36), s * 0.05, Color("#4a9fd8"))
		rrect(ci, Rect2(p.x - s * 0.12, p.y - s * 0.18, s * 0.12, s * 0.10), 3.0, Color("#e8eef4"))
	else:
		ci.draw_rect(Rect2(p.x - s * 0.02, p.y - s * 0.35, s * 0.03, s * 0.70), Color(0, 0, 0, 0.15))
		rrect(ci, Rect2(p.x + s * 0.18, p.y - s * 0.10, s * 0.04, s * 0.22), 2.0, Color("#8b959e"))
	# لمبة
	ci.draw_circle(Vector2(p.x + s * 0.26, p.y - s * 0.30), s * 0.035, Color("#7fe0a0") if ready else Color("#4a5560"))


static func _tool_cigarette(ci: CanvasItem, p: Vector2, s: float, done: int, ready: bool) -> void:
	# رف
	rrect(ci, Rect2(p.x - s * 0.46, p.y + s * 0.02, s * 0.92, s * 0.08), 3.0, Color("#3a2416"))
	rrect(ci, Rect2(p.x - s * 0.46, p.y + s * 0.02, s * 0.92, s * 0.03), 2.0, Color("#5c3a22"))
	rrect(ci, Rect2(p.x - s * 0.46, p.y - s * 0.34, s * 0.92, s * 0.06), 3.0, Color("#3a2416"))
	# علب
	var cols := [Color("#d9d9d9"), Color("#c94b45"), Color("#d9b44a")]
	for i in range(3):
		var x := p.x - s * 0.34 + float(i) * s * 0.24
		var hgt := s * 0.30
		rrect(ci, Rect2(x, p.y - s * 0.34 + s * 0.06, s * 0.18, hgt), 2.0, cols[i])
		ci.draw_rect(Rect2(x, p.y - s * 0.28 + s * 0.06, s * 0.18, s * 0.05), Color(0, 0, 0, 0.25))
	if ready:
		rrect(ci, Rect2(p.x - s * 0.10, p.y - s * 0.12, s * 0.22, s * 0.14), 2.0, Color("#f2f2f2"))
		glow_small(ci, p + Vector2(0, -s * 0.10), s * 0.5, Color(1.0, 0.85, 0.45, 0.25))


static func glow_small(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in range(3):
		ellipse(ci, c, r * (0.4 + 0.25 * float(i)), r * (0.4 + 0.25 * float(i)), Color(col.r, col.g, col.b, col.a * 0.35 / float(i + 1)), 18)
