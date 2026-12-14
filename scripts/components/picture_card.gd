class_name PictureCard
extends RefCounted
# A large picture a child taps: a soft card with the drawing filling it.

static func make(art: String, side: float, node_name: String, tint: Color = Color("fffdf7")) -> ChildButton:
	var button := ChildButton.new()
	button.name = node_name
	button.custom_minimum_size = Vector2.ONE * side
	# Cards stay square inside rows that stretch to fill the screen.
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var fill := tint.darkened(0.06) if state == "pressed" else tint.lightened(0.04) if state == "hover" else tint
		var style := UiKit.panel(fill, 30, 14)
		style.shadow_color = Color(0.2, 0.32, 0.27, 0.18)
		style.shadow_size = 5
		style.shadow_offset = Vector2(0, 3)
		button.add_theme_stylebox_override(state, style)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = UiKit.trimmed(art)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side_name: String in ["offset_left", "offset_top"]:
		picture.set(side_name, side * 0.12)
	for side_name: String in ["offset_right", "offset_bottom"]:
		picture.set(side_name, -side * 0.12)
	return button

static func shake(node: Control) -> void:
	if SettingsManager.values.reduced_motion or not node.is_inside_tree():
		return
	var start := node.position.x
	var motion := node.create_tween()
	for offset: float in [-12.0, 10.0, -6.0, 0.0]:
		motion.tween_property(node, "position:x", start + offset, 0.06)

static func pop(node: Control) -> void:
	if SettingsManager.values.reduced_motion or not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	var motion := node.create_tween()
	motion.tween_property(node, "scale", Vector2.ONE * 1.1, 0.12)
	motion.tween_property(node, "scale", Vector2.ONE, 0.2)

# A row of stars that fill as rounds are won.
static func star_row(count: int) -> HBoxContainer:
	var row := UiKit.row(10)
	row.name = "RoundStars"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for index: int in range(count):
		var star := TextureRect.new()
		star.name = "Star_%d" % index
		star.texture = UiKit.trimmed("res://assets/ui/star.svg")
		star.custom_minimum_size = Vector2(38, 38)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.modulate = Color(1, 1, 1, 0.25)
		row.add_child(star)
	return row

static func fill_stars(row: HBoxContainer, won: int) -> void:
	for index: int in range(row.get_child_count()):
		(row.get_child(index) as CanvasItem).modulate = Color(1, 1, 1, 1.0 if index < won else 0.25)
