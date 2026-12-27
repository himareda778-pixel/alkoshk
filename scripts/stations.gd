extends RefCounted
## stations.gd — حالة محطة التحضير الواحدة وقواعد الضغط عليها. مفيش رسم ولا زباين هنا.
## المحطة: {item, state, done, t, lock, shake, flash}
## state: "empty" | "working" | "ready" | "locked"

const R = preload("res://scripts/recipes.gd")

const STATE_EMPTY := "empty"
const STATE_WORKING := "working"
const STATE_READY := "ready"
const LOCK_TIME := 0.6


static func make(item_id: String) -> Dictionary:
	return {
		"item": item_id,
		"state": STATE_EMPTY,
		"done": 0,
		"t": 0.0,
		"lock": 0.0,
		"shake": 0.0,
		"flash": 0.0,
		"burn": 0.0,
		"started": false,
	}


static func clear(st: Dictionary) -> void:
	st["state"] = STATE_EMPTY
	st["done"] = 0
	st["t"] = 0.0
	st["burn"] = 0.0


## بيحرّك المؤقت. بيرجع "became_ready" لو المحطة خلصت في اللحظة دي.
static func tick(st: Dictionary, delta: float) -> String:
	var out := ""
	st["shake"] = maxf(0.0, float(st["shake"]) - delta * 4.0)
	st["flash"] = maxf(0.0, float(st["flash"]) - delta * 3.0)
	if float(st["lock"]) > 0.0:
		st["lock"] = maxf(0.0, float(st["lock"]) - delta)
		if float(st["lock"]) <= 0.0 and String(st["state"]) == "locked":
			st["state"] = STATE_EMPTY
		return out
	if String(st["state"]) != STATE_WORKING:
		return out
	if not bool(st.get("started", false)):
		return out
	var item := String(st["item"])
	var idx := int(st["done"])
	if idx >= R.step_count(item):
		st["state"] = STATE_READY
		st["started"] = false
		return "became_ready"
	var dur := R.step_duration(item, idx)
	st["t"] = float(st["t"]) + delta
	if float(st["t"]) >= dur:
		st["t"] = 0.0
		st["done"] = idx + 1
		if int(st["done"]) >= R.step_count(item):
			st["state"] = STATE_READY
			st["started"] = false
			out = "became_ready"
		elif R.step_is_auto(item, int(st["done"])):
			# الخطوة اللي بعدها بتمشي لوحدها (زي الاستنى على البابور)
			st["started"] = true
		else:
			st["started"] = false
			st["flash"] = 1.0
	return out


## ضغطة على المحطة. بيرجع ديكشنري: {ok, serve, reason}
## reason: "busy" | "locked" | "no_order" | "started" | "step" | "ready"
static func press(st: Dictionary, has_order: bool) -> Dictionary:
	if float(st["lock"]) > 0.0 or String(st["state"]) == "locked":
		st["shake"] = 1.0
		return {"ok": false, "serve": false, "reason": "locked"}
	var item := String(st["item"])
	if String(st["state"]) == STATE_EMPTY:
		if not has_order:
			st["shake"] = 1.0
			return {"ok": false, "serve": false, "reason": "no_order"}
		st["state"] = STATE_WORKING
		st["done"] = 0
		st["t"] = 0.0
		if R.step_count(item) == 0:
			st["state"] = STATE_READY
			return {"ok": true, "serve": true, "reason": "ready"}
		# خطوات بتبدأ فورًا
		var idx := 0
		while idx < R.step_count(item) and R.step_duration(item, idx) <= 0.0001:
			idx += 1
		st["done"] = idx
		if idx >= R.step_count(item):
			st["state"] = STATE_READY
			return {"ok": true, "serve": true, "reason": "ready"}
		st["t"] = 0.0
		st["started"] = true
		return {"ok": true, "serve": false, "reason": "started"}
	if String(st["state"]) == STATE_READY:
		return {"ok": true, "serve": true, "reason": "ready"}
	# شغالة: لو الخطوة الجاهزة محتاجة ضغطة، الضغطة بتقدمها
	var idx2 := int(st["done"])
	if idx2 < R.step_count(item) and not bool(st.get("started", false)):
		# مستنية ضغطة (الخطوة اللي فاتت خلصت)
		st["t"] = 0.0
		st["started"] = true
		return {"ok": true, "serve": false, "reason": "step"}
	st["shake"] = 0.6
	return {"ok": false, "serve": false, "reason": "busy"}


static func lock(st: Dictionary, t: float = LOCK_TIME) -> void:
	st["lock"] = t
	st["state"] = "locked"
	st["done"] = 0
	st["t"] = 0.0
	st["started"] = false
	st["shake"] = 1.0


static func progress(st: Dictionary) -> float:
	var item := String(st["item"])
	if String(st["state"]) == STATE_READY:
		return 1.0
	var n := R.step_count(item)
	if n <= 0:
		return 0.0
	var cur := R.step_duration(item, int(st["done"]))
	var partial := 0.0
	if cur > 0.0001:
		partial = clampf(float(st["t"]) / cur, 0.0, 1.0)
	return clampf((float(st["done"]) + partial) / float(n), 0.0, 1.0)


static func label(st: Dictionary) -> String:
	var item := String(st["item"])
	if String(st["state"]) == "locked":
		return "استنى"
	if String(st["state"]) == STATE_READY:
		return R.READY_LABEL
	if String(st["state"]) == STATE_EMPTY:
		return R.EMPTY_LABEL
	return R.progress_label(item, int(st["done"]))
