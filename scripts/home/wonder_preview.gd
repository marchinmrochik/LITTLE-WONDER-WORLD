extends Control

const DUCK := preload("res://assets/objects/animals/duck.svg")
const CARROT := preload("res://assets/objects/food/carrot.svg")
const FOX := preload("res://assets/characters/foxie.svg")
var screen := ""
var layer: Control

func _ready() -> void:
	show_screen("catalog")

func handle_back() -> bool:
	if screen == "catalog":
		return false
	show_screen("catalog")
	return true

func show_screen(id: String) -> void:
	if is_instance_valid(layer):
		remove_child(layer)
		layer.queue_free()
	screen = id
	layer = Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match id:
		"catalog": build_catalog()
		"pond":
			var pond := preload("res://scripts/games/wonder_pond.gd").new()
			layer.add_child(pond)
			pond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"paint":
			var painter := preload("res://scenes/games/number_coloring.tscn").instantiate() as Control
			layer.add_child(painter)
			painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			painter.offset_top = 78
	var back := UiKit.button("BACK", func() -> void:
		if not handle_back():
			GameManager.go_back()
	, UiKit.CREAM, "back")
	back.name = "PreviewBack"
	back.position = Vector2(12, 12)
	layer.add_child(back)

func build_catalog() -> void:
	var panel := UiKit.card(Color("fff0cb"))
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := UiKit.column(18)
	panel.add_child(column)
	var heading := UiKit.row(18)
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(heading)
	var title := UiKit.label("WONDER_CHOOSE", 44)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(title)
	var mascot := TextureRect.new()
	mascot.texture = FOX
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.custom_minimum_size = Vector2(112, 112)
	heading.add_child(mascot)
	var games := UiKit.row(18)
	games.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(games)
	add_tile(games, "pond", "WONDER_POND", DUCK, Color("a4e2ed"))
	add_tile(games, "paint", "WONDER_PAINT", CARROT, Color("ffc49b"))

func add_tile(row: HBoxContainer, id: String, title: String, art: Texture2D, color: Color) -> void:
	var tile := UiKit.button(title, show_screen.bind(id), color)
	tile.name = "Tile_" + id
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.icon = art
	tile.expand_icon = true
	tile.add_theme_constant_override("icon_max_width", 320)
	tile.add_theme_font_size_override("font_size", 32)
	row.add_child(tile)
