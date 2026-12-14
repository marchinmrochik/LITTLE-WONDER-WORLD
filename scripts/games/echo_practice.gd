class_name EchoPractice
extends RefCounted
# "Listen and repeat": Foxie plays a short tune, the child plays it back. Each tune that comes
# back right is one note longer; three tunes make a round. The first length follows the level.

const ROUNDS := 3
const START := {"easy": 2, "normal": 3, "advanced": 3, "expert": 4}
# Small steps on easy keep tunes singable; later levels may jump further along the keys.
const LEAP := {"easy": 1, "normal": 2, "advanced": 3, "expert": 4}
var level := "normal"
var phrase: Array[int] = []
var index := 0
var solved := 0
var mistakes := 0
var rng := RandomNumberGenerator.new()

func start(value: String, seed_value: int = -1) -> void:
	level = value if START.has(value) else "normal"
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	solved = 0
	mistakes = 0
	_new_phrase()

func length() -> int:
	return int(START[level]) + solved

func _new_phrase() -> void:
	phrase.clear()
	index = 0
	var note := rng.randi_range(0, 7)
	for step: int in range(length()):
		phrase.append(note)
		var move := 0
		while move == 0:
			move = rng.randi_range(-int(LEAP[level]), int(LEAP[level]))
		note = clampi(note + move, 0, 7)
		if note == phrase[-1]:
			note = clampi(phrase[-1] - move, 0, 7)

func done() -> bool:
	return solved >= ROUNDS

# "ok" (keep going), "wrong" (listen again from the start), "tune" (tune repeated) or "done".
func submit(note: int) -> String:
	if done():
		return "done"
	if note != phrase[index]:
		mistakes += 1
		index = 0
		return "wrong"
	index += 1
	if index < phrase.size():
		return "ok"
	solved += 1
	if done():
		return "done"
	_new_phrase()
	return "tune"
