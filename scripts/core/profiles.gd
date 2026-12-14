class_name Profiles
extends RefCounted
# Up to three children on one tablet. Each child has their own settings (friend, level,
# language), progress (levels, path, stickers, meadow), check history, balloon records and
# drawings. The first child keeps the original files, so nothing moves when profiles are added;
# children two and three live under profiles/2 and profiles/3 next to them.

const MAX := 3
static var originals: Dictionary = {}
# "Who is playing?" is asked once per launch.
static var asked := false

# Tests point the managers at fixtures; this makes the next call read those paths again.
static func forget() -> void:
	originals = {}
	asked = false

static func _capture() -> void:
	if not originals.is_empty():
		return
	originals = {
		"settings": SettingsManager.storage_path, "progress": ProgressManager.storage_path,
		"history": AssessmentHistory.storage_path, "artwork": ArtworkManager.directory,
		"balloons": BalloonRecords.storage_path,
	}

static func base_dir() -> String:
	_capture()
	return str(originals.settings).get_base_dir()

static func index_path() -> String:
	return base_dir().path_join("profiles.json")

static func data() -> Dictionary:
	var read := JsonStore.read_document(index_path(), _valid)
	return read.document if not read.document.is_empty() else {"version": 1, "count": 1, "current": 0}

static func _valid(value: Dictionary) -> bool:
	var total: Variant = value.get("count")
	var chosen: Variant = value.get("current", 0)
	if value.get("version") != 1 or not (total is int or total is float) or not (chosen is int or chosen is float):
		return false
	return int(total) >= 1 and int(total) <= MAX and int(chosen) >= 0 and int(chosen) < int(total)

static func count() -> int:
	return int(data().count)

static func current() -> int:
	return int(data().get("current", 0))

static func _path(original: String, index: int) -> String:
	if index == 0:
		return original
	return original.get_base_dir().path_join("profiles/%d/%s" % [index + 1, original.get_file()])

# Files of one child; the first child uses the original files.
static func paths(index: int) -> Dictionary:
	_capture()
	var result := {}
	for key: String in originals:
		result[key] = _path(str(originals[key]), index)
	return result

static func set_count(value: int) -> void:
	var saved := data()
	saved.count = clampi(value, 1, MAX)
	if int(saved.current) >= int(saved.count):
		saved.current = 0
		JsonStore.write_document(index_path(), saved, _valid)
		switch_to(0)
		return
	JsonStore.write_document(index_path(), saved, _valid)

# Puts the chosen child's files in place and reloads everything.
static func switch_to(index: int) -> bool:
	var saved := data()
	if index < 0 or index >= int(saved.count):
		return false
	ProgressManager.flush_play_time()
	var files := paths(index)
	if index > 0:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(str(files.settings).get_base_dir()))
	SettingsManager.storage_path = files.settings
	ProgressManager.storage_path = files.progress
	AssessmentHistory.storage_path = files.history
	ArtworkManager.directory = files.artwork
	BalloonRecords.storage_path = files.balloons
	SettingsManager.reload()
	ProgressManager.reload()
	AssessmentHistory.reload()
	ArtworkManager.reload()
	saved.current = index
	JsonStore.write_document(index_path(), saved, _valid)
	# Sound and language follow the child's own settings (never the level keys: they would reset).
	for key: String in ["locale", "music_volume", "voice_volume", "sfx_volume", "music_enabled", "reduced_motion"]:
		SettingsManager.changed.emit(key)
	return true

# At start: continue with the child who played last.
static func restore() -> void:
	var index := current()
	if index > 0 and index < count():
		switch_to(index)

# The friend each child chose, read without switching (shown on the "who is playing" chips).
static func companion_of(index: int) -> String:
	if index == current():
		return str(SettingsManager.values.companion)
	var read := JsonStore.read_document(str(paths(index).settings), func(_v: Dictionary) -> bool: return true)
	var id := str(read.document.get("companion", ["fox", "rabbit", "bear"][index % 3]))
	return id if CompanionCatalog.valid(id) else "fox"
