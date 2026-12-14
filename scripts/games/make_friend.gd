extends Control
# Make a friend: choose an animal, a colour and something to wear. The new friend says hello
# and lives in the sticker album from then on.

const ANIMALS := ["cat", "dog", "rabbit", "bear", "lion", "elephant", "duck", "pig", "sheep", "horse", "cow", "chicken"]
const TINTS := [Color(1, 1, 1), Color(1, 0.82, 0.86), Color(0.82, 0.9, 1), Color(0.86, 1, 0.84), Color(1, 0.94, 0.72), Color(0.9, 0.84, 1)]
const WEAR := ["", "res://assets/objects/alphabet/hat.svg", "res://assets/ui/star.svg", "res://assets/objects/world/flower.svg", "res://assets/illustrations/stories/butterfly.svg"]
var animal := "cat"
var tint := 0
var wear := 0
var preview := Control.new()
var body := TextureRect.new()
var accessory := TextureRect.new()
var paused := false

func _ready() -> void:
	var friend: Dictionary = ProgressManager.document.get("friend", {})
	if friend.get("animal", "") in ANIMALS:
		animal = friend.animal
		tint = clampi(int(friend.get("tint", 0)), 0, TINTS.size() - 1)
		wear = clampi(int(friend.get("wear", 0)), 0, WEAR.size() - 1)
	var column := UiKit.column(12)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	toolbar.add_child(UiKit.title("FRIEND_TITLE"))
	toolbar.add_child(UiKit.hint("FRIEND_HINT"))
	var done := UiKit.button("FRIEND_DONE", finish, Color("ffe0a1"), "next")
	done.name = "FriendDone"
	toolbar.add_child(done)
	var middle := UiKit.row(24)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(middle)
	preview.name = "FriendPreview"
	preview.custom_minimum_size = Vector2(380, 360)
	preview.resized.connect(_layout)
	middle.add_child(preview)
	for node: TextureRect in [body, accessory]:
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.add_child(node)
	var pickers := UiKit.column(12)
	pickers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(pickers)
	var animals := GridContainer.new()
	animals.name = "AnimalPicker"
	animals.columns = 6
	animals.add_theme_constant_override("h_separation", 10)
	animals.add_theme_constant_override("v_separation", 10)
	pickers.add_child(animals)
	for id: String in ANIMALS:
		var card := PictureCard.make("res://assets/objects/animals/" + id + ".svg", 96, "Animal_" + id)
		card.pressed.connect(choose_animal.bind(id))
		animals.add_child(card)
	var colours := UiKit.row(10)
	colours.name = "ColourPicker"
	pickers.add_child(colours)
	for index: int in range(TINTS.size()):
		var swatch := ChildButton.new()
		swatch.name = "Colour_%d" % index
		swatch.custom_minimum_size = Vector2(80, 80)
		swatch.focus_mode = Control.FOCUS_NONE
		var style := UiKit.panel(TINTS[index].darkened(0.08), 40, 0)
		style.set_border_width_all(4)
		style.border_color = Color("fffdf7")
		for state: String in ["normal", "hover", "pressed"]:
			swatch.add_theme_stylebox_override(state, style)
		swatch.pressed.connect(choose_tint.bind(index))
		colours.add_child(swatch)
	var wearables := UiKit.row(10)
	wearables.name = "WearPicker"
	pickers.add_child(wearables)
	for index: int in range(WEAR.size()):
		var card := PictureCard.make(WEAR[index] if not WEAR[index].is_empty() else "res://assets/ui/clear.svg", 88, "Wear_%d" % index)
		card.pressed.connect(choose_wear.bind(index))
		wearables.add_child(card)
	_refresh()
	AudioManager.say("FRIEND_INTRO")

func _layout() -> void:
	var side := minf(preview.size.x, preview.size.y)
	body.size = Vector2.ONE * side * 0.86
	body.position = Vector2((preview.size.x - body.size.x) * 0.5, preview.size.y - body.size.y)
	accessory.size = Vector2.ONE * side * 0.32
	accessory.position = Vector2(preview.size.x * 0.5 - accessory.size.x * 0.5, body.position.y - accessory.size.y * 0.35)

func _refresh() -> void:
	body.texture = UiKit.trimmed("res://assets/objects/animals/" + animal + ".svg")
	body.modulate = TINTS[tint]
	accessory.visible = not WEAR[wear].is_empty()
	if accessory.visible:
		accessory.texture = UiKit.trimmed(WEAR[wear])
	_layout()
	PictureCard.pop(preview)

func choose_animal(id: String) -> void:
	if paused:
		return
	animal = id
	_refresh()
	AudioManager.say(Praise.animal_voice(id) if not Praise.animal_voice(id).is_empty() else "FRIEND_HINT")

func choose_tint(index: int) -> void:
	if paused:
		return
	tint = index
	AudioManager.play_sfx("bubble")
	_refresh()

func choose_wear(index: int) -> void:
	if paused:
		return
	wear = index
	AudioManager.play_sfx("pick")
	_refresh()

func finish() -> void:
	if paused:
		return
	ProgressManager.document["friend"] = {"animal": animal, "tint": tint, "wear": wear}
	ProgressManager.save()
	ProgressManager.record_creation("make_friend")
	AudioManager.play_sfx("confetti")
	AudioManager.say_sequence(["FRIEND_HELLO", Praise.animal_voice(animal)])

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	return {}
