extends Node2D
## game.gd — حالة اللعبة والمنطق والمدخلات. الرسم مقسوم: المشهد في world.gd، الزباين هنا.

const Art = preload("res://scripts/art.gd")
const World = preload("res://scripts/world.gd")
const SaveData = preload("res://scripts/save.gd")
const UI = preload("res://scripts/ui.gd")
const Stations = preload("res://scripts/stations.gd")
const Recipes = preload("res://scripts/recipes.gd")

enum St { MENU, PLAYING, PAUSED, OVER }

const SPOTS := [Vector2(230, 440), Vector2(640, 440), Vector2(1050, 440)]
const ITEM_X := [250.0, 500.0, 780.0, 1030.0]
const WALK_SPEED := 240.0
const MAX_ACTIVE := 3
const POOL_SIZE := 8
const HEART_MAX := 3

const BAL_DEFAULT := {
	"levels": {"score_step": 55, "max_level": 9},
	"spawn": {"base_interval": 2.55, "min_interval": 0.88, "step": 0.17, "first_delay": 1.1},
	"patience": {"base": 9.5, "min": 3.4, "step": 0.62, "drain_base": 1.0, "drain_step": 0.055},
	"score": {"serve_points": 10, "combo_step": 2, "combo_cap": 10, "fast_bonus": 5, "fast_threshold": 0.6},
	"items": [
		{"id": "tea", "name": "شاي", "key": 1, "accent": "#e0a13f", "unlock": 1},
		{"id": "sandwich", "name": "ساندوتش", "key": 2, "accent": "#8fbf5a", "unlock": 1},
		{"id": "water", "name": "مياه", "key": 3, "accent": "#49a7e6", "unlock": 2},
		{"id": "cigarette", "name": "سيجارة", "key": 4, "accent": "#d9534f", "unlock": 3},
	],
}

var bal: Dictionary = {}
var items: Array = []

var state: int = St.MENU
var score := 0
var hearts := HEART_MAX
var combo := 0
var best_combo := 0
var served := 0
var level := 1
var spawn_timer := 0.0
var t := 0.0
var shake := 0.0
var flash := 0.0
var flash_col := Color("#e8564f")
var heart_flash := 0.0
var clock_min := 0

var stations: Array = []
var customers: Array = []
var pool: Array = []
var spot_owner: Dictionary = {}
var next_id := 1

var pops: Array = []
var flights: Array = []
var bursts: Array = []

var save: Dictionary = {}
var settings: Dictionary = {}
var new_best := false

var ui: CanvasLayer
var tex_glow: Texture2D
var tex_vignette: Texture2D
var tex_sky: Texture2D
var sfx: Dictionary = {}
var rng := RandomNumberGenerator.new()
var stars: Array = []
var skyline: Array = []


func _ready() -> void:
	Engine.max_fps = 60
	rng.seed = 20261227
	_load_balance()
	save = SaveData.load_save()
	settings = SaveData.load_settings()
	tex_glow = Art.make_glow_tex(128)
	tex_vignette = Art.make_vignette_tex(192)
	tex_sky = Art.make_sky_tex(256)
	_build_skyline()
	_register_actions()
	_make_audio()
	ui = UI.new()
	add_child(ui)
	ui.setup(load("res://assets/fonts/NotoSansArabic-Bold.ttf"), load("res://assets/fonts/NotoSansArabic-Regular.ttf"))
	for it in items:
		stations.append(Stations.make(String(it["id"])))
	ui.set_item_names(items)
	_apply_settings()
	state = St.MENU
	ui.show_menu(int(save.get("best_score", 0)))
	print("[game] ready state=MENU best=", save.get("best_score", 0))
	_maybe_capture()


# ---------------------------------------------------------------- إعداد

func _load_balance() -> void:
	var data: Variant = null
	if FileAccess.file_exists("res://data/balance.json"):
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if typeof(data) != TYPE_DICTIONARY:
		print("[balance] ملف الأرقام مش موجود أو تالف — استخدمت الافتراضي")
		bal = BAL_DEFAULT.duplicate(true)
	else:
		bal = {}
		for section in BAL_DEFAULT.keys():
			if section == "items":
				var list: Variant = data.get("items", null)
				if typeof(list) == TYPE_ARRAY and list.size() == 4:
					var ok := true
					for it in list:
						if typeof(it) != TYPE_DICTIONARY or not it.has("id") or not it.has("name") or not it.has("key"):
							ok = false
					bal["items"] = list if ok else BAL_DEFAULT["items"].duplicate(true)
				else:
					bal["items"] = BAL_DEFAULT["items"].duplicate(true)
			else:
				var src: Variant = data.get(section, null)
				var out: Dictionary = {}
				for k in BAL_DEFAULT[section].keys():
					var dv: Variant = BAL_DEFAULT[section][k]
					if typeof(src) == TYPE_DICTIONARY and src.has(k) and (typeof(src[k]) == TYPE_INT or typeof(src[k]) == TYPE_FLOAT):
						out[k] = float(src[k])
					else:
						out[k] = dv
				bal[section] = out
	items = bal["items"]
	for i in range(items.size()):
		items[i]["index"] = i
		if not items[i].has("accent"):
			items[i]["accent"] = "#ffffff"


func _item_name(id: String) -> String:
	for it in items:
		if it["id"] == id:
			return String(it["name"])
	return "؟"


func _item_index(id: String) -> int:
	for i in range(items.size()):
		if items[i]["id"] == id:
			return i
	return 0


func _item_accent(id: String) -> Color:
	for it in items:
		if it["id"] == id:
			return Color(String(it.get("accent", "#ffffff")))
	return Color.WHITE


func _build_skyline() -> void:
	stars.clear()
	for i in range(46):
		stars.append({
			"p": Vector2(rng.randf_range(30, 1250), rng.randf_range(8, 210)),
			"s": rng.randf_range(0.7, 1.9),
			"a": rng.randf_range(0.18, 0.75),
			"ph": rng.randf_range(0.0, TAU),
		})
	skyline.clear()
	# طبقة بعيدة: عمارات فيها شبابيك مولّعة
	var x := -30.0
	while x < 1320.0:
		var w := rng.randf_range(70, 130)
		var h := rng.randf_range(90, 200)
		var wins: Array = []
		for row in range(int(h / 34.0)):
			for col in range(int(w / 30.0)):
				if rng.randf() < 0.40:
					wins.append(Vector2(10.0 + col * 30.0, 14.0 + row * 34.0))
		skyline.append({"x": x, "w": w, "h": h, "wins": wins, "near": false})
		x += w + rng.randf_range(4, 16)
	# طبقة قريبة: كتل أغمق على الجناب
	for spec in [[-20.0, 210.0, 300.0], [180.0, 150.0, 240.0], [900.0, 190.0, 290.0], [1090.0, 210.0, 330.0]]:
		var wins2: Array = []
		var bw: float = spec[1]
		var bh: float = spec[2]
		for row in range(int(bh / 42.0)):
			for col in range(int(bw / 40.0)):
				if rng.randf() < 0.14:
					wins2.append(Vector2(14.0 + col * 40.0, 20.0 + row * 42.0))
		skyline.append({"x": spec[0], "w": bw, "h": bh, "wins": wins2, "near": true})


func _register_actions() -> void:
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4]
	var kp := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]
	var pad := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
	for i in range(4):
		var a := "serve_%d" % (i + 1)
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var e1 := InputEventKey.new()
		e1.physical_keycode = keys[i]
		InputMap.action_add_event(a, e1)
		var e2 := InputEventKey.new()
		e2.physical_keycode = kp[i]
		InputMap.action_add_event(a, e2)
		var e3 := InputEventJoypadButton.new()
		e3.button_index = pad[i]
		InputMap.action_add_event(a, e3)
	_add_action("confirm", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_START])
	_add_action("pause_game", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_add_action("toggle_fullscreen", [KEY_F11], [])
	_add_action("toggle_mute", [KEY_M], [])


func _add_action(name: String, keys: Array, pad: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in pad:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(name, j)


func _make_audio() -> void:
	for id in ["serve", "wrong", "lose", "start"]:
		var p := AudioStreamPlayer.new()
		var path := "res://assets/audio/%s.wav" % id
		if ResourceLoader.exists(path):
			p.stream = load(path)
		p.bus = "Master"
		add_child(p)
		sfx[id] = p


func _exit_tree() -> void:
	# نقفل الأصوات ونفرّغها عشان مفيش حاجة تفضل ماسكة بعد الخروج
	for p in sfx.values():
		if p is AudioStreamPlayer:
			p.stop()
			p.stream = null


func _apply_settings() -> void:
	var muted := bool(settings.get("muted", false))
	AudioServer.set_bus_mute(0, muted)
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(settings.get("master_volume", 0.8)), 0.0, 1.0)))
	var want_fs := bool(settings.get("fullscreen", false))
	if want_fs and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not want_fs and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _play(id: String) -> void:
	if bool(settings.get("muted", false)):
		return
	var p: AudioStreamPlayer = sfx.get(id, null)
	if p != null and p.stream != null:
		p.play()


# ---------------------------------------------------------------- دورة اللعب

func start_game() -> void:
	_reset_round()
	state = St.PLAYING
	spawn_timer = float(bal["spawn"]["first_delay"])
	ui.show_hud()
	_sync_hud()
	_play("start")
	print("[game] state=PLAYING")


func _reset_round() -> void:
	for c in customers:
		_release(c)
	customers.clear()
	spot_owner.clear()
	for st in stations:
		Stations.clear(st)
	pops.clear()
	flights.clear()
	bursts.clear()
	score = 0
	hearts = HEART_MAX
	combo = 0
	best_combo = 0
	served = 0
	level = 1
	clock_min = 0
	shake = 0.0
	flash = 0.0
	new_best = false
	spawn_timer = 0.0


func _game_over() -> void:
	state = St.OVER
	var best := int(save.get("best_score", 0))
	new_best = score > best
	if new_best:
		best = score
		save["best_score"] = score
	save["best_combo"] = maxi(int(save.get("best_combo", 0)), best_combo)
	save["served"] = int(save.get("served", 0)) + served
	save["shifts"] = int(save.get("shifts", 0)) + 1
	SaveData.write_save(save)
	ui.show_over(score, best, best_combo, new_best)
	_play("lose")
	print("[game] state=OVER score=%d best=%d" % [score, best])


func _set_paused(on: bool) -> void:
	if on and state == St.PLAYING:
		state = St.PAUSED
		ui.show_pause()
		print("[game] state=PAUSED")
	elif not on and state == St.PAUSED:
		state = St.PLAYING
		ui.hide_pause()
		print("[game] state=PLAYING (resumed)")


func _process(delta: float) -> void:
	t += delta
	shake = maxf(0.0, shake - delta * 46.0)
	flash = maxf(0.0, flash - delta * 2.6)
	heart_flash = maxf(0.0, heart_flash - delta * 2.0)
	_tick_effects(delta)
	_handle_input()
	if state == St.PLAYING:
		_tick_playing(delta)
	_update_station_labels()
	_update_bubbles()
	if shake > 0.4:
		position = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * shake * 0.45
	else:
		position = Vector2.ZERO
	queue_redraw()


func _handle_input() -> void:
	if Input.is_action_just_pressed("toggle_fullscreen"):
		settings["fullscreen"] = not bool(settings.get("fullscreen", false))
		_apply_settings()
		SaveData.write_settings(settings)
	if Input.is_action_just_pressed("toggle_mute"):
		settings["muted"] = not bool(settings.get("muted", false))
		_apply_settings()
		SaveData.write_settings(settings)
		_sync_hud()
	if Input.is_action_just_pressed("pause_game"):
		if state == St.PLAYING:
			_set_paused(true)
		elif state == St.PAUSED:
			_set_paused(false)
		return
	if state == St.MENU or state == St.OVER:
		if Input.is_action_just_pressed("confirm"):
			start_game()
		return
	if state != St.PLAYING:
		return
	for i in range(items.size()):
		if Input.is_action_just_pressed("serve_%d" % (i + 1)):
			press_station(i)
			break


func _tick_playing(delta: float) -> void:
	var new_level := 1 + int(minf(float(int(bal["levels"]["max_level"]) - 1), floor(float(score) / float(bal["levels"]["score_step"]))))
	if new_level != level:
		level = new_level
		print("[game] level=", level, " score=", score)
		_sync_hud()
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		if spawn():
			spawn_timer = _spawn_interval()
		else:
			spawn_timer = 0.3
	_tick_customers(delta)
	for st in stations:
		if Stations.tick(st, delta) == "became_ready":
			_play("serve")


func _spawn_interval() -> float:
	var s: Dictionary = bal["spawn"]
	var v := float(s["base_interval"]) - float(s["step"]) * float(level - 1)
	return maxf(float(s["min_interval"]), v) * rng.randf_range(0.88, 1.12)


func _patience_max() -> float:
	var p: Dictionary = bal["patience"]
	return maxf(float(p["min"]), float(p["base"]) - float(p["step"]) * float(level - 1))


func _drain() -> float:
	var p: Dictionary = bal["patience"]
	return float(p["drain_base"]) + float(p["drain_step"]) * float(level - 1)


func _item_pool() -> Array:
	var out: Array = []
	for it in items:
		if int(it.get("unlock", 1)) <= level:
			out.append(String(it["id"]))
	if out.is_empty():
		out.append(String(items[0]["id"]))
	return out


func _free_spot() -> int:
	var free: Array = []
	for i in range(SPOTS.size()):
		if not spot_owner.has(i):
			free.append(i)
	if free.is_empty():
		return -1
	# نفضّل الجهة اللي فيها زباين أقل، عشان الزباين توزّع على الكشك
	var left := 0
	var right := 0
	for c in customers:
		if float(c["x"]) < 640.0:
			left += 1
		else:
			right += 1
	if left < right:
		free.sort_custom(func(a, b): return SPOTS[a].x < SPOTS[b].x)
	elif right < left:
		free.sort_custom(func(a, b): return SPOTS[a].x > SPOTS[b].x)
	return int(free[rng.randi_range(0, free.size() - 1)])


func _make_customer(spot: int, want: String) -> Dictionary:
	var c: Dictionary
	if pool.is_empty():
		c = {}
	else:
		c = pool.pop_back()
	var side := -1.0 if SPOTS[spot].x < 640.0 else 1.0
	var styles := [0, 1, 2, 3, 0, 1, 0]
	var skins := [Color("#e3b892"), Color("#c98f62"), Color("#9c6540"), Color("#f0cba4")]
	var shirts := [Color("#3d5a80"), Color("#6b4a63"), Color("#4a6b52"), Color("#8a6a3a"), Color("#5a5f7a"), Color("#7a4a3a")]
	var trousers := [Color("#1c2230"), Color("#22262e"), Color("#2a2f3a"), Color("#1a1e26")]
	c["id"] = next_id
	next_id += 1
	c["spot"] = spot
	c["x"] = -110.0 if side < 0.0 else 1390.0
	c["side"] = side
	c["want"] = want
	c["state"] = "walk_in"
	c["pat"] = 1.0
	c["pat_max"] = _patience_max()
	c["h"] = rng.randf_range(268.0, 300.0)
	c["skin"] = skins[rng.randi_range(0, skins.size() - 1)]
	c["shirt"] = shirts[rng.randi_range(0, shirts.size() - 1)]
	c["trouser"] = trousers[rng.randi_range(0, trousers.size() - 1)]
	c["hair"] = Color(0.09, 0.07, 0.06) if rng.randf() < 0.8 else Color("#3b2a1e")
	c["style"] = styles[rng.randi_range(0, styles.size() - 1)]
	var fabrics := [Color("#7a3550"), Color("#2f4a6b"), Color("#5a3a6b"), Color("#3f5a4a"), Color("#6b4a2a"), Color("#8a3a3a")]
	c["fabric"] = fabrics[rng.randi_range(0, fabrics.size() - 1)]
	c["seed"] = rng.randf_range(0.0, 20.0)
	c["walk"] = 0.0
	c["bubble"] = 0.0
	c["timer"] = 0.0
	c["mood"] = 0.0
	return c


func spawn() -> bool:
	if customers.size() >= MAX_ACTIVE:
		return false
	var spot := _free_spot()
	if spot < 0:
		return false
	var p := _item_pool()
	var want: String = String(p[rng.randi_range(0, p.size() - 1)])
	var c := _make_customer(spot, want)
	customers.append(c)
	spot_owner[spot] = int(c["id"])
	print("[spawn] id=%d item=%s spot=%d side=%s pat=%.2f" % [int(c["id"]), want, spot, "L" if float(c["side"]) < 0.0 else "R", float(c["pat_max"])])
	return true


func _release(c: Dictionary) -> void:
	spot_owner.erase(int(c.get("spot", -1)))
	if pool.size() < POOL_SIZE:
		pool.append(c)


func _tick_customers(delta: float) -> void:
	var remove: Array = []
	for c in customers:
		var st := String(c["state"])
		match st:
			"walk_in":
				c["walk"] = float(c["walk"]) + delta * 9.0
				var tx: float = SPOTS[int(c["spot"])].x
				var nx := move_toward(float(c["x"]), tx, WALK_SPEED * delta)
				c["x"] = nx
				if absf(nx - tx) < 1.0:
					c["state"] = "waiting"
					c["pat"] = float(c["pat_max"])
					c["bubble"] = 0.001
					c["mood"] = 0.0
			"waiting":
				c["pat"] = float(c["pat"]) - _drain() * delta
				var ratio := clampf(float(c["pat"]) / maxf(0.001, float(c["pat_max"])), 0.0, 1.0)
				c["mood"] = clampf(1.0 - ratio, 0.0, 1.0)
				c["bubble"] = minf(1.0, float(c["bubble"]) + delta * 7.0)
				if float(c["pat"]) <= 0.0:
					_lose_heart(c, "timeout")
			"happy", "angry":
				c["timer"] = float(c["timer"]) - delta
				if float(c["timer"]) <= 0.0:
					c["state"] = "walk_off"
					c["bubble"] = maxf(0.0, float(c["bubble"]) - delta * 6.0)
			"walk_off":
				c["walk"] = float(c["walk"]) + delta * 9.0
				c["x"] = float(c["x"]) + float(c["side"]) * WALK_SPEED * delta
				c["bubble"] = maxf(0.0, float(c["bubble"]) - delta * 4.0)
				# المكان بيفضل محجوز لحد ما الزبون يبعد، عشان محدش يقف فوقه
				var sp := int(c["spot"])
				if spot_owner.get(sp, -1) == int(c["id"]) and absf(float(c["x"]) - float(SPOTS[sp].x)) > 135.0:
					spot_owner.erase(sp)
				if float(c["x"]) < -140.0 or float(c["x"]) > 1420.0:
					remove.append(c)
	for c in remove:
		customers.erase(c)
		_release(c)


func _has_order(item_id: String) -> bool:
	for c in customers:
		if String(c["state"]) == "waiting" and String(c["want"]) == item_id:
			return true
	return false


func press_station(i: int) -> void:
	if state != St.PLAYING or i < 0 or i >= stations.size():
		return
	var st: Dictionary = stations[i]
	var item := String(st["item"])
	var res: Dictionary = Stations.press(st, _has_order(item))
	if bool(res.get("serve", false)):
		serve(item)
		return
	if bool(res.get("ok", false)):
		return
	match String(res.get("reason", "")):
		"no_order":
			# مفيش حد طالب الحاجة دي: الكومبو يتصفّر والمحطة تتقفل شوية
			combo = 0
			Stations.lock(st, 0.6)
			_play("wrong")
			_sync_hud()
			print("[station] no_order item=%s" % item)
		_:
			pass


func serve(item_id: String) -> void:
	if state != St.PLAYING:
		return
	var target: Dictionary = {}
	for c in customers:
		if String(c["state"]) == "waiting" and String(c["want"]) == item_id:
			if target.is_empty() or float(c["pat"]) < float(target["pat"]):
				target = c
	if target.is_empty():
		var victim: Dictionary = {}
		for c in customers:
			if String(c["state"]) == "waiting":
				if victim.is_empty() or float(c["pat"]) < float(victim["pat"]):
					victim = c
		if not victim.is_empty():
			print("[serve] wrong item=%s (wanted %s)" % [item_id, String(victim["want"])])
			_lose_heart(victim, "wrong")
		return
	combo += 1
	best_combo = maxi(best_combo, combo)
	var sc: Dictionary = bal["score"]
	var pts := int(sc["serve_points"]) + int(mini(combo - 1, int(sc["combo_cap"])) * int(sc["combo_step"]))
	var ratio := float(target["pat"]) / maxf(0.001, float(target["pat_max"]))
	var fast := ratio > float(sc["fast_threshold"])
	if fast:
		pts += int(sc["fast_bonus"])
	score += pts
	served += 1
	clock_min += 1
	target["state"] = "happy"
	target["timer"] = 0.42
	target["mood"] = 0.0
	spot_owner.erase(int(target["spot"]))
	var head := Vector2(float(target["x"]), float(target["y_feet"]) - float(target["h"]) * 0.93)
	pops.append({"pos": head + Vector2(0, -14), "text": "+%d" % pts, "col": Color("#ffd27a") if fast else Color("#dbe8ff"), "life": 0.95, "ttl": 0.95, "size": 26})
	flights.append({"from": Vector2(ITEM_X[_item_index(item_id)], 626.0), "to": head, "id": item_id, "life": 0.26, "ttl": 0.26})
	bursts.append({"pos": head + Vector2(0, 16), "col": _item_accent(item_id), "life": 0.5, "ttl": 0.5, "n": 9, "seed": rng.randf_range(0.0, 10.0)})
	shake = maxf(shake, 2.2)
	_play("serve")
	_sync_hud()
	print("[serve] ok item=%s score=%d combo=%d hearts=%d" % [item_id, score, combo, hearts])


func _lose_heart(c: Dictionary, reason: String) -> void:
	combo = 0
	hearts -= 1
	heart_flash = 1.0
	shake = 13.0
	flash = 0.85
	flash_col = Color("#e8564f")
	c["state"] = "angry"
	c["timer"] = 0.5
	c["mood"] = 1.0
	spot_owner.erase(int(c["spot"]))
	var head := Vector2(float(c["x"]), float(c["y_feet"]) - float(c["h"]) * 0.93)
	pops.append({"pos": head + Vector2(0, -18), "text": "-1", "col": Color("#ff8a7e"), "life": 0.9, "ttl": 0.9, "size": 28})
	_play("wrong")
	_sync_hud()
	print("[hurt] reason=%s hearts=%d score=%d" % [reason, hearts, score])
	if hearts <= 0:
		_game_over()


func _sync_hud() -> void:
	ui.set_hud(score, int(save.get("best_score", 0)), combo, level, bool(settings.get("muted", false)))


func _update_station_labels() -> void:
	var labels: Array = []
	for st in stations:
		labels.append(Stations.label(st))
	ui.set_station_steps(labels)


func _update_bubbles() -> void:
	if state != St.PLAYING:
		ui.set_bubbles([])
		return
	var list: Array = []
	for i in range(customers.size()):
		if i >= 4:
			break
		var c: Dictionary = customers[i]
		var alpha := float(c["bubble"])
		if alpha <= 0.02 or String(c["state"]) == "walk_off":
			list.append({"visible": false})
			continue
		var head_top := float(c["y_feet"]) - float(c["h"]) - 4.0
		var by := head_top - 74.0 - 16.0
		list.append({"visible": true, "x": float(c["x"]) - 85.0, "y": by, "text": _item_name(String(c["want"])), "alpha": clampf(alpha, 0.0, 1.0)})
	ui.set_bubbles(list)


func _tick_effects(delta: float) -> void:
	var i := pops.size() - 1
	while i >= 0:
		pops[i]["ttl"] = float(pops[i]["ttl"]) - delta
		pops[i]["pos"] = Vector2(pops[i]["pos"]) + Vector2(0, -34.0 * delta)
		if float(pops[i]["ttl"]) <= 0.0:
			pops.remove_at(i)
		i -= 1
	i = flights.size() - 1
	while i >= 0:
		flights[i]["ttl"] = float(flights[i]["ttl"]) - delta
		if float(flights[i]["ttl"]) <= 0.0:
			flights.remove_at(i)
		i -= 1
	i = bursts.size() - 1
	while i >= 0:
		bursts[i]["ttl"] = float(bursts[i]["ttl"]) - delta
		if float(bursts[i]["ttl"]) <= 0.0:
			bursts.remove_at(i)
		i -= 1


# ---------------------------------------------------------------- لقطات الشاشة (أداة تطوير، بتشتغل بأمر من سطر الأوامر بس)

func _maybe_capture() -> void:
	var mode := ""
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			mode = a.substr(10)
		elif a.begins_with("--shot="):
			out_path = a.substr(7)
	if mode == "":
		return
	if out_path == "":
		out_path = "user://shot_%s.png" % mode
	_capture_flow(mode, out_path)


func _capture_flow(mode: String, out_path: String) -> void:
	if mode == "auto":
		_autoplay()
		return
	match mode:
		"play":
			_demo_play()
		"over":
			_demo_over()
		"busy":
			_demo_play(true)
		"pause":
			_demo_play()
			state = St.PAUSED
			ui.show_pause()
		_:
			state = St.MENU
			ui.show_menu(int(save.get("best_score", 0)))
	for i in range(4):
		await get_tree().process_frame
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out_path)
	print("[capture] mode=%s path=%s %dx%d err=%d" % [mode, out_path, img.get_width(), img.get_height(), err])
	get_tree().quit(0)


func _autoplay() -> void:
	# لعب آلي سريع: يشغّل المنطق الحقيقي ويتأكد إن اللعبة بتشتغل في النسخة المصدّرة
	start_game()
	var frames := 0
	while frames < 420 and state == St.PLAYING:
		for c in customers.duplicate():
			if String(c["state"]) == "waiting":
				serve(String(c["want"]))
		await get_tree().process_frame
		frames += 1
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var prim := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("[perf] draw_calls=%d objects=%d primitives=%d" % [dc, objs, prim])
	print("[autoplay] frames=%d state=%d score=%d served=%d level=%d hearts=%d" % [frames, state, score, served, level, hearts])
	get_tree().quit(0)


func _demo_play(busy: bool = false) -> void:
	start_game()
	score = 186
	combo = 5
	best_combo = 5
	served = 14
	hearts = 2
	level = 4
	customers.clear()
	spot_owner.clear()
	var wants := ["tea", "sandwich", "water"]
	var ratios := [0.86, 0.34, 0.66]
	for i in range(3):
		var c := _make_customer(i, wants[i])
		c["state"] = "waiting"
		c["x"] = SPOTS[i].x
		c["pat_max"] = _patience_max()
		c["pat"] = float(c["pat_max"]) * float(ratios[i])
		c["mood"] = 1.0 - float(ratios[i])
		c["bubble"] = 1.0
		c["y_feet"] = SPOTS[i].y
		customers.append(c)
		spot_owner[i] = int(c["id"])
	# محطات في نص التحضير
	var tea: Dictionary = stations[0]
	tea["state"] = "working"
	tea["done"] = 1
	tea["started"] = true
	tea["t"] = 2.2 if busy else 1.1
	var sw: Dictionary = stations[1]
	sw["state"] = "working"
	sw["done"] = 2 if busy else 1
	sw["started"] = false
	sw["t"] = 0.0
	if busy:
		var cig: Dictionary = stations[3]
		cig["state"] = "ready"
		cig["done"] = 1
	else:
		var water: Dictionary = stations[2]
		water["state"] = "empty"
	_sync_hud()
	_update_station_labels()


func _demo_over() -> void:
	_demo_play()
	score = 412
	best_combo = 9
	hearts = 0
	state = St.OVER
	ui.show_over(score, 520, best_combo, false)


# ---------------------------------------------------------------- الرسم

func _draw() -> void:
	World.draw_background(self)
	World.draw_street(self)
	# الزباين
	for c in customers:
		var feet := Vector2(float(c["x"]), SPOTS[int(c["spot"])].y)
		c["y_feet"] = feet.y
		var moving := String(c["state"]) == "walk_in" or String(c["state"]) == "walk_off"
		var p := {
			"h": float(c["h"]), "skin": c["skin"], "shirt": c["shirt"], "trouser": c["trouser"],
			"hair": c["hair"], "fabric": c["fabric"], "style": int(c["style"]), "seed": float(c["seed"]), "moving": moving,
		}
		var rim := 1.0 if float(c["x"]) < 640.0 else -1.0
		Art.draw_person(self, feet, p, float(c["mood"]), float(c["walk"]), 1.0, rim)
	World.draw_counter(self, items, stations)
	# الفقاعات وشريط الصبر
	for c in (customers if state == St.PLAYING else []):
		var alpha := clampf(float(c["bubble"]), 0.0, 1.0)
		if alpha <= 0.02:
			continue
		var head_top: float = float(SPOTS[int(c["spot"])].y) - float(c["h"]) - 4.0
		var bar_y: float = head_top - 14.0
		var rect := Rect2(float(c["x"]) - 85.0, bar_y - 74.0, 170.0, 58.0)
		var accent := _item_accent(String(c["want"]))
		Art.draw_bubble(self, rect, accent, float(c["x"]), alpha)
		Art.draw_item(self, String(c["want"]), Vector2(rect.position.x + 27.0, rect.position.y + 29.0), 34.0, alpha)
		var ratio := clampf(float(c["pat"]) / maxf(0.001, float(c["pat_max"])), 0.0, 1.0)
		if String(c["state"]) == "waiting":
			Art.draw_patience(self, Vector2(float(c["x"]), bar_y), 118.0, ratio, alpha)
	World.draw_effects(self, pops, flights, bursts)
	World.draw_hud_shapes(self, hearts, HEART_MAX, heart_flash, shake)
	World.draw_overlays(self)
