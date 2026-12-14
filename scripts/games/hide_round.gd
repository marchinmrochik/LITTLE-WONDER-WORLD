class_name HideRound
extends RefCounted
# Pure rules for "Where is it hiding?". Covers keep what hides under them while they swap places.
# shell: one picture hides, covers swap; memory: every cover hides a different animal.

const FINDS := 3
var variant: Dictionary
var mode := "shell"
var hidden: Array[String] = []   # per cover: item id or ""
var order: Array[int] = []       # per place: which cover stands there
var swaps: Array[Vector2i] = []  # pairs of places exchanged after hiding
var target := ""
var found := 0
var rng := RandomNumberGenerator.new()

func begin(value: Dictionary, difficulty: String, reduced_motion: bool, seed_value: int = -1) -> bool:
	if value.is_empty():
		return false
	variant = value
	mode = value.mode
	found = 0
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	return next_find(difficulty, reduced_motion)

func cover_count(difficulty: String) -> int:
	if mode == "memory":
		return {"easy": 3, "normal": 4, "advanced": 6, "expert": 6}[difficulty]
	return {"easy": 2, "normal": 3, "advanced": 4, "expert": 5}[difficulty]

func next_find(difficulty: String, reduced_motion: bool) -> bool:
	var count := cover_count(difficulty)
	var pool: Array = variant.items.duplicate()
	_shuffle(pool)
	hidden.clear()
	order.clear()
	swaps.clear()
	for index: int in range(count):
		order.append(index)
		hidden.append("")
	if mode == "memory":
		for index: int in range(count):
			hidden[index] = pool[index % pool.size()]
		target = hidden[rng.randi_range(0, count - 1)]
	else:
		target = pool[0]
		hidden[rng.randi_range(0, count - 1)] = target
		var swap_count: int = 0 if reduced_motion else {"easy": 1, "normal": 2, "advanced": 4, "expert": 6}[difficulty]
		for step: int in range(swap_count):
			var a := rng.randi_range(0, count - 1)
			var b := (a + rng.randi_range(1, count - 1)) % count
			swaps.append(Vector2i(a, b))
	return true

func apply_swap(pair: Vector2i) -> void:
	var held := order[pair.x]
	order[pair.x] = order[pair.y]
	order[pair.y] = held

func place_of(cover: int) -> int:
	return order.find(cover)

func cover_with_target() -> int:
	return hidden.find(target)

# Returns true when the chosen cover hides the target.
func pick(cover: int) -> bool:
	if cover < 0 or cover >= hidden.size():
		return false
	if hidden[cover] == target:
		found += 1
		return true
	return false

func finished() -> bool:
	return found >= FINDS

func prompt_key() -> String:
	if mode == "memory" and WonderCatalog.FIND_KEYS.has(target):
		return WonderCatalog.FIND_KEYS[target]
	return "HIDE_FIND"

func _shuffle(values: Array) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var swap: Variant = values[index]
		values[index] = values[other]
		values[other] = swap
