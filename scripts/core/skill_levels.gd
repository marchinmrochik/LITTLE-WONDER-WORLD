class_name SkillLevels
extends RefCounted
# Each game belongs to one of six skills, and each skill has its own level from 1 to 4
# (easy, normal, advanced, expert). The parent's "difficulty" setting is the starting level:
# changing it puts every skill on that level. In "auto" mode a skill goes up after two strong
# sessions on two different days in a row (80% or more right) and down, quietly, after two weak
# ones (under 50%). In "fixed" mode every game uses the parent's level.

const LEVELS := ["easy", "normal", "advanced", "expert"]
const SKILLS := ["words", "letters", "numbers", "logic", "memory", "creative"]
const STRONG := 0.8
const WEAK := 0.5
const MIN_ANSWERS := 3
const SKILL_OF := {
	"animals": "words", "colors": "words", "feeding": "words", "world": "words", "world_topic": "words",
	"fox_books": "words", "feelings": "words", "draw_word": "words",
	"letters": "letters", "syllables": "letters", "trace_shapes": "letters", "first_sound": "letters",
	"syllable_claps": "letters",
	"counting": "numbers", "shapes": "numbers", "number_coloring": "numbers", "grid_game": "numbers",
	"patterns": "logic", "sequences": "logic", "place_game": "logic", "puzzles": "logic",
	"clothes_pairs": "logic", "fox_van": "logic", "color_trails": "logic",
	"memory": "memory", "hide_game": "memory",
	"drawing": "creative", "coloring": "creative", "living_drawing": "creative", "xylophone": "creative", "break_time": "creative",
	"balloons": "creative", "soft_toss": "creative", "move_with_fox": "creative", "breathing": "creative",
	"make_friend": "creative",
}

static func skill_of(id: String) -> String:
	return str(SKILL_OF.get(id, ""))

# Correct answers and attempts of every skill, summed over its games: {skill: [correct, attempts]}.
static func tallies() -> Dictionary:
	var result := {}
	for skill: String in SKILLS:
		result[skill] = [0, 0]
	for id: String in ProgressManager.document.games:
		var skill := skill_of(id)
		var game: Variant = ProgressManager.document.games[id]
		if not result.has(skill) or not game is Dictionary:
			continue
		var tally: Array = result[skill]
		tally[0] = int(tally[0]) + int(game.get("correct", 0))
		tally[1] = int(tally[1]) + int(game.get("attempts", 0))
	return result

# What goes well (80% and more) and what is worth practising (under 60%), from 8+ answers.
static func report() -> Dictionary:
	var easy: Array[String] = []
	var practice: Array[String] = []
	var all := tallies()
	for skill: String in SKILLS:
		var tally: Array = all[skill]
		if int(tally[1]) < 8:
			continue
		var accuracy := float(tally[0]) / float(tally[1])
		if accuracy >= STRONG:
			easy.append(skill)
		elif accuracy < 0.6:
			practice.append(skill)
	return {"easy": easy, "practice": practice}

static func start_level() -> int:
	return maxi(1, LEVELS.find(SettingsManager.values.get("difficulty", "easy")) + 1)

static func adaptive() -> bool:
	return SettingsManager.values.get("level_mode", "auto") == "auto"

# Level 1-4 of a skill.
static func level(skill: String) -> int:
	if not adaptive() or not skill in SKILLS:
		return start_level()
	var entry: Dictionary = ProgressManager.document.get("skills", {}).get(skill, {})
	return clampi(int(entry.get("level", start_level())), 1, 4)

# The difficulty name a game should use; by default for the game on screen.
static func difficulty(id: String = "") -> String:
	var route: String = GameManager.current_route if id.is_empty() else id
	var skill := skill_of(route)
	return LEVELS[(level(skill) if not skill.is_empty() else start_level()) - 1]

# Difficulty names capped at a game's own top level (for games without an expert tier).
static func capped(id: String = "", top: String = "advanced") -> String:
	var name := difficulty(id)
	return top if LEVELS.find(name) > LEVELS.find(top) else name

static func reset_all() -> void:
	var skills := {}
	for skill: String in SKILLS:
		skills[skill] = {"level": start_level(), "good": [], "poor": []}
	ProgressManager.document["skills"] = skills
	ProgressManager.save()

# Called when a game finishes a session; returns +1 (level up), -1 (down) or 0.
static func record_session(game_id: String, correct: int, attempts: int, day: String = "") -> int:
	var skill := skill_of(game_id)
	if skill.is_empty() or attempts < MIN_ANSWERS or not adaptive():
		return 0
	if day.is_empty():
		day = Time.get_date_string_from_system()
	var skills: Dictionary = ProgressManager.document.get("skills", {})
	var entry: Dictionary = skills.get(skill, {"level": start_level(), "good": [], "poor": []})
	var good: Array = entry.get("good", [])
	var poor: Array = entry.get("poor", [])
	var accuracy := float(correct) / float(attempts)
	var change := 0
	if accuracy >= STRONG:
		poor.clear()
		if not good.has(day):
			good.append(day)
		if good.size() >= 2 and int(entry.level) < 4:
			entry.level = int(entry.level) + 1
			good.clear()
			change = 1
	elif accuracy < WEAK:
		good.clear()
		if not poor.has(day):
			poor.append(day)
		if poor.size() >= 2 and int(entry.level) > 1:
			entry.level = int(entry.level) - 1
			poor.clear()
			change = -1
	else:
		good.clear()
		poor.clear()
	entry.good = good.slice(-2)
	entry.poor = poor.slice(-2)
	skills[skill] = entry
	ProgressManager.document["skills"] = skills
	return change

static func is_valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for skill: Variant in value:
		var entry: Variant = value[skill]
		if not skill in SKILLS or not entry is Dictionary:
			return false
		var level_value: Variant = entry.get("level")
		if not (level_value is int or level_value is float) or int(level_value) < 1 or int(level_value) > 4:
			return false
		for key: String in ["good", "poor"]:
			if not entry.get(key, []) is Array:
				return false
	return true
