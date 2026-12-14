class_name PetState
extends RefCounted
# What each friend would like right now, and what it wears. Kept per companion in
# progress.pet. Needs go from 0 to 4 and slowly fall while the app is closed, but never below
# one: the friend is never sad or ill, it just fancies a snack, a bath, a game or a nap.

const NEEDS := ["food", "clean", "fun", "rest"]
const FULL := 4.0
const FLOOR := 1.0
const HOURS_PER_STEP := 3.0
const MISSED_HOURS := 12.0
const FOODS := ["apple", "banana", "bread", "carrot", "cheese", "cucumber", "milk", "orange", "pear", "strawberry", "tomato", "watermelon"]
const FAVORITE := {
	"fox": "pear", "cat": "milk", "dog": "cheese", "rabbit": "carrot", "bear": "strawberry", "lion": "watermelon",
	"elephant": "banana", "duck": "bread", "pig": "tomato", "sheep": "cucumber", "horse": "apple",
}
# One thing per place: on the head, on the eyes, around the neck.
const WEAR := {
	"wear_party_hat": "head", "wear_crown": "head", "wear_wreath": "head",
	"wear_glasses": "face", "wear_bow": "neck", "wear_scarf": "neck",
}

static func food_art(id: String) -> String:
	return "res://assets/objects/food/" + id + ".svg"

static func art(id: String) -> String:
	return "res://assets/ui/pet/" + id + ".svg"

static func fresh() -> Dictionary:
	return {"food": 3.0, "clean": 3.0, "fun": 3.0, "rest": 3.0, "outfit": [], "seen": 0}

static func now() -> int:
	return int(Time.get_unix_time_from_system())

# The friend's state on arrival: needs fallen for the time away; "missed" after a long break.
static func visit(companion: String, at: int = -1) -> Dictionary:
	var time := now() if at < 0 else at
	var all: Dictionary = ProgressManager.document.get("pet", {})
	var state: Dictionary = all.get(companion, fresh()).duplicate(true)
	var away := 0.0 if int(state.seen) <= 0 else maxf(0.0, (time - int(state.seen)) / 3600.0)
	for need: String in NEEDS:
		state[need] = clampf(float(state[need]) - away / HOURS_PER_STEP, FLOOR, FULL)
	state["missed"] = int(state.seen) > 0 and away >= MISSED_HOURS
	state.seen = time
	store(companion, state)
	return state

static func store(companion: String, state: Dictionary) -> void:
	var all: Dictionary = ProgressManager.document.get("pet", {})
	var kept := state.duplicate(true)
	kept.erase("missed")
	all[companion] = kept
	ProgressManager.document["pet"] = all
	ProgressManager.save()

static func give(state: Dictionary, need: String, amount: float) -> void:
	state[need] = clampf(float(state[need]) + amount, 0.0, FULL)

# Puts a thing on; anything already in the same place comes off. Wearing it again takes it off.
static func toggle_wear(state: Dictionary, item: String) -> bool:
	var outfit: Array = state.outfit
	if outfit.has(item):
		outfit.erase(item)
		return false
	for other: Variant in outfit.duplicate():
		if WEAR.get(other, "") == WEAR[item]:
			outfit.erase(other)
	outfit.append(item)
	return true

# Four foods on the tray: the favourite and three others, in a new order each time.
static func menu(companion: String, rng: RandomNumberGenerator) -> Array[String]:
	var favorite: String = FAVORITE.get(companion, "apple")
	var others: Array = FOODS.filter(func(id: String) -> bool: return id != favorite)
	var result: Array[String] = [favorite]
	while result.size() < 4:
		var pick: String = others[rng.randi_range(0, others.size() - 1)]
		if not result.has(pick):
			result.append(pick)
	for index: int in range(result.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var keep := result[index]
		result[index] = result[other]
		result[other] = keep
	return result

static func is_valid(value: Variant) -> bool:
	if value == null:
		return true
	if not value is Dictionary:
		return false
	for companion: Variant in value:
		var state: Variant = value[companion]
		if not companion is String or not CompanionCatalog.valid(companion) or not state is Dictionary:
			return false
		for need: String in NEEDS:
			var level: Variant = state.get(need)
			if not (level is float or level is int) or float(level) < 0.0 or float(level) > FULL:
				return false
		var seen: Variant = state.get("seen")
		if not (seen is float or seen is int) or not state.get("outfit") is Array:
			return false
		for item: Variant in state.outfit:
			if not WEAR.has(item):
				return false
	return true
