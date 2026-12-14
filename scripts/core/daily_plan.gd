class_name DailyPlan
extends RefCounted
# Today's path: three or four short stops chosen for the child each day: learn (words, letters,
# sounds), think (numbers, logic, memory), again (the game that went hardest lately, otherwise
# a favourite) and create or move. The plan is fixed for the day once made. A finished game
# closes its stop; the whole path opens a surprise that stays on the friends' meadow.
# Nothing is lost for a missed day: tomorrow simply brings a new path.

const KINDS := ["learn", "think", "again", "create"]
# The order of a full day's six stops; a 15-minute limit keeps the first four.
const DAY := ["learn", "think", "again", "create", "learn", "think"]
const LEARN := ["animals", "colors", "feeding", "first_sound", "syllable_claps", "syllables", "trace_shapes", "fox_books"]
const THINK := ["counting", "shapes", "patterns", "sequences", "memory", "puzzles", "hide_game", "place_game",
	"clothes_pairs", "fox_van", "color_trails", "feelings"]
const CREATE := ["drawing", "xylophone", "move_with_fox", "breathing", "balloons", "make_friend", "soft_toss", "grid_game"]
const ART := {
	"animals": "res://assets/objects/animals/cat.svg", "colors": "res://assets/objects/colors/blue.svg",
	"feeding": "res://assets/objects/food/apple.svg", "first_sound": "res://assets/ui/first_sound.svg",
	"syllable_claps": "res://assets/ui/syllable_claps.svg", "syllables": "res://assets/ui/syllables.svg",
	"trace_shapes": "res://assets/ui/trace_shapes.svg", "fox_books": "res://assets/illustrations/stories/rainbow.svg",
	"counting": "res://assets/objects/counting/basket.svg", "shapes": "res://assets/objects/shapes/star.svg",
	"patterns": "res://assets/ui/patterns.svg", "sequences": "res://assets/ui/sequences/plant_3.svg",
	"memory": "res://assets/ui/memory_back.svg", "puzzles": "res://assets/objects/animals/rabbit.svg",
	"hide_game": "res://assets/ui/reference_games/cup.svg", "place_game": "res://assets/ui/reference_games/duck_body.svg",
	"clothes_pairs": "res://assets/ui/clothes_pairs.svg", "fox_van": "res://assets/ui/fox_van.svg",
	"color_trails": "res://assets/ui/color_trails.svg", "feelings": "res://assets/ui/feelings/happy.svg",
	"drawing": "res://assets/ui/drawing.svg", "xylophone": "res://assets/ui/xylophone.svg",
	"move_with_fox": "res://assets/characters/foxie_happy.svg", "breathing": "res://assets/ui/sequences/balloon_3.svg",
	"balloons": "res://assets/ui/balloons.svg", "make_friend": "res://assets/objects/animals/bear.svg",
	"soft_toss": "res://assets/ui/soft_toss.svg", "grid_game": "res://assets/ui/wonder/grid_icon.svg",
}
# Surprises for finished paths, in order: each one stays on the friends' meadow.
const REWARDS := [
	"flowers", "butterfly", "mushrooms", "bee", "nest", "pumpkin", "kite", "lantern", "snowman", "bird",
	"basket", "rainbow", "hedgehog", "gift", "frog", "squirrel", "pine", "star", "boots", "penguin",
	"sled", "leaves", "pond", "snowflake", "cottage",
]

static func today() -> String:
	return Time.get_date_string_from_system()

static func reward_art(id: String) -> String:
	return "res://assets/illustrations/stories/" + id + ".svg"

static func stop_count() -> int:
	return 4 if int(SettingsManager.values.get("session_minutes", 0)) == 15 else DAY.size()

# The plan for today, made once and kept in the progress document.
static func current() -> Dictionary:
	var day := today()
	var daily: Dictionary = ProgressManager.document.get("daily", {})
	if daily.get("day", "") != day:
		daily = {"day": day, "stops": make_stops(day), "surprise": false}
		ProgressManager.document["daily"] = daily
		ProgressManager.save()
	elif not daily.surprise and daily.stops.size() < stop_count():
		# A path made before the day grew to six stops gets its missing stops.
		var fuller := make_stops(day)
		var used: Array[String] = []
		for stop: Dictionary in daily.stops:
			used.append(str(stop.route))
		for index: int in range(daily.stops.size(), fuller.size()):
			var stop: Dictionary = fuller[index]
			if used.has(str(stop.route)):
				var rng := RandomNumberGenerator.new()
				rng.seed = hash(day) + index
				stop.route = pick(stop.kind, rng, used)
			used.append(str(stop.route))
			daily.stops.append(stop)
		ProgressManager.save()
	return daily

static func make_stops(day: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(day)
	var used: Array[String] = []
	var stops: Array = []
	for kind: String in DAY.slice(0, stop_count()):
		var route := pick(kind, rng, used)
		used.append(route)
		stops.append({"kind": kind, "route": route, "done": false})
	return stops

static func pool(kind: String) -> Array:
	match kind:
		"learn":
			return LEARN
		"think":
			return THINK
		"create":
			return CREATE
	return LEARN + THINK

static func pick(kind: String, rng: RandomNumberGenerator, used: Array[String]) -> String:
	if kind == "again":
		var review := hardest(used)
		if not review.is_empty():
			return review
	var choices: Array = pool(kind).filter(func(route: String) -> bool: return route not in used and GameManager.games.has(route))
	if choices.is_empty():
		choices = pool(kind).duplicate()
	return choices[rng.randi_range(0, choices.size() - 1)]

# The game with the lowest share of right answers (at least five answers), else the favourite.
static func hardest(used: Array[String]) -> String:
	var best := ""
	var lowest := 2.0
	for route: String in LEARN + THINK:
		if route in used:
			continue
		var game: Dictionary = ProgressManager.document.games.get(route, {})
		var attempts := int(game.get("attempts", 0))
		if attempts >= 5:
			var share := float(game.get("correct", 0)) / attempts
			if share < lowest:
				lowest = share
				best = route
	if not best.is_empty() and lowest < 0.85:
		return best
	var favourite := ""
	var most := 0
	for route: String in LEARN + THINK:
		if route in used:
			continue
		var count := ProgressManager.sessions(route)
		if count > most:
			most = count
			favourite = route
	return favourite

# Swap a stop that the child does not want for another game of the same kind.
static func swap(index: int) -> String:
	var daily := current()
	var stops: Array = daily.stops
	if index < 0 or index >= stops.size() or stops[index].done:
		return ""
	var used: Array[String] = []
	for stop: Dictionary in stops:
		used.append(stop.route)
	var kind: String = stops[index].kind
	var choices: Array = pool("learn" if kind == "again" else kind).filter(func(route: String) -> bool: return route not in used and GameManager.games.has(route))
	if choices.is_empty():
		return ""
	stops[index].route = choices.pick_random()
	ProgressManager.save()
	return stops[index].route

# A game finished: close the first open stop with that route. True when a stop was closed.
static func finish(route: String) -> bool:
	var daily: Dictionary = ProgressManager.document.get("daily", {})
	if daily.get("day", "") != today():
		return false
	for stop: Dictionary in daily.get("stops", []):
		if stop.route == route and not stop.done:
			stop.done = true
			ProgressManager.save()
			return true
	return false

static func all_done() -> bool:
	return current().stops.all(func(stop: Dictionary) -> bool: return stop.done)

# Opens today's surprise once the whole path is done; returns its id ("" when not yet).
static func open_surprise() -> String:
	var daily := current()
	if daily.surprise or not all_done():
		return ""
	var rewards: Array = ProgressManager.document.get("rewards", [])
	var id: String = REWARDS[rewards.size() % REWARDS.size()]
	rewards.append(id)
	ProgressManager.document["rewards"] = rewards
	daily.surprise = true
	ProgressManager.save()
	return id

static func is_valid(daily: Variant, rewards: Variant) -> bool:
	if daily != null:
		if not daily is Dictionary or not daily.get("day") is String or not daily.get("stops") is Array or not daily.get("surprise") is bool:
			return false
		for stop: Variant in daily.stops:
			if not stop is Dictionary or stop.get("kind") not in KINDS or not stop.get("route") is String or not stop.get("done") is bool:
				return false
	if rewards != null:
		if not rewards is Array:
			return false
		for id: Variant in rewards:
			if id not in REWARDS:
				return false
	return true
