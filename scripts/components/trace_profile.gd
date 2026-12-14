class_name TraceProfile
extends RefCounted
# What each play level asks of a tracing child. Tracing itself works the same on every level
# (a lane around the path that fills as the finger follows it); levels only change the lane width.
# Living drawings trace every authored stroke on all levels; Advanced also traces one detail of the
# picture (a door handle, a leaf vein, a scarf).
const LEVELS := {
	"easy": {"tolerance_px": 52.0, "living": "authored"},
	"normal": {"tolerance_px": 44.0, "living": "authored"},
	"advanced": {"tolerance_px": 36.0, "living": "details"},
}

static func current() -> Dictionary:
	return LEVELS.get(SkillLevels.capped(), LEVELS.easy)

# The strokes a living-drawing part asks for on this level; the outline always comes first.
static func living_strokes(part: Dictionary, profile: Dictionary) -> Array:
	var authored: Array = part.get("strokes", [])
	if profile.get("living", "authored") == "details":
		return authored + part.get("details", [])
	return authored.duplicate()

static func living_parts(parts: Array, profile: Dictionary) -> Array:
	var result: Array = []
	for part: Dictionary in parts:
		var copy := part.duplicate(true)
		copy.strokes = living_strokes(part, profile)
		result.append(copy)
	return result
