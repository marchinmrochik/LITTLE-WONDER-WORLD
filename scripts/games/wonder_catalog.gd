class_name WonderCatalog
extends RefCounted
# Content for the three combined games: "Put it in place", "Where is it hiding?" and "Pixel pictures".
# Each entry is a variant the child can pick from the catalog; rounds are generated from it.

const A := "res://assets/objects/animals/"
const F := "res://assets/objects/food/"
const S := "res://assets/illustrations/stories/"
const L := "res://assets/objects/alphabet/"
const W := "res://assets/ui/wonder/"
const R := "res://assets/ui/reference_games/"
const C := "res://assets/objects/colors/"
const SH := "res://assets/objects/shapes/"
const WD := "res://assets/objects/world/"

# Pictures used as draggable items: art path and the spoken word key (EN and UK clips).
const ITEMS := {
	"cow": [A + "cow.svg", "WORD_COW"], "pig": [A + "pig.svg", "WORD_PIG"], "sheep": [A + "sheep.svg", "WORD_SHEEP"],
	"horse": [A + "horse.svg", "WORD_HORSE"], "chicken": [A + "chicken.svg", "WORD_CHICKEN"], "duck": [A + "duck.svg", "WORD_DUCK"],
	"cat": [A + "cat.svg", "WORD_CAT"], "dog": [A + "dog.svg", "WORD_DOG"], "rabbit": [A + "rabbit.svg", "WORD_RABBIT"],
	"bear": [A + "bear.svg", "WORD_BEAR"], "lion": [A + "lion.svg", "WORD_LION"], "elephant": [A + "elephant.svg", "WORD_ELEPHANT"],
	"fox": ["res://assets/characters/foxie_happy.svg", "BOOK_WORD_FOX"],
	"hedgehog": [S + "hedgehog.svg", "WONDER_WORD_HEDGEHOG"], "squirrel": [S + "squirrel.svg", "WONDER_WORD_SQUIRREL"],
	"raccoon": [L + "raccoon.svg", "WONDER_WORD_RACCOON"], "bird": [S + "bird.svg", "WONDER_WORD_BIRD"],
	"bee": [S + "bee.svg", "WONDER_WORD_BEE"], "butterfly": [S + "butterfly.svg", "BOOK_WORD_BUTTERFLY"],
	"kite": [S + "kite.svg", "WONDER_WORD_KITE"], "fish": [L + "fish.svg", "BOOK_WORD_FISH"],
	"whale": [L + "whale.svg", "WONDER_WORD_WHALE"], "turtle": [L + "turtle.svg", "WONDER_WORD_TURTLE"],
	"frog": [S + "frog.svg", "WONDER_WORD_FROG"], "penguin": [S + "penguin.svg", "WONDER_WORD_PENGUIN"],
	"apple": [F + "apple.svg", "FOOD_WORD_APPLE"], "banana": [F + "banana.svg", "FOOD_WORD_BANANA"],
	"orange": [F + "orange.svg", "FOOD_WORD_ORANGE"], "pear": [F + "pear.svg", "FOOD_WORD_PEAR"],
	"strawberry": [F + "strawberry.svg", "FOOD_WORD_STRAWBERRY"], "watermelon": [F + "watermelon.svg", "FOOD_WORD_WATERMELON"],
	"carrot": [F + "carrot.svg", "FOOD_WORD_CARROT"], "cucumber": [F + "cucumber.svg", "FOOD_WORD_CUCUMBER"],
	"tomato": [F + "tomato.svg", "FOOD_WORD_TOMATO"], "cheese": [F + "cheese.svg", "FOOD_WORD_CHEESE"],
	"bread": [F + "bread.svg", "FOOD_WORD_BREAD"], "milk": [F + "milk.svg", "FOOD_WORD_MILK"],
	"sun": [S + "sun.svg", "WONDER_WORD_SUN"], "moon": [S + "moon.svg", "WONDER_WORD_MOON"],
	"snowman": [S + "snowman.svg", "WONDER_WORD_SNOWMAN"], "sled": [S + "sled.svg", "WONDER_WORD_SLED"],
	"snowflake": [S + "snowflake.svg", "WONDER_WORD_SNOWFLAKE"], "boots": [S + "boots.svg", "WONDER_WORD_BOOTS"],
	"icecream": [L + "icecream.svg", "WONDER_WORD_ICE_CREAM"], "flowers": [S + "flowers.svg", "BOOK_WORD_FLOWER"],
	"mushroom": [L + "mushroom.svg", "WONDER_WORD_MUSHROOM"], "pumpkin": [S + "pumpkin.svg", "WONDER_WORD_PUMPKIN"],
	"tree": [WD + "tree.svg", "WORLD_PLANTS_TREE_WORD"], "leaf": [WD + "leaf.svg", "WORLD_PLANTS_LEAF_WORD"],
	"flower": [WD + "flower.svg", "WORLD_PLANTS_FLOWER_WORD"], "house": [L + "house.svg", "BOOK_WORD_HOUSE"],
	"car": ["res://assets/objects/coloring/car.svg", "BOOK_WORD_CAR"], "gift": [S + "gift.svg", "WONDER_WORD_GIFT"],
	"star": [SH + "star.svg", "SHAPE_WORD_STAR"], "heart": [SH + "heart.svg", "SHAPE_WORD_HEART"],
	"circle": [SH + "circle.svg", "SHAPE_WORD_CIRCLE"], "triangle": [SH + "triangle.svg", "SHAPE_WORD_TRIANGLE"],
	"square": [SH + "square.svg", "SHAPE_WORD_SQUARE"],
	"red": [C + "red.svg", "COLOR_WORD_RED"], "blue": [C + "blue.svg", "COLOR_WORD_BLUE"], "yellow": [C + "yellow.svg", "COLOR_WORD_YELLOW"],
	"green": [C + "green.svg", "COLOR_WORD_GREEN"], "orange_ball": [C + "orange.svg", "COLOR_WORD_ORANGE"],
	"purple": [C + "purple.svg", "COLOR_WORD_PURPLE"], "pink": [C + "pink.svg", "COLOR_WORD_PINK"], "brown": [C + "brown.svg", "COLOR_WORD_BROWN"],
	"floe": [R + "ice_2.svg", ""], "toy_1": [R + "toy_1.svg", ""], "toy_2": [R + "toy_2.svg", ""], "toy_3": [R + "toy_3.svg", ""],
}

const BALL_COLORS := {"red": Color("d85e63"), "blue": Color("5b8fc7"), "yellow": Color("efc75e"), "green": Color("7cb87f"),
	"orange_ball": Color("f0913f"), "purple": Color("9980bc"), "pink": Color("e88fb4"), "brown": Color("a8774e")}

# Groups shown as filters in the variant catalog.
const PLACE_GROUPS := [["build", "PLACE_GROUP_BUILD"], ["sort", "PLACE_GROUP_SORT"], ["size", "PLACE_GROUP_SIZE"], ["pattern", "PLACE_GROUP_PATTERN"], ["color", "PLACE_GROUP_COLOR"]]

# World space of the play field is 1000 x 600; parts are placed in the upper 420 pixels.
const PLACE := [
	{"id": "build_duck", "kind": "build", "title": "PLACE_DUCK", "icon": R + "duck_body.svg", "parts": [
		["body", R + "duck_body.svg", [370, 100, 240, 234], ""], ["wing", R + "duck_wing.svg", [404, 212, 124, 73], ""],
		["beak", R + "duck_beak.svg", [590, 140, 86, 46], ""]]},
	{"id": "build_house", "kind": "build", "title": "PLACE_HOUSE", "icon": "res://assets/objects/coloring/house.svg", "parts": [
		["chimney", S + "chimney.svg", [558, 44, 40, 72], ""], ["roof", S + "roof.svg", [360, 24, 280, 140], ""],
		["walls", S + "walls.svg", [392, 160, 216, 228], ""], ["window", S + "window_idle.svg", [414, 196, 58, 56], ""],
		["window", S + "window_idle.svg", [528, 196, 58, 56], ""], ["door", S + "door_idle.svg", [468, 290, 64, 98], ""]]},
	{"id": "build_snowman", "kind": "build", "title": "PLACE_SNOWMAN", "icon": S + "snowman.svg", "parts": [
		["bottom", W + "snowball.svg", [420, 252, 160, 160], ""], ["middle", W + "snowball.svg", [445, 148, 110, 110], ""],
		["head", W + "snow_head.svg", [460, 74, 80, 80], ""], ["hat", W + "snow_hat.svg", [456, 16, 88, 72], ""],
		["nose", W + "snow_nose.svg", [498, 104, 70, 21], ""]]},
	{"id": "build_boat", "kind": "build", "title": "PLACE_BOAT", "icon": R + "sail.svg", "parts": [
		["mast", W + "boat_mast.svg", [492, 62, 20, 240], ""], ["sail_left", W + "boat_sail_left.svg", [386, 92, 104, 166], ""],
		["sail_right", W + "boat_sail_right.svg", [514, 106, 92, 148], ""], ["flag", W + "boat_flag.svg", [494, 18, 62, 58], ""],
		["hull", W + "boat_hull.svg", [330, 296, 340, 134], ""]]},
	{"id": "build_face", "kind": "build", "title": "PLACE_FACE", "icon": W + "face.svg", "parts": [
		["face", W + "face.svg", [365, 40, 270, 300], ""], ["ear", W + "face_ear.svg", [328, 160, 48, 76], "WORLD_BODY_EAR_WORD"],
		["ear", W + "face_ear.svg", [624, 160, 48, 76], "WORLD_BODY_EAR_WORD"], ["eye", W + "face_eye.svg", [425, 150, 66, 54], "WORLD_BODY_EYE_WORD"],
		["eye", W + "face_eye.svg", [509, 150, 66, 54], "WORLD_BODY_EYE_WORD"], ["nose", W + "face_nose.svg", [484, 205, 32, 49], "WORLD_BODY_NOSE_WORD"],
		["mouth", W + "face_mouth.svg", [448, 258, 104, 53], "WORLD_BODY_MOUTH_WORD"]]},
	{"id": "sort_farm_forest", "kind": "sort", "title": "PLACE_FARM_FOREST", "icon": R + "farm.svg", "zones": [
		["farm", R + "farm.svg", "WONDER_ZONE_FARM", ["cow", "pig", "sheep", "horse", "chicken", "duck"]],
		["forest", R + "forest.svg", "WONDER_ZONE_FOREST", ["bear", "rabbit", "fox", "hedgehog", "squirrel", "raccoon"]]]},
	{"id": "sort_fruit_veg", "kind": "sort", "title": "PLACE_FRUIT_VEG", "icon": "res://assets/objects/counting/basket.svg", "zones": [
		["fruit", "res://assets/objects/counting/basket.svg", "WONDER_ZONE_FRUIT", ["apple", "banana", "orange", "pear", "strawberry", "watermelon"]],
		["vegetables", "res://assets/objects/counting/basket.svg", "WONDER_ZONE_VEGETABLES", ["carrot", "cucumber", "tomato", "pumpkin"]]]},
	{"id": "sort_fly_swim", "kind": "sort", "title": "PLACE_FLY_SWIM", "icon": S + "cloud.svg", "zones": [
		["sky", S + "cloud.svg", "WONDER_ZONE_SKY", ["bird", "bee", "butterfly", "kite"]],
		["water", S + "pond.svg", "WONDER_ZONE_WATER", ["fish", "whale", "turtle", "frog"]]]},
	{"id": "sort_seasons", "kind": "sort", "title": "PLACE_SEASONS", "icon": S + "snowflake.svg", "zones": [
		["summer", S + "sun.svg", "WONDER_ZONE_SUMMER", ["icecream", "watermelon", "flowers", "strawberry"]],
		["winter", S + "snowflake.svg", "WONDER_ZONE_WINTER", ["snowman", "sled", "penguin", "boots"]]]},
	{"id": "sort_colors", "kind": "sort", "title": "PLACE_COLOR_SORT", "icon": C + "red.svg", "zones": [
		["red", C + "red.svg", "COLOR_WORD_RED", ["apple", "strawberry", "tomato"]],
		["yellow", C + "yellow.svg", "COLOR_WORD_YELLOW", ["banana", "cheese", "sun"]],
		["green", C + "green.svg", "COLOR_WORD_GREEN", ["cucumber", "pear", "frog"]]]},
	{"id": "size_fish", "kind": "size", "title": "BOOK_WORD_FISH", "item": "fish"},
	{"id": "size_penguin", "kind": "size", "title": "WONDER_WORD_PENGUIN", "item": "penguin"},
	{"id": "size_apple", "kind": "size", "title": "FOOD_WORD_APPLE", "item": "apple"},
	{"id": "size_bear", "kind": "size", "title": "WORD_BEAR", "item": "bear"},
	{"id": "size_tree", "kind": "size", "title": "WORLD_PLANTS_TREE_WORD", "item": "tree"},
	{"id": "size_star", "kind": "size", "title": "SHAPE_WORD_STAR", "item": "star"},
	{"id": "size_duck", "kind": "size", "title": "WORD_DUCK", "item": "duck"},
	{"id": "size_snowman", "kind": "size", "title": "WONDER_WORD_SNOWMAN", "item": "snowman"},
	{"id": "size_mushroom", "kind": "size", "title": "WONDER_WORD_MUSHROOM", "item": "mushroom"},
	{"id": "size_house", "kind": "size", "title": "BOOK_WORD_HOUSE", "item": "house"},
	{"id": "size_flower", "kind": "size", "title": "WORLD_PLANTS_FLOWER_WORD", "item": "flower"},
	{"id": "size_car", "kind": "size", "title": "BOOK_WORD_CAR", "item": "car"},
	{"id": "size_floe", "kind": "size", "title": "PLACE_ICE_FLOES", "item": "floe"},
	{"id": "pattern_fruit", "kind": "pattern", "title": "PLACE_PATTERN_FRUIT", "items": ["apple", "banana", "pear"]},
	{"id": "pattern_pets", "kind": "pattern", "title": "PLACE_PATTERN_PETS", "items": ["cat", "dog", "rabbit"]},
	{"id": "pattern_sky", "kind": "pattern", "title": "PLACE_PATTERN_SKY", "items": ["sun", "moon", "star"]},
	{"id": "pattern_balls", "kind": "pattern", "title": "PLACE_PATTERN_BALLS", "items": ["red", "blue", "yellow"]},
	{"id": "pattern_shapes", "kind": "pattern", "title": "PLACE_PATTERN_SHAPES", "items": ["star", "heart", "circle"]},
	{"id": "pattern_water", "kind": "pattern", "title": "PLACE_PATTERN_WATER", "items": ["fish", "turtle", "frog"]},
	{"id": "pattern_garden", "kind": "pattern", "title": "PLACE_PATTERN_GARDEN", "items": ["leaf", "flower", "mushroom"]},
	{"id": "pattern_veg", "kind": "pattern", "title": "PLACE_PATTERN_VEG", "items": ["carrot", "tomato", "cucumber"]},
	{"id": "pattern_farm", "kind": "pattern", "title": "PLACE_PATTERN_FARM", "items": ["duck", "chicken", "pig"]},
	{"id": "pattern_winter", "kind": "pattern", "title": "PLACE_PATTERN_WINTER", "items": ["snowflake", "snowman", "sled"]},
	{"id": "color_balls", "kind": "color", "title": "PLACE_COLOR_BALLS", "icon": C + "blue.svg"},
	{"id": "color_ice_cream", "kind": "color", "title": "PLACE_ICE_CREAM", "icon": R + "cone.svg"},
]

const HIDE_GROUPS := [["shell", "HIDE_GROUP_SHELL"], ["memory", "HIDE_GROUP_MEMORY"]]
# Covers and what hides under them. Memory variants hide different animals and ask for one by name.
const HIDE := [
	{"id": "cups_fruit", "mode": "shell", "title": "HIDE_CUPS", "cover": R + "cup.svg", "items": ["apple", "strawberry", "orange", "pear"]},
	{"id": "leaves_bugs", "mode": "shell", "title": "HIDE_LEAVES", "cover": R + "leaf.svg", "items": ["bee", "butterfly", "hedgehog", "frog"]},
	{"id": "bushes_friends", "mode": "shell", "title": "HIDE_BUSHES", "cover": WD + "bush.svg", "items": ["rabbit", "fox", "squirrel", "duck"]},
	{"id": "hats_toys", "mode": "shell", "title": "HIDE_HATS", "cover": L + "hat.svg", "items": ["toy_1", "toy_2", "toy_3", "star"]},
	{"id": "gifts_toys", "mode": "shell", "title": "HIDE_GIFTS", "cover": S + "gift.svg", "items": ["toy_1", "toy_2", "toy_3", "heart"]},
	{"id": "clouds_sky", "mode": "shell", "title": "HIDE_CLOUDS", "cover": S + "cloud.svg", "items": ["sun", "moon", "bird", "kite"]},
	{"id": "leaves_farm", "mode": "memory", "title": "HIDE_MEMORY_FARM", "cover": R + "leaf.svg", "items": ["cow", "pig", "sheep", "horse", "chicken", "duck"]},
	{"id": "bushes_zoo", "mode": "memory", "title": "HIDE_MEMORY_ZOO", "cover": WD + "bush.svg", "items": ["lion", "elephant", "bear", "rabbit", "cat", "dog"]},
	{"id": "cups_pets", "mode": "memory", "title": "HIDE_MEMORY_PETS", "cover": R + "cup.svg", "items": ["cat", "dog", "rabbit", "duck", "chicken", "pig"]},
]
const FIND_KEYS := {"cow": "FIND_COW", "pig": "FIND_PIG", "sheep": "FIND_SHEEP", "horse": "FIND_HORSE", "chicken": "FIND_CHICKEN",
	"duck": "FIND_DUCK", "lion": "FIND_LION", "elephant": "FIND_ELEPHANT", "bear": "FIND_BEAR", "rabbit": "FIND_RABBIT", "cat": "FIND_CAT", "dog": "FIND_DOG"}

# Pixel pictures. Digits index PIXEL_COLORS; 0 stays empty. Size follows difficulty: 4, 5 or 6 cells.
const PIXEL_COLORS := [Color("fcf8ed"), Color("e06a6a"), Color("efc75e"), Color("6fb37a"), Color("6fa3d6"), Color("a8774e"), Color("a084d6"), Color("f29a48"), Color("ef93b6")]
const GRID_GROUPS := [["easy", "EASY"], ["normal", "NORMAL"], ["advanced", "ADVANCED"]]
const GRIDS := [
	{"id": "sun4", "title": "WONDER_WORD_SUN", "rows": ["0220", "2772", "2772", "0220"]},
	{"id": "tree4", "title": "WORLD_PLANTS_TREE_WORD", "rows": ["0330", "3333", "0330", "0550"]},
	{"id": "house4", "title": "BOOK_WORD_HOUSE", "rows": ["0110", "1111", "2442", "2442"]},
	{"id": "flower4", "title": "WORLD_PLANTS_FLOWER_WORD", "rows": ["0880", "8228", "0880", "0330"]},
	{"id": "apple4", "title": "FOOD_WORD_APPLE", "rows": ["0030", "0110", "1111", "0110"]},
	{"id": "mushroom4", "title": "WONDER_WORD_MUSHROOM", "rows": ["0110", "1111", "0220", "0220"]},
	{"id": "flower5", "title": "WORLD_PLANTS_FLOWER_WORD", "rows": ["00700", "07870", "78887", "07870", "00300"]},
	{"id": "boat5", "title": "PLACE_BOAT", "rows": ["00400", "04400", "00440", "55555", "05550"]},
	{"id": "heart5", "title": "SHAPE_WORD_HEART", "rows": ["01010", "18111", "11111", "01110", "00100"]},
	{"id": "house5", "title": "BOOK_WORD_HOUSE", "rows": ["00100", "01110", "11111", "22422", "22522"]},
	{"id": "tree5", "title": "WORLD_PLANTS_TREE_WORD", "rows": ["00300", "03330", "33333", "00500", "00500"]},
	{"id": "sun5", "title": "WONDER_WORD_SUN", "rows": ["20202", "02720", "27772", "02720", "20202"]},
	{"id": "butterfly5", "title": "BOOK_WORD_BUTTERFLY", "rows": ["60006", "66566", "08580", "66566", "60006"]},
	{"id": "mushroom5", "title": "WONDER_WORD_MUSHROOM", "rows": ["01110", "11211", "11111", "00200", "00200"]},
	{"id": "rainbow6", "title": "BOOK_WORD_RAINBOW", "rows": ["011110", "122221", "123321", "123321", "120021", "100001"]},
	{"id": "house6", "title": "BOOK_WORD_HOUSE", "rows": ["001100", "011110", "111111", "242242", "222222", "225522"]},
	{"id": "tree6", "title": "WORLD_PLANTS_TREE_WORD", "rows": ["003300", "031330", "333313", "033330", "005500", "005500"]},
	{"id": "flower6", "title": "WORLD_PLANTS_FLOWER_WORD", "rows": ["008800", "082280", "008800", "003000", "033300", "003000"]},
	{"id": "cat6", "title": "WORD_CAT", "rows": ["700007", "770077", "777777", "737737", "778877", "077770"]},
	{"id": "car6", "title": "BOOK_WORD_CAR", "rows": ["000000", "001110", "014441", "111111", "151151", "000000"]},
	{"id": "star6", "title": "SHAPE_WORD_STAR", "rows": ["002200", "002200", "222222", "027720", "020020", "200002"]},
	{"id": "icecream6", "title": "WONDER_WORD_ICE_CREAM", "rows": ["001100", "018810", "011110", "055550", "005500", "000500"]},
]

static func item(id: String) -> Dictionary:
	var entry: Array = ITEMS[id]
	return {"id": id, "art": entry[0], "word": entry[1]}

static func entry(list: Array, id: String) -> Dictionary:
	for value: Dictionary in list:
		if value.id == id:
			return value
	return {}

static func place_icon(variant: Dictionary) -> String:
	if variant.has("icon"):
		return variant.icon
	if variant.has("item"):
		return ITEMS[variant.item][0]
	return ITEMS[variant.items[0]][0]

static func grid_level(variant: Dictionary) -> String:
	return ["easy", "normal", "advanced"][clampi(variant.rows.size() - 4, 0, 2)]

# Entries for MaterialPicker: id, illustration or texture, caption and filter group.
static func picker_entries(game: String) -> Array:
	var result: Array = []
	match game:
		"place":
			for variant: Dictionary in PLACE:
				result.append({"id": variant.id, "illustration": place_icon(variant), "word_key": variant.title, "text": caption(variant.title), "group": variant.kind})
		"hide":
			for variant: Dictionary in HIDE:
				result.append({"id": variant.id, "illustration": variant.cover, "word_key": variant.title, "text": caption(variant.title), "group": variant.mode})
		"grid":
			for variant: Dictionary in GRIDS:
				result.append({"id": variant.id, "texture": grid_texture(variant.rows), "word_key": variant.title, "text": caption(variant.title), "group": grid_level(variant)})
	return result

# Spoken words end with a period for natural speech; a caption reads as a name.
static func caption(key: String) -> String:
	return LocalizationManager.text(key).trim_suffix(".")

static func grid_texture(rows: Array) -> Texture2D:
	var cells := rows.size()
	var image := Image.create(cells * 8, cells * 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y: int in range(cells):
		for x: int in range(cells):
			var value := int(rows[y][x])
			if value > 0:
				image.fill_rect(Rect2i(x * 8, y * 8, 7, 7), PIXEL_COLORS[value])
	return ImageTexture.create_from_image(image)
