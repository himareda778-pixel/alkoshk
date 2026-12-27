extends RefCounted
## save.gd — المكان الوحيد اللي بيكتب ويقرا ملفات الحفظ والإعدادات.

const SAVE_PATH := "user://save.cfg"
const SETTINGS_PATH := "user://settings.cfg"

const SAVE_DEFAULTS := {
	"best_score": 0,
	"best_combo": 0,
	"served": 0,
	"shifts": 0,
}

const SETTINGS_DEFAULTS := {
	"muted": false,
	"fullscreen": false,
	"master_volume": 0.8,
}


static func load_save() -> Dictionary:
	var d := SAVE_DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	var err := cf.load(SAVE_PATH)
	if err != OK:
		if err != ERR_FILE_NOT_FOUND and err != ERR_CANT_OPEN:
			_quarantine(SAVE_PATH)
			print("[save] ملف الحفظ تالف، بدأت من جديد (err=", err, ")")
		return d
	var bad := false
	for k in d.keys():
		var v: Variant = cf.get_value("game", k, d[k])
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			var fv := float(v)
			if is_nan(fv) or fv < 0.0 or fv > 1.0e9:
				bad = true
				break
			d[k] = int(fv)
		elif typeof(v) == TYPE_STRING and String(v).is_valid_int():
			d[k] = int(String(v))
		else:
			bad = true
			break
	if bad:
		_quarantine(SAVE_PATH)
		print("[save] قيم غير سليمة في ملف الحفظ، رجعت للافتراضي")
		return SAVE_DEFAULTS.duplicate()
	return d


static func write_save(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in SAVE_DEFAULTS.keys():
		cf.set_value("game", k, int(d.get(k, SAVE_DEFAULTS[k])))
	cf.set_value("game", "stamp", Time.get_datetime_string_from_system())
	var err := cf.save(SAVE_PATH)
	if err != OK:
		print("[save] تعذّر الحفظ: ", err)


static func load_settings() -> Dictionary:
	var d := SETTINGS_DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	var err := cf.load(SETTINGS_PATH)
	if err != OK:
		return d
	for k in d.keys():
		var v: Variant = cf.get_value("settings", k, d[k])
		if typeof(v) == typeof(d[k]) or (typeof(d[k]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
			d[k] = v
		else:
			print("[settings] قيمة غير سليمة: ", k)
	return d


static func write_settings(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in SETTINGS_DEFAULTS.keys():
		cf.set_value("settings", k, d.get(k, SETTINGS_DEFAULTS[k]))
	var err := cf.save(SETTINGS_PATH)
	if err != OK:
		print("[settings] تعذّر الحفظ: ", err)


static func _quarantine(path: String) -> void:
	# ننقل الملف التالف جنبه بدل ما نمسحه، عشان يبقى فيه أثر لو احتاجه
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var bytes := f.get_buffer(f.get_length())
	f.close()
	var out := FileAccess.open(path + ".bad", FileAccess.WRITE)
	if out != null:
		out.store_buffer(bytes)
		out.close()
