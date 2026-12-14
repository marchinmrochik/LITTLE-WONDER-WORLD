extends Node

signal route_changed(route: String)

const NEW_ACTIVITIES := [
	{"id": "fox_van", "title": "VAN_TITLE", "art": "res://assets/ui/fox_van.svg"},
	{"id": "number_coloring", "title": "WONDER_PAINT", "art": "res://assets/objects/food/carrot.svg"},
	{"id": "clothes_pairs", "title": "CLOTHES_TITLE", "art": "res://assets/ui/clothes_pairs.svg"},
	{"id": "color_trails", "title": "TRAIL_TITLE", "art": "res://assets/ui/color_trails.svg"},
	{"id": "soft_toss", "title": "TOSS_TITLE", "art": "res://assets/ui/soft_toss.svg"},
	{"id": "place_game", "title": "PLACE_TITLE", "art": "res://assets/ui/reference_games/duck_body.svg"},
	{"id": "hide_game", "title": "HIDE_TITLE", "art": "res://assets/ui/reference_games/cup.svg"},
	{"id": "grid_game", "title": "GRID_TITLE", "art": "res://assets/ui/wonder/grid_icon.svg"},
]

const ROUTES := {
	"number_coloring_gallery": "res://scenes/home/coloring_gallery.tscn",
	"coloring_gallery": "res://scenes/home/coloring_gallery.tscn",
	"wonder_preview": "res://scenes/home/wonder_preview.tscn",
	"living_gallery":"res://scenes/home/living_gallery.tscn",
	"world":"res://scenes/home/world_hub.tscn",
	"world_topic":"res://scenes/games/world_topic.tscn",
	"assessment_history":"res://scenes/settings/assessment_history.tscn",
	"home": "res://scenes/home/home.tscn",
	"meadow": "res://scenes/companion/meadow.tscn",
	"settings": "res://scenes/settings/parent_settings.tscn",
	"gallery": "res://scenes/settings/parent_gallery.tscn",
	"activities": "res://scenes/home/activities.tscn",
	"stickers": "res://scenes/home/sticker_album.tscn",
	"daily": "res://scenes/home/daily_path.tscn",
}

var current_route := "home"
var coloring_picture := ""
var number_picture := ""
var number_gallery_parent := "activities"
var coloring_parent := "activities"
var new_activity_parent := "activities"
var collection_entry := ""
var collection_scroll := 0
var parents_unlocked := false
var games: Dictionary = {}
var activities_scroll := 0
var meadow_parent := "home"
var stickers_parent := "home"
var world_topic := "animals"
var living_story := "house"
var living_drafts: Dictionary = {}
# The game opened from today's path: finishing it leads back to the path.
var daily_stop := ""
# The clearing the child last looked at in the catalog.
var activities_filter := "all"

func _ready() -> void:
	register_game("place_game", "res://scenes/games/place_game.tscn", "thinking")
	register_game("hide_game", "res://scenes/games/hide_game.tscn", "thinking")
	register_game("grid_game", "res://scenes/games/grid_game.tscn", "numbers")
	register_game("animals", "res://scenes/games/learn_animals.tscn", "english")

	register_game("colors", "res://scenes/games/learn_colors.tscn", "english")
	register_game("feeding", "res://scenes/games/feed_animals.tscn", "english")
	register_game("soft_toss", "res://scenes/games/soft_toss.tscn", "creative")
	register_game("color_trails", "res://scenes/games/color_trails.tscn", "thinking")
	register_game("clothes_pairs", "res://scenes/games/clothes_pairs.tscn", "thinking")
	register_game("fox_van", "res://scenes/games/fox_van.tscn", "thinking")
	register_game("shapes", "res://scenes/games/shape_sorting.tscn", "numbers")
	register_game("puzzles", "res://scenes/games/animal_puzzles.tscn", "thinking")
	register_game("memory", "res://scenes/games/memory_match.tscn", "thinking")
	register_game("counting", "res://scenes/games/lets_count.tscn", "numbers")
	register_game("draw_word","res://scenes/games/draw_word.tscn","creative")
	register_game("drawing", "res://scenes/games/magic_drawing.tscn", "creative")
	register_game("number_coloring", "res://scenes/games/number_coloring.tscn", "numbers")
	register_game("coloring", "res://scenes/games/coloring_book.tscn", "creative")
	register_game("xylophone", "res://scenes/games/magic_xylophone.tscn", "creative")
	register_game("letters","res://scenes/games/alphabet_garden.tscn","learning")
	register_game("syllables","res://scenes/games/syllable_garden.tscn","learning")
	register_game("trace_shapes","res://scenes/games/trace_shapes.tscn","learning")
	register_game("living_drawing","res://scenes/games/living_drawing.tscn","creative")
	register_game("balloons","res://scenes/games/balloon_meadow.tscn","creative")
	register_game("first_sound","res://scenes/games/first_sound.tscn","learning")
	register_game("syllable_claps","res://scenes/games/syllable_claps.tscn","learning")
	register_game("patterns","res://scenes/games/patterns.tscn","thinking")
	register_game("sequences","res://scenes/games/sequences.tscn","thinking")
	register_game("move_with_fox","res://scenes/games/move_with_fox.tscn","creative","movement")
	register_game("breathing","res://scenes/games/breathing.tscn","creative","lullaby")
	register_game("feelings","res://scenes/games/feelings.tscn","english")
	register_game("fox_books","res://scenes/games/fox_books.tscn","english")
	register_game("make_friend","res://scenes/games/make_friend.tscn","creative")
	register_game("break_time","res://scenes/games/break_time.tscn","creative","movement")

func navigate(route: String) -> bool:
	if (not ROUTES.has(route) and not games.has(route)) or (route in ["settings", "gallery", "assessment_history"] and not parents_unlocked):
		return false
	if route == current_route:
		return true
	if route in ["home", "activities"]:
		collection_entry = ""
		daily_stop = ""
	elif current_route == "new_activities":
		collection_entry = route
	AudioManager.stop_voice()
	AudioManager.set_resting(false)
	if route not in ["settings", "gallery", "assessment_history"]:
		parents_unlocked = false
	if route == "meadow":
		meadow_parent="activities" if current_route=="activities" or games.has(current_route) else "home"
		ProgressManager.record_companion_visit()
	if route == "stickers":
		stickers_parent = current_route if current_route in ["home", "activities"] else "home"
	if route == "number_coloring_gallery":
		number_gallery_parent = "new_activities" if current_route == "new_activities" or (current_route == "number_coloring" and number_gallery_parent == "new_activities") else "activities"
	if route == "number_coloring" and current_route == "number_coloring_gallery":
		new_activity_parent = "number_coloring_gallery"
	elif _new_activity_index(route) >= 0 and _new_activity_index(current_route) < 0:
		new_activity_parent = "new_activities" if current_route == "new_activities" else "activities"
	if route == "coloring":
		coloring_parent = "coloring_gallery" if current_route == "coloring_gallery" else "activities"
	current_route = route
	# Answers count toward a skill only within one visit to a game.
	ProgressManager.session_tally.clear()
	AudioManager.play_theme(theme_for_route(route))
	route_changed.emit(route)
	return true

func register_game(id: String, scene_path: String, section: String, theme: String = "") -> bool:
	if id.is_empty() or games.has(id) or ROUTES.has(id) or not ResourceLoader.exists(scene_path):
		return false
	games[id] = {"scene": scene_path, "section": section, "theme": theme}
	return true

# Each area has its own calm music: learning games, thinking games, creative games, the meadow.
const SECTION_THEMES := {"english": "learning", "learning": "learning", "numbers": "thinking", "thinking": "thinking", "creative": "creative"}

func theme_for_route(route: String) -> String:
	if route == "meadow":
		return "meadow"
	if games.has(route):
		var game: Dictionary = games[route]
		if not str(game.get("theme", "")).is_empty():
			return game.theme
		return SECTION_THEMES.get(game.section, "home")
	if route in ["world", "world_topic"]:
		return "learning"
	return "home"

func scene_for_route(route: String) -> String:
	return str(ROUTES.get(route, games.get(route, {}).get("scene", "")))

func start_game(id: String) -> bool:
	return games.has(id) and navigate(id)

func return_home() -> void:
	navigate("home")

func parent_route(route: String="") -> String:
	var id := current_route if route.is_empty() else route
	if not daily_stop.is_empty() and id == daily_stop:return "daily"
	if id=="meadow":return meadow_parent
	if id=="stickers":return stickers_parent
	if id == "coloring": return coloring_parent
	if id == "coloring_gallery": return "new_activities" if collection_entry == id else "activities"
	if id == "number_coloring_gallery": return number_gallery_parent
	if id != "number_coloring" and new_activity_parent == "number_coloring_gallery" and _new_activity_index(id) >= 0: return number_gallery_parent
	if _new_activity_index(id) >= 0: return new_activity_parent
	if id == "new_activities": return "activities"
	if id == collection_entry: return "new_activities"
	var parents := {"move_with_fox":"break_time","breathing":"break_time","living_drawing":"living_gallery","living_gallery":"activities","world_topic":"world","world":"activities","gallery":"settings","assessment_history":"settings"}
	if parents.has(id):return parents[id]
	return "activities" if games.has(id) else "home"
func go_back() -> void:
	navigate(parent_route())


func _new_activity_index(id: String) -> int:
	for i: int in range(NEW_ACTIVITIES.size()):
		if NEW_ACTIVITIES[i].id == id:
			return i
	return -1

# The separate "Games and modes" list duplicated the main catalog; it now leads back to it.
func open_new_activities() -> void:
	navigate("activities")

func next_new_activity(id: String) -> void:
	var index := _new_activity_index(id) + 1
	if index > 0 and index < NEW_ACTIVITIES.size():
		start_game(NEW_ACTIVITIES[index].id)
	else:
		open_new_activities()
