extends Control

const ROW_HEIGHT := 248.0
const COLUMNS := 4
const TILE_PALETTES := [
	Color("c4ebc6"), Color("b7e6f1"), Color("ffddaa"), Color("ddd0f5"),
	Color("ffd0ad"), Color("f5c9e2"), Color("ffecad"), Color("bce9da"),
]
var entries_offset := 0
var scroll := TouchScroll.new()
var choices := Control.new()
var cells: Array[ChildButton] = []
var overlay_paused := false
var binding_signature := ""
var restore_offset := 0
const BASE_ENTRIES := [
	{"node":"AnimalsButton", "title":"ANIMALS_TITLE", "art":"res://assets/objects/animals/cat.svg", "route":"animals"},
	{"node":"ColorsButton", "title":"COLORS_TITLE", "art":"res://assets/objects/colors/blue.svg", "route":"colors"},
	{"node":"FeedingButton", "title":"FEED_TITLE", "art":"res://assets/objects/food/apple.svg", "route":"feeding"},
	{"node":"ShapesButton", "title":"SHAPES_TITLE", "art":"res://assets/objects/shapes/star.svg", "route":"shapes"},
	{"node":"PuzzlesButton", "title":"PUZZLES_TITLE", "art":"res://assets/objects/animals/rabbit.svg", "route":"puzzles"},
	{"node":"MemoryButton", "title":"MEMORY_TITLE", "art":"res://assets/ui/memory_back.svg", "route":"memory"},
	{"node":"CountingButton", "title":"COUNT_TITLE", "art":"res://assets/objects/counting/basket.svg", "route":"counting"},
	{"node":"DrawWordButton","title":"CROC_TITLE","art":"res://assets/ui/draw_word.svg","route":"draw_word"},
	{"node":"DrawingButton", "title":"DRAW_TITLE", "art":"res://assets/ui/drawing.svg", "route":"drawing"},
	{"node":"ColoringButton", "title":"BOOK_TITLE", "art":"res://assets/ui/coloring.svg", "route":"coloring_gallery"},
	{"node":"XylophoneButton", "title":"XYLO_TITLE", "art":"res://assets/ui/xylophone.svg", "route":"xylophone"},
	{"node":"LettersButton","title":"ALPH_TITLE","art":"res://assets/ui/letters.svg","route":"letters"},
	{"node":"TraceShapesButton","title":"TRACE_SHAPES_TITLE","art":"res://assets/ui/trace_shapes.svg","route":"trace_shapes"},
	{"node":"SyllablesButton","title":"BLEND_TITLE","art":"res://assets/ui/syllables.svg","route":"syllables"},
	{"node":"BalloonsButton","title":"BALLOONS_TITLE","art":"res://assets/ui/balloons.svg","route":"balloons"},
	{"node":"LivingDrawingButton","title":"LIVE_TITLE","art":"res://assets/ui/living_house.svg","route":"living_gallery"},
	{"node":"WorldButton","title":"WORLD_TITLE","art":"res://assets/objects/world/flower.svg","route":"world"},
	{"node":"FoxVanButton","title":"VAN_TITLE","art":"res://assets/ui/fox_van.svg","route":"fox_van"},
	{"node":"NumberColoringButton","title":"WONDER_PAINT","art":"res://assets/objects/food/carrot.svg","route":"number_coloring_gallery"},
	{"node":"ClothesPairsButton","title":"CLOTHES_TITLE","art":"res://assets/ui/clothes_pairs.svg","route":"clothes_pairs"},
	{"node":"ColorTrailsButton","title":"TRAIL_TITLE","art":"res://assets/ui/color_trails.svg","route":"color_trails"},
	{"node":"SoftTossButton","title":"TOSS_TITLE","art":"res://assets/ui/soft_toss.svg","route":"soft_toss"},
	{"node":"FirstSoundButton","title":"FIRST_SOUND_TITLE","art":"res://assets/ui/first_sound.svg","route":"first_sound"},
	{"node":"SyllableClapsButton","title":"CLAPS_TITLE","art":"res://assets/ui/syllable_claps.svg","route":"syllable_claps"},
	{"node":"PatternsButton","title":"PATTERN_TITLE","art":"res://assets/ui/patterns.svg","route":"patterns"},
	{"node":"SequencesButton","title":"SEQ_TITLE","art":"res://assets/ui/sequences/plant_3.svg","route":"sequences"},
	{"node":"BreakTimeButton","title":"BREAK_TITLE","art":"res://assets/characters/foxie_happy.svg","route":"break_time"},
	{"node":"FeelingsButton","title":"FEEL_TITLE","art":"res://assets/ui/feelings/happy.svg","route":"feelings"},
	{"node":"FoxBooksButton","title":"BOOKS_TITLE","art":"res://assets/illustrations/stories/rainbow.svg","route":"fox_books"},
	{"node":"MakeFriendButton","title":"FRIEND_TITLE","art":"res://assets/objects/animals/bear.svg","route":"make_friend"},
]

var entries: Array = BASE_ENTRIES.duplicate()
var all_entries: Array = []
var filter := "all"
var clearing_buttons: Dictionary = {}
# Five clearings of the activity map; each shows how many of its stickers are collected.
const CLEARINGS := [
	{"id": "all", "title": "MAP_ALL", "art": "res://assets/ui/star.svg"},
	{"id": "english", "title": "MAP_WORDS", "art": "res://assets/objects/animals/cat.svg"},
	{"id": "learning", "title": "MAP_LETTERS", "art": "res://assets/ui/letters.svg"},
	{"id": "numbers", "title": "MAP_NUMBERS", "art": "res://assets/objects/counting/basket.svg"},
	{"id": "thinking", "title": "MAP_THINKING", "art": "res://assets/objects/animals/rabbit.svg"},
	{"id": "creative", "title": "MAP_CREATING", "art": "res://assets/ui/drawing.svg"},
]
const GALLERY_SECTIONS := {"coloring_gallery": "creative", "number_coloring_gallery": "numbers", "living_gallery": "creative", "world": "learning"}
const GALLERY_STICKERS := {"break_time": "move_with_fox", "coloring_gallery": "coloring", "number_coloring_gallery": "number_coloring", "living_gallery": "living_drawing"}

static func section_of(route: String) -> String:
	if GALLERY_SECTIONS.has(route):
		return GALLERY_SECTIONS[route]
	return str(GameManager.games.get(route, {}).get("section", "creative"))

static func sticker_of(route: String) -> String:
	return GALLERY_STICKERS.get(route, route)

func _ready() -> void:
	for item: Dictionary in GameManager.NEW_ACTIVITIES:
		if not entries.any(func(e: Dictionary) -> bool: return e.route == item.id or (item.id == "number_coloring" and e.route == "number_coloring_gallery")):
			entries.append({"node": "Activity_" + item.id, "title": item.title, "art": item.art, "route": item.id})
	restore_offset = GameManager.activities_scroll
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all_entries = entries.duplicate()
	var top := UiKit.row(12)
	top.name = "ActivitiesTop"
	column.add_child(top)
	var title := UiKit.title("ACTIVITIES_TITLE")
	top.add_child(title)
	top.add_child(UiKit.spacer())
	var map := UiKit.row(10)
	map.name = "ActivityMap"
	column.add_child(map)
	for clearing: Dictionary in CLEARINGS:
		var chip := UiKit.button(clearing.title, set_filter.bind(clearing.id), UiKit.MINT if clearing.id == "all" else UiKit.CREAM, "")
		chip.name = "Clearing_" + str(clearing.id)
		chip.icon = UiKit.trimmed(clearing.art)
		chip.add_theme_constant_override("icon_max_width", 40)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_size_override("font_size", 19)
		var tally := StickerBook.count_in(clearing.id)
		chip.text = "%s  %d/%d" % [LocalizationManager.text(clearing.title), tally.x, tally.y]
		clearing_buttons[clearing.id] = chip
		map.add_child(chip)
	scroll.name = "ActivitiesScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_deadzone = 18
	column.add_child(scroll)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(choices)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _sync_cells())
	scroll.resized.connect(func() -> void: call_deferred("_sync_cells"))
	var companion := UiKit.button("MEADOW_TITLE",func() -> void: GameManager.navigate("meadow"),UiKit.MINT)
	companion.name = "MeadowButton"
	companion.icon = load(CompanionCatalog.illustration(SettingsManager.values.companion))
	companion.add_theme_constant_override("icon_max_width",44)
	top.add_child(companion)
	var stickers := UiKit.button("STICKERS_TITLE", func() -> void: GameManager.navigate("stickers"), Color("ffe0a1"))
	stickers.name = "StickersButton"
	stickers.icon = UiKit.trimmed("res://assets/ui/star.svg")
	stickers.add_theme_constant_override("icon_max_width", 40)
	top.add_child(stickers)
	var preview := UiKit.button("WONDER_PREVIEW", func() -> void: GameManager.navigate("wonder_preview"), UiKit.CREAM)
	preview.name = "WonderPreviewButton"
	top.add_child(preview)
	# The child comes back to the clearing they were looking at.
	if GameManager.activities_filter != "all" and clearing_buttons.has(GameManager.activities_filter):
		apply_filter(GameManager.activities_filter)
	call_deferred("_restore_scroll")

func _restore_scroll() -> void:
	if not is_inside_tree(): return
	var tree := get_tree()
	await tree.process_frame
	if not is_inside_tree(): return
	_sync_cells()
	await tree.process_frame
	if not is_inside_tree(): return
	scroll.scroll_vertical = restore_offset
	_sync_cells()

func _sync_cells() -> void:
	if not is_inside_tree() or scroll.size.y <= 0:
		return
	choices.custom_minimum_size = Vector2(0,ceili(entries.size()/float(COLUMNS))*ROW_HEIGHT)
	var first := maxi(0,int(scroll.scroll_vertical/ROW_HEIGHT)-1)*COLUMNS
	var count := mini(entries.size()-first,(ceili(scroll.size.y/ROW_HEIGHT)+2)*COLUMNS)
	var width := maxf(200,scroll.size.x-scroll.get_v_scroll_bar().size.x)
	var signature := str([first,count,width,entries.size(),SettingsManager.values.locale])
	GameManager.activities_scroll=scroll.scroll_vertical
	if signature==binding_signature:return
	binding_signature=signature
	while cells.size() < count:
		var button := UiKit.button("",func() -> void: pass,UiKit.CREAM)
		button.pressed.connect(func() -> void:
			if not overlay_paused and not scroll.dragging:
				GameManager.navigate(str(button.get_meta("route")))
		)
		choices.add_child(button)
		var row := UiKit.column(6)
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left=18;row.offset_right=-18;row.offset_top=16;row.offset_bottom=-16
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.custom_minimum_size=Vector2(90,125)
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(picture)
		var badge := TextureRect.new()
		badge.name = "StickerBadge"
		badge.texture = UiKit.trimmed("res://assets/ui/star.svg")
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size = Vector2(40, 40)
		button.add_child(badge)
		var label := UiKit.label("",24)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		cells.append(button)
	for cell: ChildButton in cells:
		cell.name="VirtualCell_"+str(cell.get_instance_id())
	for i: int in range(cells.size()):
		var button := cells[i]
		button.visible=i<count
		if not button.visible:
			button.name="UnusedCell_"+str(i)
			continue
		var index := first+i
		var item: Dictionary=entries[index]
		button.name=item.node
		button.set_meta("route",item.route)
		button.set_meta("index",index)
		var tint: Color = TILE_PALETTES[index % TILE_PALETTES.size()]
		for state: String in ["normal", "hover", "pressed"]:
			var fill := tint.lightened(0.10) if state == "hover" else tint.darkened(0.09) if state == "pressed" else tint
			var surface := UiKit.panel(fill, 30, 0)
			surface.shadow_color = tint.darkened(0.42)
			surface.shadow_size = 2
			surface.shadow_offset = Vector2(0, 3)
			button.add_theme_stylebox_override(state, surface)
		button.accessibility_name = LocalizationManager.text(item.title)
		button.position=Vector2((index%COLUMNS)*width/COLUMNS,(index/COLUMNS)*ROW_HEIGHT)
		button.size=Vector2(width/COLUMNS-12,ROW_HEIGHT-14)
		var row := button.get_child(0)
		row.get_child(0).texture=load(item.art)
		row.get_child(1).text=LocalizationManager.text(item.title)
		var badge := button.get_node("StickerBadge") as TextureRect
		badge.position = Vector2(button.size.x - 52, 10)
		badge.visible = ProgressManager.has_sticker(sticker_of(str(item.route)))
	GameManager.activities_scroll=scroll.scroll_vertical

# Show only one clearing's activities (or all of them).
func set_filter(section: String) -> void:
	if overlay_paused:
		return
	apply_filter(section)
	AudioManager.say("MAP_SAY_" + {"all": "ALL", "english": "WORDS", "learning": "LETTERS", "numbers": "NUMBERS", "thinking": "THINKING", "creative": "CREATING"}[section])
	scroll.scroll_vertical = 0
	_sync_cells()

func apply_filter(section: String) -> void:
	filter = section
	GameManager.activities_filter = section
	entries = all_entries.duplicate() if section == "all" else all_entries.filter(func(e: Dictionary) -> bool: return section_of(str(e.route)) == section)
	for id: String in clearing_buttons:
		var chip: Button = clearing_buttons[id]
		for state: String in ["normal", "hover"]:
			chip.add_theme_stylebox_override(state, UiKit.panel(UiKit.MINT if id == section else UiKit.CREAM, 22, 18))
	binding_signature = ""

func ensure_activity(id: String) -> void:
	if id=="living_drawing":id="living_gallery"
	if id == "coloring": id = "coloring_gallery"
	if id == "number_coloring": id = "number_coloring_gallery"
	if id in ["move_with_fox", "breathing"]: id = "break_time"
	if filter != "all" and not entries.any(func(e: Dictionary) -> bool: return id in [e.node, e.route]):
		apply_filter("all")
	for index: int in range(entries.size()):
		if id in [entries[index].node,entries[index].route]:
			scroll.scroll_vertical=int((index/COLUMNS)*ROW_HEIGHT)
			_sync_cells()
			return

# Compatibility for older rendering fixtures only; no pagination controls in UI.
func set_page(value: int) -> void:
	var index := clampi(value*4,0,entries.size()-1)
	ensure_activity(entries[index].route)

func get_idle_action() -> Dictionary:
	for cell: ChildButton in cells:
		if cell.visible and scroll.get_global_rect().encloses(cell.get_global_rect()):
			return {"from":cell.get_global_rect().get_center()}
	return {}

func set_overlay_paused(value: bool) -> void:
	overlay_paused=value;scroll.interaction_enabled=not value;scroll.cancel_gesture()
