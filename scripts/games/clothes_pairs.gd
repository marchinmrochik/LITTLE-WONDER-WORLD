extends Control

const COLORS := ["#e88086", "#78bbcf", "#a596d8"]
const SHADE_COLORS := ["#ad526e", "#457eac", "#6956a0"]
const PATTERNS := [
	'<path d="M13 45L168 86M12 78L166 119M10 110L163 151" stroke="#ffdeaa" stroke-width="11"/>',
	'<g fill="#ebfbf6"><circle cx="58" cy="54" r="8"/><circle cx="88" cy="78" r="8"/><circle cx="57" cy="112" r="8"/><circle cx="111" cy="109" r="8"/><circle cx="124" cy="141" r="8"/></g>',
	'<path d="M16 102L46 83 72 110 100 83 129 110 163 88M16 135L46 116 72 143 100 116 129 143 163 121" fill="none" stroke="#f7e5fc" stroke-width="10" stroke-linejoin="round"/>',
]
const OUTLINES := {
	"scarves": "M36 57C35 35 55 26 89 26s55 11 55 31c0 15-10 28-25 33l18 61q3 10-7 13l-25 9q-9 3-12-7l-15-48-21 42q-5 9-13 5l-19-9q-8-4-4-13l28-58Q36 74 36 57Z",
	"boots": "M45 30h55q15 0 16 16l4 57q5 10 24 12 28 5 28 29v8q0 17-18 18H44q-16 0-16-17l4-105q0-18 13-18Z",
}
const DETAILS := {
	"scarves": '<path d="M40 50C65 65 109 70 139 49M49 85q30 18 70 5M32 141l22 12m44 5 29-10" fill="none" stroke="#61536a" stroke-width="4" stroke-linecap="round" opacity=".65"/><path d="m29 151-5 10m15-7-5 11m16-7-5 10m59-3 3 10m8-13 4 10m8-14 3 10" fill="none" stroke="#61536a" stroke-width="4" stroke-linecap="round"/>',
	"boots": '<path d="M29 144q65 11 142-1v17q0 10-17 10H44q-16 0-16-14Z" fill="#51455e"/><path d="M35 50q39 10 79-1M120 110q-13 8-14 34" fill="none" stroke="#61536a" stroke-width="5" stroke-linecap="round"/><path d="M43 69l-2 50m88 5q18 2 27 13" fill="none" stroke="#fff8ef" stroke-width="5" opacity=".65" stroke-linecap="round"/>',
}

# Pairs per level as [colour, pattern]: from two clearly different pairs on easy to five on
# expert, where some pairs share a colour and only the pattern tells them apart.
const LEVEL_PAIRS := {
	"easy": [[0, 0], [1, 1]],
	"normal": [[0, 0], [1, 1], [2, 2]],
	"advanced": [[0, 0], [1, 1], [2, 2], [0, 1]],
	"expert": [[0, 0], [1, 1], [2, 2], [0, 1], [1, 2]],
}
var combos: Array = []

var drag := PointerDrag.new()
var targets: Dictionary = {}
var shelves: Dictionary = {}
var sources: Dictionary = {}
var textures: Dictionary = {}
var matched: Dictionary = {}
var modes: Dictionary = {}
var hint: Label
var target_row: HBoxContainer
var source_row: HBoxContainer
var category := "scarves"
var active := ""
var selected := ""
var highlighted := ""
var ghost: TextureRect
var paused := false

var finish_actions: ActivityFinish

func _ready() -> void:
	var layout := UiKit.column(10)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(8)
	layout.add_child(toolbar)
	toolbar.add_child(UiKit.title("CLOTHES_TITLE"))
	hint = UiKit.hint("CLOTHES_HINT")
	toolbar.add_child(hint)
	for id: String in ["scarves", "boots"]:
		var button := UiKit.button("CLOTHES_" + id.to_upper(), select_category.bind(id), UiKit.CREAM)
		button.name = "ClothesMode_" + id
		button.toggle_mode = true
		var current := UiKit.panel(UiKit.MINT, 22, 16)
		button.add_theme_stylebox_override("pressed", current)
		button.add_theme_stylebox_override("hover_pressed", current)
		button.add_theme_color_override("font_pressed_color", UiKit.INK)
		button.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
		button.icon = mode_icon(id)
		button.add_theme_constant_override("icon_max_width", 40)
		modes[id] = button
		toolbar.add_child(button)
	var replay := UiKit.compact_tool_button("PET_MODE_REPLAY", reset_round, "replay")
	replay.name = "ReplayClothes"
	toolbar.add_child(replay)
	target_row = UiKit.row(12)
	target_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(target_row)
	source_row = UiKit.row(12)
	source_row.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(source_row)
	finish_actions = ActivityFinish.new(reset_round, func() -> void: advance_choice())
	layout.add_child(finish_actions)
	add_child(drag)
	drag.moved.connect(move_piece)
	drag.released.connect(drop_piece)
	drag.canceled.connect(cancel_piece)
	select_category(category)

func select_category(id: String) -> void:
	if paused:
		return
	category = id
	for key: String in modes:
		(modes[key] as Button).set_pressed_no_signal(key == category)
	reset_round()
	# Children who cannot read hear the switch and what to do.
	AudioManager.say_sequence(["CLOTHES_" + id.to_upper(), "CLOTHES_HINT"])

func reset_round() -> void:
	if paused:
		return
	drag.cancel()
	selected = ""
	matched.clear()
	finish_actions.hide()
	targets.clear()
	shelves.clear()
	sources.clear()
	textures.clear()
	for row: HBoxContainer in [target_row, source_row]:
		for child: Node in row.get_children():
			row.remove_child(child)
			child.queue_free()
	combos = LEVEL_PAIRS.get(SkillLevels.difficulty(), LEVEL_PAIRS.normal)
	var ids: Array[String] = []
	for index: int in range(combos.size()):
		ids.append(str(index))
	var target_order := ids.duplicate()
	target_order.shuffle()
	ids.shuffle()
	if ids == target_order:
		ids.push_back(ids.pop_front())
	for id: String in ids:
		textures[id] = make_art(int(id))
	for id: String in target_order:
		var target := UiKit.button("", place_selected.bind(id), Color("fff4dc"))
		target.name = "ClothesTarget_" + id
		target.accessibility_name = LocalizationManager.text("CLOTHES_TARGET") % (int(id) + 1)
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		target_row.add_child(target)
		targets[id] = target
		var pair := UiKit.row(4)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		target.add_child(pair)
		pair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pair.offset_left = 8
		pair.offset_right = -8
		var sample := picture(textures[id])
		pair.add_child(sample)
		var empty := picture(textures[id])
		UiKit.silhouette(empty)
		pair.add_child(empty)
		shelves[id] = empty
	for id: String in ids:
		var card := DragCard.new()
		card.name = "ClothesPiece_" + id
		card.item_id = id
		card.accessibility_name = LocalizationManager.text("CLOTHES_PIECE") % (int(id) + 1)
		card.focus_mode = Control.FOCUS_ALL
		card.custom_minimum_size = Vector2(172, 160) if combos.size() <= 4 else Vector2(150, 140)
		card.add_theme_stylebox_override("panel", UiKit.panel(UiKit.CREAM, 28, 10))
		source_row.add_child(card)
		card.add_child(picture(textures[id]))
		card.grabbed.connect(pick_piece)
		card.word_requested.connect(select_piece)
		sources[id] = card
	hint.text = LocalizationManager.text("CLOTHES_HINT")
	refresh_highlight()

# A small picture of a scarf or a boot for the switch buttons.
func mode_icon(id: String) -> Texture2D:
	var svg := ('<svg xmlns="http://www.w3.org/2000/svg" width="180" height="190"><path d="%s" fill="%s"/>'
		+ '<path d="%s" fill="none" stroke="#61536a" stroke-width="7" stroke-linejoin="round"/></svg>') % [OUTLINES[id], COLORS[0], OUTLINES[id]]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)

func make_art(index: int) -> Texture2D:
	var path: String = OUTLINES[category]
	var svg := (
		'<svg xmlns="http://www.w3.org/2000/svg" width="180" height="190">'
		+ '<defs><clipPath id="shape"><path d="%s"/></clipPath>'
		+ '<linearGradient id="fabric" x2="20%%" y2="100%%"><stop stop-color="%s"/>'
		+ '<stop offset="1" stop-color="%s"/></linearGradient></defs>'
		+ '<path d="%s" fill="url(#fabric)"/><g clip-path="url(#shape)">%s</g>'
		+ '<path d="%s" fill="none" stroke="#61536a" stroke-width="5" stroke-linejoin="round"/>%s</svg>'
	) % [path, COLORS[combos[index][0]], SHADE_COLORS[combos[index][0]], path, PATTERNS[combos[index][1]], path, DETAILS[category]]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)

func picture(texture: Texture2D) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view

func pick_piece(id: String, pointer: int, at: Vector2) -> void:
	if paused or matched.has(id) or not drag.begin(pointer, at):
		return
	active = id
	selected = ""
	ghost = picture(textures[id])
	ghost.size = Vector2(148, 148)
	ghost.z_index = 2
	add_child(ghost)
	sources[id].modulate.a = 0.35
	AudioManager.play_sfx("pick")
	move_piece(at)

func move_piece(at: Vector2) -> void:
	ghost.global_position = at - ghost.size * 0.5
	var hover := active if near_target(active, at) else ""
	if hover != highlighted:
		refresh_highlight(hover)

func drop_piece(at: Vector2, traveled: bool) -> void:
	var id := active
	cancel_piece()
	if not traveled:
		select_piece(id)
	elif near_target(id, at):
		place(id)
	else:
		AudioManager.play_sfx("try")
		hint.text = LocalizationManager.text("CLOTHES_RETRY")
		AudioManager.say("CLOTHES_RETRY")

func near_target(id: String, at: Vector2) -> bool:
	return targets.has(id) and targets[id].get_global_rect().grow(10).has_point(at)

func cancel_piece() -> void:
	if is_instance_valid(ghost):
		remove_child(ghost)
		ghost.queue_free()
		ghost = null
	if sources.has(active):
		sources[active].modulate.a = 1.0
	active = ""
	refresh_highlight()

func select_piece(id: String) -> void:
	if paused or matched.has(id):
		return
	selected = id
	for item: String in sources:
		if not matched.has(item):
			sources[item].modulate.a = 1.0 if item == id else 0.68
	hint.text = LocalizationManager.text("CLOTHES_TAP_TARGET")

func place_selected(id: String) -> void:
	if paused or selected.is_empty():
		return
	if selected == id:
		place(id)
	else:
		AudioManager.play_sfx("try")
		hint.text = LocalizationManager.text("CLOTHES_RETRY")
		AudioManager.say("CLOTHES_RETRY")

func place(id: String) -> void:
	matched[id] = true
	UiKit.clear_silhouette(shelves[id])
	sources[id].modulate.a = 0.0
	sources[id].mouse_filter = Control.MOUSE_FILTER_IGNORE
	sources[id].focus_mode = Control.FOCUS_NONE
	for item: String in sources:
		if not matched.has(item):
			sources[item].modulate.a = 1.0
	selected = ""
	refresh_highlight()
	hint.text = LocalizationManager.text("CLOTHES_DONE" if matched.size() == targets.size() else "CLOTHES_HINT")
	finish_actions.visible = matched.size() == targets.size()
	if matched.size() == targets.size():
		AudioManager.say("CLOTHES_DONE")
		ProgressManager.record_creation("clothes_pairs")
	AudioManager.play_sfx("correct")

func refresh_highlight(hover := "") -> void:
	highlighted = hover
	for id: String in targets:
		var color := Color("cff0c5") if matched.has(id) or id == hover else Color("fff4dc")
		var surface := UiKit.panel(color, 30, 0)
		targets[id].add_theme_stylebox_override("normal", surface)
		targets[id].add_theme_stylebox_override("hover", surface)

func get_idle_action() -> Dictionary:
	if paused or not active.is_empty():
		return {}
	if shelves.has(selected):
		return {"from": shelves[selected].get_global_rect().get_center()}
	for id: String in sources:
		if not matched.has(id):
			return {"from": sources[id].get_global_rect().get_center(), "to": shelves[id].get_global_rect().get_center()}
	return {}

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		drag.cancel()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_instance_valid(drag):
		drag.cancel()

func advance_choice() -> void:
	if category == "scarves":
		select_category("boots")
	else:
		GameManager.next_new_activity("clothes_pairs")
