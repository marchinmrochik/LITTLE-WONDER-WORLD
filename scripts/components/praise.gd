class_name Praise
extends RefCounted
# Spoken encouragement that praises effort and strategy, never "being clever", and never the
# same line twice in a row. Wrong answers get a friendly "let's look again".

const SUCCESS_COUNT := 10
const RETRY_COUNT := 4
static var last_success := 0
static var last_retry := 0
static var rng := RandomNumberGenerator.new()

static func success() -> String:
	last_success = _pick(SUCCESS_COUNT, last_success)
	return "PRAISE_%d" % last_success

static func retry() -> String:
	last_retry = _pick(RETRY_COUNT, last_retry)
	return "RETRY_SOFT_%d" % last_retry

static func _pick(count: int, previous: int) -> int:
	if previous <= 0:
		return rng.randi_range(1, count)
	var value := rng.randi_range(1, count - 1)
	return value + 1 if value >= previous else value

# An animal's own voice ("Moo!") after its name, when the recording exists.
static func animal_voice(id: String) -> String:
	var key := "ANIMAL_SAY_" + id.to_upper()
	return key if AudioManager.local_voice_available(key, SettingsManager.values.locale) else ""
