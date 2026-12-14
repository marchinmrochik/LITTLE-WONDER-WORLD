class_name StickerBook
extends RefCounted
# One sticker per activity, earned the first time the child finishes it. The album shows
# collected stickers in colour and the rest as soft silhouettes; nothing is ever taken away.

const ITEMS := [
	{"id": "animals", "title": "ANIMALS_TITLE", "art": "res://assets/objects/animals/cat.svg", "section": "english"},
	{"id": "colors", "title": "COLORS_TITLE", "art": "res://assets/objects/colors/blue.svg", "section": "english"},
	{"id": "feeding", "title": "FEED_TITLE", "art": "res://assets/objects/food/apple.svg", "section": "english"},
	{"id": "shapes", "title": "SHAPES_TITLE", "art": "res://assets/objects/shapes/star.svg", "section": "numbers"},
	{"id": "letters", "title": "ALPH_TITLE", "art": "res://assets/ui/letters.svg", "section": "learning"},
	{"id": "syllables", "title": "BLEND_TITLE", "art": "res://assets/ui/syllables.svg", "section": "learning"},
	{"id": "trace_shapes", "title": "TRACE_SHAPES_TITLE", "art": "res://assets/ui/trace_shapes.svg", "section": "learning"},
	{"id": "world", "title": "WORLD_TITLE", "art": "res://assets/objects/world/flower.svg", "section": "learning"},
	{"id": "puzzles", "title": "PUZZLES_TITLE", "art": "res://assets/objects/animals/rabbit.svg", "section": "thinking"},
	{"id": "memory", "title": "MEMORY_TITLE", "art": "res://assets/ui/memory_back.svg", "section": "thinking"},
	{"id": "counting", "title": "COUNT_TITLE", "art": "res://assets/objects/counting/basket.svg", "section": "numbers"},
	{"id": "fox_van", "title": "VAN_TITLE", "art": "res://assets/ui/fox_van.svg", "section": "thinking"},
	{"id": "clothes_pairs", "title": "CLOTHES_TITLE", "art": "res://assets/ui/clothes_pairs.svg", "section": "thinking"},
	{"id": "color_trails", "title": "TRAIL_TITLE", "art": "res://assets/ui/color_trails.svg", "section": "thinking"},
	{"id": "place_game", "title": "PLACE_TITLE", "art": "res://assets/ui/reference_games/duck_body.svg", "section": "thinking"},
	{"id": "hide_game", "title": "HIDE_TITLE", "art": "res://assets/ui/reference_games/cup.svg", "section": "thinking"},
	{"id": "drawing", "title": "DRAW_TITLE", "art": "res://assets/ui/drawing.svg", "section": "creative"},
	{"id": "coloring", "title": "BOOK_TITLE", "art": "res://assets/ui/coloring.svg", "section": "creative"},
	{"id": "number_coloring", "title": "WONDER_PAINT", "art": "res://assets/objects/food/carrot.svg", "section": "numbers"},
	{"id": "draw_word", "title": "CROC_TITLE", "art": "res://assets/ui/draw_word.svg", "section": "creative"},
	{"id": "xylophone", "title": "XYLO_TITLE", "art": "res://assets/ui/xylophone.svg", "section": "creative"},
	{"id": "living_drawing", "title": "LIVE_TITLE", "art": "res://assets/ui/living_house.svg", "section": "creative"},
	{"id": "balloons", "title": "BALLOONS_TITLE", "art": "res://assets/ui/balloons.svg", "section": "creative"},
	{"id": "soft_toss", "title": "TOSS_TITLE", "art": "res://assets/ui/soft_toss.svg", "section": "creative"},
	{"id": "grid_game", "title": "GRID_TITLE", "art": "res://assets/ui/wonder/grid_icon.svg", "section": "numbers"},
	{"id": "first_sound", "title": "FIRST_SOUND_TITLE", "art": "res://assets/ui/first_sound.svg", "section": "learning"},
	{"id": "syllable_claps", "title": "CLAPS_TITLE", "art": "res://assets/ui/syllable_claps.svg", "section": "learning"},
	{"id": "patterns", "title": "PATTERN_TITLE", "art": "res://assets/ui/patterns.svg", "section": "thinking"},
	{"id": "sequences", "title": "SEQ_TITLE", "art": "res://assets/ui/sequences/plant_3.svg", "section": "thinking"},
	{"id": "move_with_fox", "title": "MOVE_TITLE", "art": "res://assets/characters/foxie_happy.svg", "section": "creative"},
	{"id": "breathing", "title": "BREATHE_TITLE", "art": "res://assets/ui/sequences/balloon_3.svg", "section": "creative"},
	{"id": "feelings", "title": "FEEL_TITLE", "art": "res://assets/ui/feelings/happy.svg", "section": "english"},
	{"id": "fox_books", "title": "BOOKS_TITLE", "art": "res://assets/illustrations/stories/rainbow.svg", "section": "english"},
	{"id": "make_friend", "title": "FRIEND_TITLE", "art": "res://assets/objects/animals/bear.svg", "section": "creative"},
]

static func item(id: String) -> Dictionary:
	for entry: Dictionary in ITEMS:
		if entry.id == id:
			return entry
	return {}

static func earned() -> Array:
	return ITEMS.filter(func(entry: Dictionary) -> bool: return ProgressManager.has_sticker(entry.id))

static func count_in(section: String) -> Vector2i:
	var total := 0
	var have := 0
	for entry: Dictionary in ITEMS:
		if section == "all" or entry.section == section:
			total += 1
			have += int(ProgressManager.has_sticker(entry.id))
	return Vector2i(have, total)

# A round sticker: the activity's picture on a white disc with a soft rim.
static func sticker(id: String, side: float, earned_state: bool) -> Control:
	var entry := item(id)
	var disc := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fffdf7") if earned_state else Color("eef0e6")
	style.set_corner_radius_all(int(side * 0.5))
	style.set_border_width_all(6 if earned_state else 3)
	style.border_color = Color("ffffff") if earned_state else Color("d9ddcf")
	style.shadow_color = Color(0.2, 0.3, 0.25, 0.25 if earned_state else 0.0)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	style.set_content_margin_all(side * 0.16)
	disc.add_theme_stylebox_override("panel", style)
	disc.custom_minimum_size = Vector2.ONE * side
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = UiKit.trimmed(str(entry.get("art", "res://assets/ui/star.svg")))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.add_child(picture)
	if not earned_state:
		UiKit.silhouette(picture, Color(0.55, 0.62, 0.58, 0.45))
	return disc
