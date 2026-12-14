extends Control
# "Put it in place": build, sort, order by size, continue a pattern and match colors.

const HINTS := {"build": "PLACE_HINT_BUILD", "sort": "PLACE_HINT_SORT", "size": "PLACE_HINT_SIZE", "pattern": "PLACE_HINT_PATTERN", "color": "PLACE_HINT_COLOR"}
const ZONE_TINTS := [Color("e3f1df"), Color("e2eef6"), Color("fbefd6")]

var model := PlaceRound.new()
var variant_id := ""
var stage := Control.new()
var drag := PointerDrag.new()
var title: Label
var hint: Label
var finish_actions: ActivityFinish
var slot_nodes: Array[Control] = []
var item_nodes: Array[TextureRect] = []
var item_points: Dictionary = {}
var active := -1
var selected := -1
var candidate := -1
var paused := false
var finished := false
var mistakes := 0
var motion: Tween

func _ready() -> void:
	var column := UiKit.column(6)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	title = UiKit.title("PLACE_TITLE")
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(title)
	hint = UiKit.paragraph("PLACE_HINT_BUILD", 21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(hint)
	var speak := UiKit.compact_tool_button("VOICE_TEST", repeat_hint, "speaker")
	speak.name = "RepeatHint"
	toolbar.add_child(speak)
	var shuffle := UiKit.compact_tool_button("MATERIAL_RANDOM", next_variant, "replay")
	shuffle.name = "ShuffleVariant"
	toolbar.add_child(shuffle)
	var choose := UiKit.button("MATERIAL_CHOOSE", open_catalog, UiKit.MINT, "gallery")
	choose.name = "ChooseVariant"
	toolbar.add_child(choose)
	stage.name = "PlaceStage"
	stage.custom_minimum_size = Vector2(520, 320)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	stage.draw.connect(draw_stage)
	stage.gui_input.connect(on_stage_input)
	stage.resized.connect(layout)
	column.add_child(stage)
	finish_actions = ActivityFinish.new(replay, next_variant)
	column.add_child(finish_actions)
	add_child(drag)
	drag.moved.connect(move_item)
	drag.released.connect(drop_item)
	drag.canceled.connect(cancel_drag)
	var first: Dictionary = WonderCatalog.PLACE[randi() % WonderCatalog.PLACE.size()]
	start_variant(first.id)

func start_variant(id: String, seed_value: int = -1) -> void:
	var value := WonderCatalog.entry(WonderCatalog.PLACE, id)
	if value.is_empty() or not model.begin(value, SkillLevels.capped(), seed_value):
		return
	variant_id = id
	drag.cancel()
	if motion != null:
		motion.kill()
	active = -1
	selected = -1
	candidate = -1
	finished = false
	mistakes = 0
	finish_actions.hide()
	title.text = LocalizationManager.text(value.title).trim_suffix(".")
	hint.text = LocalizationManager.text(HINTS[model.kind])
	for node: Node in slot_nodes + item_nodes:
		stage.remove_child(node)
		node.queue_free()
	slot_nodes.clear()
	item_nodes.clear()
	item_points.clear()
	for index: int in range(model.slots.size()):
		slot_nodes.append(make_slot(index))
	for entry: Dictionary in model.items:
		var picture := picture_node(entry.art, entry.get("flip", false), entry.get("fill", false))
		picture.name = "PlaceItem_%d" % entry.uid
		picture.z_index = 5
		stage.add_child(picture)
		item_nodes.append(picture)
		item_points[entry.uid] = entry.home
	layout()
	AudioManager.say(HINTS[model.kind])

func replay() -> void:
	start_variant(variant_id)

func next_variant() -> void:
	if paused:
		return
	var options: Array = []
	for value: Dictionary in WonderCatalog.PLACE:
		if value.id != variant_id:
			options.append(value.id)
	start_variant(options[randi() % options.size()])

func open_catalog() -> void:
	if paused:
		return
	var picker := MaterialPicker.show_for(self, WonderCatalog.picker_entries("place"), func(ids: Array) -> void:
		if ids.is_empty():
			next_variant()
		else:
			start_variant(str(ids[0]))
	, 1)
	if picker != null:
		picker.groups = WonderCatalog.PLACE_GROUPS

func repeat_hint() -> void:
	if not paused:
		AudioManager.say("PLACE_DONE" if finished else HINTS[model.kind])

func picture_node(path: String, flip := false, fill := false) -> TextureRect:
	var picture := TextureRect.new()
	# Parts that build a picture are cropped to their pixels and fill their place exactly.
	picture.texture = UiKit.trimmed(path) if fill else load(path)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE if fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.flip_h = flip
	return picture

func make_slot(index: int) -> Control:
	var slot: Dictionary = model.slots[index]
	var node: Control
	if slot.get("zone", false):
		node = UiKit.column(4)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art := picture_node(slot.art)
		art.custom_minimum_size.y = 96
		node.add_child(art)
		var caption := UiKit.label("", 24, UiKit.GREEN)
		caption.text = LocalizationManager.text(slot.word).trim_suffix(".")
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.add_child(caption)
	elif slot.get("shown", false):
		node = picture_node(slot.art, false, slot.get("fill", false))
	elif slot.get("hidden", false):
		node = Control.new()
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mark := UiKit.label("", 54, UiKit.GREEN)
		mark.text = "?"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		node.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		node = picture_node(slot.art, slot.get("flip", false), slot.get("fill", false))
		var tint: Color = slot.tint
		UiKit.silhouette(node, Color(tint, 0.85) if tint.a > 0 else Color(0.36, 0.48, 0.43, 0.42))
	node.name = "PlaceSlot_%d" % index
	node.z_index = slot.get("order", 0)
	stage.add_child(node)
	return node

func world_scale() -> float:
	return minf(stage.size.x / PlaceRound.WORLD.x, stage.size.y / PlaceRound.WORLD.y)

func world_origin() -> Vector2:
	return (stage.size - PlaceRound.WORLD * world_scale()) * 0.5

func to_world(point: Vector2) -> Vector2:
	return (point - world_origin()) / maxf(world_scale(), 0.001)

func to_stage(rect: Rect2) -> Rect2:
	return Rect2(world_origin() + rect.position * world_scale(), rect.size * world_scale())

func item_rect(uid: int) -> Rect2:
	var entry: Dictionary = model.items[uid]
	if entry.placed >= 0:
		return model.placed_rect(uid)
	var center: Vector2 = item_points[uid]
	return Rect2(center - entry.size * 0.5, entry.size)

func layout() -> void:
	if world_scale() <= 0:
		return
	for index: int in range(slot_nodes.size()):
		var rect := to_stage(model.slots[index].rect)
		if model.slots[index].get("zone", false):
			rect = Rect2(rect.position + Vector2(10, 10) * world_scale(), Vector2(rect.size.x - 20 * world_scale(), 150 * world_scale()))
		slot_nodes[index].position = rect.position
		slot_nodes[index].size = rect.size
	for uid: int in range(item_nodes.size()):
		var rect := to_stage(item_rect(uid))
		item_nodes[uid].position = rect.position
		item_nodes[uid].size = rect.size
	stage.queue_redraw()

func draw_stage() -> void:
	var zoom := world_scale()
	if zoom <= 0:
		return
	var tray := to_stage(Rect2(10, PlaceRound.TRAY_TOP - 6, PlaceRound.WORLD.x - 20, 166))
	var tray_box := UiKit.panel(Color(1, 0.99, 0.95, 0.78), int(26 * zoom), 0)
	stage.draw_style_box(tray_box, tray)
	var zone_count := 0
	for index: int in range(model.slots.size()):
		var slot: Dictionary = model.slots[index]
		var rect := to_stage(slot.rect)
		if slot.get("zone", false):
			var box := UiKit.panel(ZONE_TINTS[zone_count % ZONE_TINTS.size()], int(30 * zoom), 0)
			box.set_border_width_all(maxi(2, int(4 * zoom)))
			box.border_color = Color("f4cf58") if index == candidate else Color("b9cdb8")
			stage.draw_style_box(box, rect)
			zone_count += 1
		elif slot.get("hidden", false):
			var frame := UiKit.panel(Color(1, 1, 1, 0.75), int(18 * zoom), 0)
			frame.set_border_width_all(maxi(3, int(5 * zoom)))
			frame.border_color = Color("f4cf58") if index == candidate else Color("6c9a82")
			stage.draw_style_box(frame, rect)
		elif slot.get("shown", false) and model.kind == "pattern":
			stage.draw_style_box(UiKit.panel(Color(1, 1, 1, 0.55), int(18 * zoom), 0), rect)
		elif index == candidate:
			var glow := UiKit.panel(Color(1, 0.85, 0.35, 0.35), int(24 * zoom), 0)
			stage.draw_style_box(glow, rect.grow(8 * zoom))
	if selected >= 0 and selected < item_nodes.size():
		var ring := UiKit.panel(Color(0, 0, 0, 0), int(20 * zoom), 0)
		ring.set_border_width_all(maxi(3, int(5 * zoom)))
		ring.border_color = Color("f4cf58")
		stage.draw_style_box(ring, to_stage(item_rect(selected)).grow(6 * zoom))

func item_at(world: Vector2) -> int:
	for uid: int in range(model.items.size() - 1, -1, -1):
		if model.items[uid].placed < 0 and item_rect(uid).grow(12).has_point(world):
			return uid
	return -1

func accepts_input() -> bool:
	return not paused and not finished and world_scale() > 0

func on_stage_input(event: InputEvent) -> void:
	if not accepts_input() or active != -1:
		return
	var pointer := PointerDrag.NONE
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		pointer = event.index
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer = -1
	if pointer == PointerDrag.NONE:
		return
	var world := to_world(event.position)
	var uid := item_at(world)
	if uid >= 0:
		if drag.begin(pointer, stage.get_global_transform_with_canvas() * event.position):
			active = uid
			item_nodes[uid].z_index = 20
			AudioManager.play_sfx("pick")
			if not model.items[uid].word.is_empty():
				AudioManager.say(model.items[uid].word)
			stage.accept_event()
		return
	if selected >= 0:
		# Prefer the place that fits the picked picture; overlapping places (a window on a wall) stay unambiguous.
		var slot := model.target_for(selected, world)
		if slot < 0:
			slot = model.slot_at(world)
		if slot >= 0:
			try_place(selected, slot)
			stage.accept_event()
		return
	var zone := model.slot_at(world)
	if zone >= 0 and model.slots[zone].get("zone", false):
		AudioManager.say(model.slots[zone].word)

func move_item(point: Vector2) -> void:
	if active < 0:
		return
	var world := to_world(stage.get_global_transform_with_canvas().affine_inverse() * point)
	item_points[active] = world
	candidate = model.target_for(active, world)
	var rect := to_stage(item_rect(active))
	item_nodes[active].position = rect.position
	item_nodes[active].size = rect.size
	stage.queue_redraw()

func drop_item(point: Vector2, traveled: bool) -> void:
	if active < 0:
		return
	var uid := active
	var world := to_world(stage.get_global_transform_with_canvas().affine_inverse() * point)
	active = -1
	candidate = -1
	item_nodes[uid].z_index = 5
	if not traveled:
		selected = -1 if selected == uid else uid
		item_points[uid] = model.items[uid].home
		layout()
		return
	var slot := model.target_for(uid, world)
	if slot < 0:
		slot = model.slot_at(world)
	try_place(uid, slot)

func try_place(uid: int, slot: int) -> void:
	selected = -1
	var fits := slot >= 0 and model.place(uid, slot)
	if slot >= 0:
		ProgressManager.record_answer("place_game", "place", fits)
	if fits:
		AudioManager.play_sfx("correct")
		settle(uid)
		if model.complete():
			complete_round()
		return
	if slot >= 0:
		mistakes += 1
		hint.text = LocalizationManager.text("PLACE_TRY")
		AudioManager.play_sfx("try")
		if mistakes % 2 == 1:
			AudioManager.say(Praise.retry())
	return_home(uid)

func settle(uid: int) -> void:
	var node := item_nodes[uid]
	node.z_index = 6 + model.slots[model.items[uid].placed].get("order", 0)
	var rect := to_stage(item_rect(uid))
	if SettingsManager.values.reduced_motion:
		layout()
		return
	motion = create_tween().set_parallel(true)
	motion.tween_property(node, "position", rect.position, 0.16)
	motion.tween_property(node, "size", rect.size, 0.16)
	motion.chain().tween_callback(layout)

func return_home(uid: int) -> void:
	item_points[uid] = model.items[uid].home
	if SettingsManager.values.reduced_motion:
		layout()
		return
	var rect := to_stage(item_rect(uid))
	motion = create_tween().set_parallel(true)
	motion.tween_property(item_nodes[uid], "position", rect.position, 0.18)
	motion.tween_property(item_nodes[uid], "size", rect.size, 0.18)
	motion.chain().tween_callback(layout)

func cancel_drag() -> void:
	if active >= 0:
		var uid := active
		active = -1
		candidate = -1
		item_nodes[uid].z_index = 5
		return_home(uid)

func complete_round() -> void:
	finished = true
	hint.text = LocalizationManager.text("PLACE_DONE")
	finish_actions.show()
	ProgressManager.record_session_completed("place_game")
	AudioManager.say("PLACE_DONE")
	stage.queue_redraw()

func set_overlay_paused(value: bool) -> void:
	paused = value
	if value:
		drag.cancel()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		drag.cancel()

func get_idle_action() -> Dictionary:
	if not accepts_input():
		return {}
	for entry: Dictionary in model.items:
		if entry.placed < 0:
			var slot := model.first_open_slot_for(entry.uid)
			if slot >= 0:
				var from := stage.get_global_transform_with_canvas() * to_stage(item_rect(entry.uid)).get_center()
				var to := stage.get_global_transform_with_canvas() * to_stage(model.slots[slot].rect).get_center()
				return {"from": from, "to": to}
	return {}
