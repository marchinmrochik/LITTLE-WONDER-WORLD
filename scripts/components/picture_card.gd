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
# Round progress as a little garden: every right answer makes a seed bloom into a flower, and the
# last one opens a gift. It reads as a story ("my garden grows") instead of a row of grey stars.
const SEED := "res://assets/objects/world/seed.svg"
const BLOOMS := ["res://assets/objects/world/flower.svg", "res://assets/objects/coloring/flower.svg", "res://assets/illustrations/stories/flowers.svg"]
const GOAL := "res://assets/illustrations/stories/gift.svg"

static func star_row(count: int) -> HBoxContainer:
	var row := UiKit.row(8)
	row.name = "RoundStars"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for index: int in range(count):
		var slot := TextureRect.new()
		slot.name = "Star_%d" % index
		slot.custom_minimum_size = Vector2(46, 46) if index == count - 1 else Vector2(40, 40)
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.set_meta("bloom", BLOOMS[index % BLOOMS.size()] if index < count - 1 else GOAL)
		_show_slot(slot, false)
		row.add_child(slot)
	return row

static func _show_slot(slot: TextureRect, on: bool) -> void:
	slot.set_meta("on", on)
	slot.texture = UiKit.trimmed(str(slot.get_meta("bloom")) if on else SEED)
	slot.modulate = Color.WHITE if on else Color(1, 1, 1, 0.55)

static func fill_stars(row: HBoxContainer, won: int) -> void:
	for index: int in range(row.get_child_count()):
		var slot := row.get_child(index) as TextureRect
		if slot == null:
			continue
		var on := index < won
		var was: bool = slot.get_meta("on", false)
		_show_slot(slot, on)
		if on and not was and slot.is_inside_tree() and not SettingsManager.values.reduced_motion:
			slot.pivot_offset = slot.custom_minimum_size * 0.5
			slot.scale = Vector2.ONE * 0.3
			slot.create_tween().tween_property(slot, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
