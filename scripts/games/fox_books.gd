extends Control
# Foxie's little books: six short read-aloud stories. Every page has one thing to tap that
# makes it come alive; then the page turns. Pages can be turned back and read again.

const FOX := "res://assets/characters/foxie_waving.svg"
const BOOKS := [
	{"id": "RAIN", "cover": "res://assets/illustrations/stories/rainbow.svg", "pages": [
		{"art": [FOX, "res://assets/illustrations/stories/sun.svg"], "tap": 1, "sfx": "sparkle"},
		{"art": [FOX, "res://assets/illustrations/stories/cloud.svg"], "tap": 1, "sfx": "rain"},
		{"art": [FOX, "res://assets/objects/alphabet/umbrella.svg"], "tap": 1, "sfx": "open"},
		{"art": ["res://assets/illustrations/stories/boots.svg", "res://assets/illustrations/stories/puddle.svg"], "tap": 1, "sfx": "bubble"},
		{"art": ["res://assets/illustrations/stories/rainbow.svg"], "tap": 0, "sfx": "hint"},
		{"art": ["res://assets/characters/foxie_celebrating.svg"], "tap": 0, "sfx": "confetti"}]},
	{"id": "SEED", "cover": "res://assets/ui/sequences/plant_3.svg", "pages": [
		{"art": ["res://assets/ui/sequences/plant_0.svg"], "tap": 0, "sfx": "bubble"},
		{"art": ["res://assets/illustrations/stories/cloud.svg", "res://assets/ui/sequences/plant_0.svg"], "tap": 0, "sfx": "rain"},
		{"art": ["res://assets/illustrations/stories/sun.svg", "res://assets/ui/sequences/plant_0.svg"], "tap": 0, "sfx": "sparkle"},
		{"art": ["res://assets/ui/sequences/plant_1.svg"], "tap": 0, "sfx": "open"},
		{"art": ["res://assets/ui/sequences/plant_3.svg", "res://assets/illustrations/stories/bee.svg"], "tap": 1, "sfx": "boing"},
		{"art": ["res://assets/illustrations/stories/sun.svg", "res://assets/ui/sequences/plant_3.svg", "res://assets/illustrations/stories/cloud.svg"], "tap": 1, "sfx": "confetti"}]},
	{"id": "PARTY", "cover": "res://assets/illustrations/stories/gift.svg", "pages": [
		{"art": [FOX, "res://assets/illustrations/stories/gift.svg"], "tap": 1, "sfx": "open"},
		{"art": ["res://assets/objects/animals/cat.svg", "res://assets/objects/animals/dog.svg", "res://assets/objects/animals/duck.svg"], "tap": 1, "sfx": "bubble"},
		{"art": ["res://assets/ui/sequences/balloon_3.svg", "res://assets/ui/sequences/balloon_2.svg"], "tap": 0, "sfx": "balloon_pop"},
		{"art": ["res://assets/ui/sequences/cake_0.svg"], "tap": 0, "sfx": "sparkle"},
		{"art": [FOX, "res://assets/ui/sequences/cake_1.svg"], "tap": 1, "sfx": "whoosh"},
		{"art": ["res://assets/characters/foxie_celebrating.svg", "res://assets/ui/sequences/cake_2.svg"], "tap": 0, "sfx": "confetti"}]},
	{"id": "SNOW", "cover": "res://assets/illustrations/stories/snowman.svg", "pages": [
		{"art": ["res://assets/illustrations/stories/snowflake.svg", FOX], "tap": 0, "sfx": "sparkle"},
		{"art": [FOX, "res://assets/ui/sequences/snowman_1.svg"], "tap": 1, "sfx": "boing"},
		{"art": ["res://assets/illustrations/stories/snowman.svg"], "tap": 0, "sfx": "sparkle"},
		{"art": [FOX, "res://assets/illustrations/stories/sled.svg"], "tap": 1, "sfx": "whoosh"},
		{"art": ["res://assets/illustrations/stories/penguin.svg", FOX], "tap": 0, "sfx": "bubble"},
		{"art": ["res://assets/illustrations/stories/moon.svg", "res://assets/illustrations/stories/star.svg"], "tap": 1, "sfx": "sparkle"}]},
	{"id": "AUTUMN", "cover": "res://assets/illustrations/stories/tree_autumn.svg", "pages": [
		{"art": ["res://assets/illustrations/stories/tree_autumn.svg", "res://assets/illustrations/stories/leaves.svg"], "tap": 1, "sfx": "whoosh"},
		{"art": ["res://assets/illustrations/stories/hedgehog.svg"], "tap": 0, "sfx": "bubble"},
		{"art": ["res://assets/illustrations/stories/hedgehog.svg", "res://assets/illustrations/stories/mushrooms.svg"], "tap": 1, "sfx": "open"},
		{"art": ["res://assets/illustrations/stories/squirrel.svg", "res://assets/illustrations/stories/hedgehog.svg"], "tap": 0, "sfx": "boing"},
		{"art": ["res://assets/illustrations/stories/basket.svg", "res://assets/illustrations/stories/pumpkin.svg", "res://assets/objects/food/apple.svg"], "tap": 1, "sfx": "sparkle"},
		{"art": ["res://assets/illustrations/stories/leaves.svg", "res://assets/illustrations/stories/hedgehog.svg"], "tap": 1, "sfx": "confetti"}]},
	{"id": "NEST", "cover": "res://assets/illustrations/stories/nest.svg", "pages": [
		{"art": ["res://assets/illustrations/stories/tree_spring.svg", "res://assets/illustrations/stories/bird.svg"], "tap": 1, "sfx": "bubble"},
		{"art": ["res://assets/illustrations/stories/bird.svg", "res://assets/illustrations/stories/nest.svg"], "tap": 1, "sfx": "open"},
		{"art": ["res://assets/ui/sequences/egg_0.svg"], "tap": 0, "sfx": "sparkle"},
		{"art": ["res://assets/ui/sequences/egg_2.svg"], "tap": 0, "sfx": "boing"},
		{"art": ["res://assets/illustrations/stories/flowers.svg", "res://assets/illustrations/stories/butterfly.svg"], "tap": 1, "sfx": "whoosh"},
		{"art": ["res://assets/characters/foxie_celebrating.svg", "res://assets/illustrations/stories/bird.svg"], "tap": 1, "sfx": "confetti"}]},
]
const COVER_TINTS := [Color("fde2cf"), Color("dcefd4"), Color("f9d9e6"), Color("dde9f7"), Color("fbe6c4"), Color("e6f2d9")]
var book := -1
var page := 0
var tapped := false
var shelf := GridContainer.new()
var reader := UiKit.column(14)
var picture_row := UiKit.row(24)
var caption: Label
var dots: HBoxContainer
var back_button: ChildButton
var next_button: ChildButton
var pictures: Array[ChildButton] = []
var paused := false
var wiggle: Tween

func _ready() -> void:
	var column := UiKit.column(14)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("BOOKS_TITLE"))
	toolbar.add_child(UiKit.hint("BOOKS_HINT"))
	var speak := UiKit.compact_tool_button("VOICE_TEST", read_page, "speaker")
	speak.name = "RepeatPrompt"
	toolbar.add_child(speak)
	shelf.name = "BookShelf"
	shelf.columns = 3
	shelf.add_theme_constant_override("h_separation", 44)
	shelf.add_theme_constant_override("v_separation", 10)
	shelf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(shelf)
	for index: int in range(BOOKS.size()):
		var item := UiKit.column(8)
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		var cover := PictureCard.make(BOOKS[index].cover, 200, "Book_" + str(BOOKS[index].id), COVER_TINTS[index % COVER_TINTS.size()])
		cover.pressed.connect(open_book.bind(index))
		item.add_child(cover)
		var name_label := UiKit.label("BOOK_%s_TITLE" % BOOKS[index].id, 20, UiKit.GREEN)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_child(name_label)
		shelf.add_child(item)
	reader.name = "Reader"
	reader.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader.hide()
	column.add_child(reader)
	dots = PictureCard.star_row(6)
	reader.add_child(dots)
	var page_card := UiKit.card(Color("fffaf0"))
	page_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader.add_child(page_card)
	var page_column := UiKit.column(10)
	page_card.add_child(page_column)
	picture_row.alignment = BoxContainer.ALIGNMENT_CENTER
	picture_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_column.add_child(picture_row)
	caption = UiKit.label("", 28, UiKit.INK)
	caption.name = "PageText"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_column.add_child(caption)
	var turns := UiKit.row(16)
	turns.alignment = BoxContainer.ALIGNMENT_CENTER
	reader.add_child(turns)
	back_button = UiKit.tool_button("BACK", turn.bind(-1), "previous")
	back_button.name = "PageBack"
	turns.add_child(back_button)
	var shelf_button := UiKit.button("BOOKS_SHELF", close_book, UiKit.CREAM, "gallery")
	shelf_button.name = "BackToShelf"
	turns.add_child(shelf_button)
	next_button = UiKit.tool_button("NEXT", turn.bind(1), "next")
	next_button.name = "PageNext"
	turns.add_child(next_button)
	AudioManager.say("BOOKS_PICK")

func open_book(index: int) -> void:
	if paused:
		return
	book = index
	page = 0
	shelf.hide()
	reader.show()
	AudioManager.play_sfx("page")
	show_page()

func close_book() -> void:
	book = -1
	reader.hide()
	shelf.show()
	AudioManager.stop_voice()

func show_page() -> void:
	tapped = false
	var data: Dictionary = BOOKS[book].pages[page]
	for node: Node in picture_row.get_children():
		node.queue_free()
	pictures.clear()
	for index: int in range(data.art.size()):
		var card := PictureCard.make(data.art[index], 230 if data.art.size() < 3 else 190, "PagePicture_%d" % index, Color("fffaf0"))
		card.pressed.connect(tap_picture.bind(index))
		picture_row.add_child(card)
		pictures.append(card)
	PictureCard.fill_stars(dots, page + 1)
	caption.text = LocalizationManager.text(page_key())
	back_button.disabled = page == 0
	next_button.modulate = Color(1, 1, 1, 0.5)
	_wiggle(pictures[data.tap])
	read_page()

func page_key() -> String:
	return "BOOK_%s_%d" % [BOOKS[book].id, page + 1]

func read_page() -> void:
	if paused or book < 0:
		return
	AudioManager.say(page_key())

func _wiggle(node: Control) -> void:
	if wiggle != null:
		wiggle.kill()
	if SettingsManager.values.reduced_motion:
		return
	await get_tree().process_frame
	if not is_instance_valid(node):
		return
	node.pivot_offset = node.size * 0.5
	wiggle = create_tween().set_loops()
	wiggle.tween_property(node, "rotation", 0.05, 0.35).set_trans(Tween.TRANS_SINE)
	wiggle.tween_property(node, "rotation", -0.05, 0.35).set_trans(Tween.TRANS_SINE)

func tap_picture(index: int) -> void:
	if paused or book < 0:
		return
	var data: Dictionary = BOOKS[book].pages[page]
	if index != data.tap:
		PictureCard.pop(pictures[index])
		return
	if wiggle != null:
		wiggle.kill()
	pictures[index].rotation = 0
	PictureCard.pop(pictures[index])
	AudioManager.play_sfx(data.sfx)
	tapped = true
	next_button.modulate = Color.WHITE

func turn(direction: int) -> void:
	if paused or book < 0:
		return
	if direction > 0 and page == BOOKS[book].pages.size() - 1:
		finish()
		return
	page = clampi(page + direction, 0, BOOKS[book].pages.size() - 1)
	AudioManager.play_sfx("page")
	show_page()

func finish() -> void:
	AudioManager.say("BOOKS_END")
	ProgressManager.record_creation("fox_books")
	close_book()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused:
		return {}
	if book < 0:
		return {"from": shelf.get_child(0).get_global_rect().get_center()}
	var target: Control = next_button if tapped else pictures[BOOKS[book].pages[page].tap]
	return {"from": target.get_global_rect().get_center()}
