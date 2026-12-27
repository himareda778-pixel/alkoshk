extends SceneTree
## smoke.gd — اختبار شامل من غير شاشة: يشغّل اللعبة ويلعب سيناريو كامل ويتأكد من النتايج.
## التشغيل: godot --headless --path . --script res://test/smoke.gd --fixed-fps 60

const SaveData = preload("res://scripts/save.gd")

var game: Node
var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("[ok]   ", label)
	else:
		fails += 1
		print("[FAIL] ", label)


func wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func wait_waiting(limit: int = 300) -> Dictionary:
	for i in range(limit):
		for c in game.customers:
			if String(c["state"]) == "waiting":
				return c
		await process_frame
	return {}


func _run() -> void:
	print("=== smoke start ===")
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	root.add_child(game)
	await wait_frames(3)
	ok(game.state == 0, "اللعبة تبدأ على شاشة البداية")
	ok(game.customers.is_empty(), "مفيش زباين على شاشة البداية")

	# ---------- بداية اللعب ----------
	game.start_game()
	await wait_frames(2)
	ok(game.state == 1, "اللعب يبدأ")
	ok(game.score == 0 and game.hearts == 3 and game.combo == 0, "الأرقام تبدأ من صفر و٣ قلوب")

	# ---------- زبون يمشي ويقف ----------
	var c1: Dictionary = await wait_waiting()
	ok(not c1.is_empty(), "زبون وصل العدّاد ووقف")
	if not c1.is_empty():
		ok(String(c1["want"]) in ["tea", "sandwich"], "المستوى الأول بيطلب شاي أو ساندوتش بس")
		var want := String(c1["want"])
		game.serve(want)
		await wait_frames(2)
		ok(game.score > 0, "الخدمة الصح بتزوّد النقاط (score=%d)" % game.score)
		ok(game.combo == 1, "أول خدمة صح = كومبو ١")
		ok(String(c1["state"]) == "happy", "الزبون بيبقى مبسوط بعد الخدمة")

	# ---------- غلط ----------
	var c2: Dictionary = await wait_waiting()
	ok(not c2.is_empty(), "زبون تاني وصل")
	if not c2.is_empty():
		var wrong := "water" if String(c2["want"]) != "water" else "tea"
		var before: int = game.hearts
		game.serve(wrong)
		await wait_frames(2)
		ok(game.hearts == before - 1, "المفتاح الغلط بينقّص قلب")
		ok(game.combo == 0, "الغلط بيصفّر الكومبو")

	# ---------- الصبر يخلص ----------
	var c3: Dictionary = await wait_waiting()
	ok(not c3.is_empty(), "زبون تالت وصل")
	if not c3.is_empty():
		var before3: int = game.hearts
		c3["pat"] = 0.02
		await wait_frames(6)
		ok(game.hearts == before3 - 1, "زبون صبره خلص بينقّص قلب")

	# ---------- الخسارة ----------
	var c4: Dictionary = await wait_waiting()
	if c4.is_empty():
		game.spawn()
		c4 = await wait_waiting()
	if not c4.is_empty():
		game.hearts = 1
		c4["pat"] = 0.02
		await wait_frames(8)
	ok(game.state == 3, "تلات قلوب خلصوا = نهاية اللعب")
	ok(game.save.get("best_score", 0) >= game.score, "أفضل نتيجة اتسجلت")
	ok(FileAccess.file_exists("user://save.cfg"), "ملف الحفظ اتكتب")

	# ---------- إعادة اللعب من غير بقايا ----------
	game.start_game()
	await wait_frames(2)
	ok(game.state == 1, "اللعب بيرجع يبدأ")
	ok(game.score == 0 and game.hearts == 3 and game.combo == 0, "العدّاد اتصفّر")
	ok(game.customers.is_empty(), "مفيش زباين قديمة بعد إعادة اللعب")
	ok(game.pops.is_empty() and game.flights.is_empty() and game.bursts.is_empty(), "مفيش أثر بصري قديم")
	ok(game.pool.size() <= 8, "مجموعة الزباين مش بتكبر (pool=%d)" % game.pool.size())

	# ---------- ٦٠٠ فريم لعب آلي: مفيش تسريب ولا كراش ----------
	var max_objects := 0
	for i in range(600):
		for c in game.customers.duplicate():
			if String(c["state"]) == "waiting":
				game.serve(String(c["want"]))
		await process_frame
		max_objects = maxi(max_objects, game.customers.size() + game.pool.size())
	ok(max_objects <= 8, "عدد كائنات الزباين ثابت (أقصى %d)" % max_objects)
	ok(game.state == 1 or game.state == 3, "اللعبة لسه شغالة بعد ١٠ ثواني لعب آلي")

	# ---------- مسار الإدخال الحقيقي ----------
	game.start_game()
	await wait_frames(2)
	var c5: Dictionary = await wait_waiting()
	if not c5.is_empty():
		c5["want"] = "sandwich"
		await wait_frames(2)
		var before5: int = game.score
		# الساندوتش في ١.١ بيتجمع على ٣ خطوات، فبنضغط ٤ مرات (٣ طبقات + تسليم)
		for k in range(4):
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_2
			ev.pressed = true
			Input.parse_input_event(ev)
			await wait_frames(3)
			var up := InputEventKey.new()
			up.physical_keycode = KEY_2
			up.pressed = false
			Input.parse_input_event(up)
			await wait_frames(46)
		ok(game.score > before5, "٤ ضغطات على مفتاح 2 بتجمّع الساندوتش وتسلمه (score %d → %d)" % [before5, game.score])
	else:
		ok(false, "مسار الإدخال: مفيش زبون جاهز")

	# ---------- الوقفة ----------
	game._set_paused(true)
	await wait_frames(2)
	ok(game.state == 2, "الوقفة بتشتغل")
	game._set_paused(false)
	await wait_frames(2)
	ok(game.state == 1, "الوقفة بتفك")

	# ---------- الإعدادات ----------
	game.settings["muted"] = true
	SaveData.write_settings(game.settings)
	var loaded: Dictionary = SaveData.load_settings()
	ok(bool(loaded.get("muted", false)), "الإعدادات بتتحفظ وتترجع")
	game.settings["muted"] = false
	SaveData.write_settings(game.settings)

	# ---------- ملف حفظ بقيم غلط ----------
	if FileAccess.file_exists("user://save.cfg.bad"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.cfg.bad"))
	var f := FileAccess.open("user://save.cfg", FileAccess.WRITE)
	f.store_string("[game]\nbest_score=\"كلام مش رقم\"\nbest_combo=-5\n")
	f.close()
	var recovered: Dictionary = SaveData.load_save()
	ok(int(recovered.get("best_score", -1)) == 0, "ملف حفظ بقيم غلط بيرجع للافتراضي من غير كراش")
	ok(FileAccess.file_exists("user://save.cfg.bad"), "الملف الغلط بيتحفظ جنبه للمراجعة")

	# ---------- توازن الأرقام ----------
	ok(game.items.size() == 4, "الأربع أغراض محمّلين من ملف الأرقام")
	ok(float(game.bal["patience"]["base"]) > float(game.bal["patience"]["min"]), "الصبر بيقل مع المستوى")

	root.remove_child(game)
	game.free()
	await process_frame
	print("=== smoke done: %d checks, %d failed ===" % [checks, fails])
	quit(0 if fails == 0 else 1)
