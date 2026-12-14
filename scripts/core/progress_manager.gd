extends Node

signal changed
# The first finished session of a game earns its sticker for the album.
signal sticker_earned(game_id: String)
signal storage_failed
# A skill moved to another level after a session (see SkillLevels); up is false when it went down.
signal level_changed(skill: String, level: int, up: bool)
# A game was finished (a session, a creation): today's path listens for it.
signal game_finished(game_id: String)

# Answers given since the current game opened: game id -> [correct, attempts].
var session_tally: Dictionary = {}

var storage_path := "user://progress.json"
var document: Dictionary = {"version": 1, "companion_visits": 0, "games": {}}
var load_status := "new"
var last_save_error: Error = OK

func _ready() -> void:
	reload()
	SettingsManager.changed.connect(_on_setting_changed)

# The parent's level is the starting point: choosing it puts every skill there.
func _on_setting_changed(key: String) -> void:
	if key in ["difficulty", "level_mode"]:
		SkillLevels.reset_all()
		changed.emit()

func reload() -> void:
	last_save_error = OK
	var result := JsonStore.read_document(storage_path, is_valid_document)
	load_status = result.status
	document = {"version": 1, "companion_visits": 0, "games": {}}
	if not result.document.is_empty():
		document = result.document

func record_companion_visit() -> void:
	document.companion_visits += 1
	save()
	changed.emit()

func record_answer(game_id: String, topic_id: String, correct: bool, completes_task: bool = false) -> bool:
	if game_id.is_empty() or topic_id.is_empty():
		return false
	var game: Dictionary = document.games.get(game_id, {"attempts": 0, "correct": 0, "topics": {}})
	game.attempts += 1
	game.correct += int(correct)
	var tally: Array = session_tally.get(game_id, [0, 0])
	session_tally[game_id] = [int(tally[0]) + int(correct), int(tally[1]) + 1]
	if correct and completes_task:
		game["completed_tasks"] = int(game.get("completed_tasks", 0)) + 1
	var topic: Dictionary = game.topics.get(topic_id, {"attempts": 0, "correct": 0})
	topic.attempts += 1
	topic.correct += int(correct)
	game.topics[topic_id] = topic
	document.games[game_id] = game
	var saved := save()
	changed.emit()
	return saved

func reset_progress() -> bool:
	var previous := document.duplicate(true)
	document = {"version": 1, "companion_visits": 0, "games": {}}
	if not save():
		document = previous
		return false
	changed.emit()
	return true

func record_task_completed(game_id: String) -> bool:
	return _increment_game_counter(game_id, "completed_tasks")

func record_session_completed(game_id: String) -> bool:
	return _increment_game_counter(game_id, "completed_sessions")

func _increment_game_counter(game_id: String, counter: String) -> bool:
	if game_id.is_empty():
		return false
	var game: Dictionary = document.games.get(game_id, {"attempts": 0, "correct": 0, "topics": {}})
	game[counter] = int(game.get(counter, 0)) + 1
	document.games[game_id] = game
	var saved := save()
	changed.emit()
	if counter == "completed_sessions":
		_adapt_level(game_id)
		_add_finish(game_id)
	return saved

func _adapt_level(game_id: String) -> void:
	var tally: Array = session_tally.get(game_id, [0, 0])
	session_tally.erase(game_id)
	var change := SkillLevels.record_session(game_id, int(tally[0]), int(tally[1]))
	save()
	if change != 0:
		var skill := SkillLevels.skill_of(game_id)
		level_changed.emit(skill, SkillLevels.level(skill), change > 0)

# Creative play (drawing, music, movement) has no right answers: it only marks "made something",
# kept apart from answer scores, and still earns the activity's sticker.
func record_creation(game_id: String) -> bool:
	if game_id.is_empty():
		return false
	_add_finish(game_id)
	return last_save_error == OK

func _add_finish(game_id: String) -> void:
	var finished: Dictionary = document.get("finished", {})
	var count := int(finished.get(game_id, 0)) + 1
	finished[game_id] = count
	document["finished"] = finished
	save()
	changed.emit()
	if count == 1 and int(document.games.get(game_id, {}).get("completed_sessions", 0)) <= 1:
		sticker_earned.emit(game_id)
	game_finished.emit(game_id)

# Minutes played per day, kept for the parents' overview (the last 14 days only).
var unsaved_play := 0.0

func add_play_time(seconds: float) -> void:
	unsaved_play += seconds
	if unsaved_play < 30.0:
		return
	flush_play_time()

func flush_play_time() -> void:
	if unsaved_play <= 0.0:
		return
	var days: Dictionary = document.get("play_days", {})
	var today := Time.get_date_string_from_system()
	days[today] = int(days.get(today, 0)) + int(round(unsaved_play))
	unsaved_play = 0.0
	var keys: Array = days.keys()
	keys.sort()
	while keys.size() > 14:
		days.erase(keys.pop_front())
	document["play_days"] = days
	save()

func seconds_on(day: String) -> int:
	return int(document.get("play_days", {}).get(day, 0)) + (int(unsaved_play) if day == Time.get_date_string_from_system() else 0)

func sessions(game_id: String) -> int:
	return maxi(int(document.get("finished", {}).get(game_id, 0)), int(document.games.get(game_id, {}).get("completed_sessions", 0)))

func has_sticker(game_id: String) -> bool:
	return sessions(game_id) > 0

func save() -> bool:
	last_save_error = ERR_INVALID_DATA if load_status == "incompatible" else JsonStore.write_document(storage_path, document, is_valid_document)
	if last_save_error != OK:
		storage_failed.emit()
	return last_save_error == OK

func is_valid_document(value: Dictionary) -> bool:
	if value.get("version") != 1 or not _is_count(value.get("companion_visits")) or not value.get("games") is Dictionary:
		return false
	if value.has("play_days"):
		if not value.play_days is Dictionary:
			return false
		for day: Variant in value.play_days:
			if not day is String or not _is_count(value.play_days[day]):
				return false
	if value.has("skills") and not SkillLevels.is_valid(value.skills):
		return false
	if not DailyPlan.is_valid(value.get("daily"), value.get("rewards")):
		return false
	if not PetState.is_valid(value.get("pet")):
		return false
	if value.has("finished"):
		if not value.finished is Dictionary:
			return false
		for id: Variant in value.finished:
			if not id is String or not _is_count(value.finished[id]):
				return false
	for id: Variant in value.games:
		var game: Variant = value.games[id]
		if not id is String or str(id).is_empty() or not game is Dictionary or not _valid_counts(game) or not game.get("topics") is Dictionary:
			return false
		for counter: String in ["completed_tasks", "completed_sessions"]:
			if game.has(counter) and not _is_count(game[counter]):
				return false
		for topic: Variant in game.topics.values():
			if not topic is Dictionary or not _valid_counts(topic):
				return false
	return true

func _valid_counts(value: Dictionary) -> bool:
	return _is_count(value.get("attempts")) and _is_count(value.get("correct")) and value.correct <= value.attempts

func _is_count(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0 and value == floor(value)
