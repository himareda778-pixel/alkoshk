extends RefCounted
## recipes.gd — وصفات التحضير: بيانات وأوقات وخطوات. مفيش رسم ولا حالة لعبة هنا.
## المحطة في game.gd هي اللي بتمشي على الوصفة دي.

const READY_LABEL := "جاهز"
const EMPTY_LABEL := "فاضي"

const RECIPES := {
	"tea": {
		"name": "شاي",
		"steps": [
			{"id": "boil", "label": "شغّل البابور", "dur": 0.3},
			{"id": "wait", "label": "استنى يغلي", "dur": 4.0, "auto": true},
			{"id": "pour", "label": "اسكب", "dur": 0.3},
		],
	},
	"sandwich": {
		"name": "ساندوتش",
		"steps": [
			{"id": "bread", "label": "عيش", "dur": 0.7},
			{"id": "cheese", "label": "جبنة", "dur": 0.7},
			{"id": "filling", "label": "حشو", "dur": 0.7},
		],
	},
	"water": {
		"name": "مياه",
		"steps": [
			{"id": "grab", "label": "اسحب", "dur": 0.0},
		],
	},
	"cigarette": {
		"name": "سيجارة",
		"steps": [
			{"id": "grab", "label": "اسحب", "dur": 0.0},
		],
	},
}

# أوزان الطلب حسب المستوى: بداية اللعبة حاجات سريعة، وبعدين المطبخ.
const WEIGHTS_EARLY := {"tea": 0.15, "sandwich": 0.20, "water": 0.33, "cigarette": 0.32}
const WEIGHTS_LATE := {"tea": 0.36, "sandwich": 0.34, "water": 0.16, "cigarette": 0.14}
const WEIGHT_SHIFT_LEVEL := 3


static func has(id: String) -> bool:
	return RECIPES.has(id)


static func name_of(id: String) -> String:
	if not RECIPES.has(id):
		return "؟"
	return String(RECIPES[id]["name"])


static func steps(id: String) -> Array:
	if not RECIPES.has(id):
		return []
	return RECIPES[id]["steps"]


static func step_count(id: String) -> int:
	return steps(id).size()


static func step_label(id: String, index: int) -> String:
	var s := steps(id)
	if index < 0 or index >= s.size():
		return READY_LABEL
	return String(s[index]["label"])


static func step_id(id: String, index: int) -> String:
	var s := steps(id)
	if index < 0 or index >= s.size():
		return "ready"
	return String(s[index]["id"])


static func step_is_auto(id: String, index: int) -> bool:
	var s := steps(id)
	if index < 0 or index >= s.size():
		return false
	return bool(s[index].get("auto", false))


static func step_duration(id: String, index: int) -> float:
	var s := steps(id)
	if index < 0 or index >= s.size():
		return 0.0
	return float(s[index]["dur"])


static func total_time(id: String) -> float:
	var t := 0.0
	for s in steps(id):
		t += float(s["dur"])
	return t


static func is_instant(id: String) -> bool:
	return total_time(id) <= 0.001


## الحاجة اللي بتتقدم: الخطوة الحالية، أو "جاهز" لو خلصت.
static func progress_label(id: String, done_steps: int) -> String:
	if done_steps >= step_count(id):
		return READY_LABEL
	return step_label(id, done_steps)


static func progress_ratio(id: String, done_steps: int, partial: float) -> float:
	var n := step_count(id)
	if n <= 0:
		return 1.0
	var whole := clampf(float(done_steps) / float(n), 0.0, 1.0)
	if done_steps >= n:
		return 1.0
	return clampf(whole + partial / float(n), 0.0, 1.0)


## احتمال إن الغرض يتطلب في المستوى ده.
static func weight_for_level(id: String, level: int) -> float:
	var table: Dictionary = WEIGHTS_EARLY if level < WEIGHT_SHIFT_LEVEL else WEIGHTS_LATE
	return float(table.get(id, 0.0))


static func weighted_pick(ids: Array, level: int, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for id in ids:
		total += weight_for_level(String(id), level)
	if total <= 0.0:
		return String(ids[rng.randi_range(0, ids.size() - 1)])
	var r := rng.randf() * total
	var acc := 0.0
	for id in ids:
		acc += weight_for_level(String(id), level)
		if r <= acc:
			return String(id)
	return String(ids[ids.size() - 1])
