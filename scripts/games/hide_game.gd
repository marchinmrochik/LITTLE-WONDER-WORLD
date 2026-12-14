extends Control
# "Where is it hiding?": watch, remember and find. Shell rounds swap covers; memory rounds ask for one animal.

enum Phase { SHOW, HIDING, FIND, REVEAL, DONE }
const WORLD := Vector2(1000, 560)

var model := HideRound.new()
var variant_id := ""
var phase := Phase.SHOW
var stage := Control.new()
var title: Label
var hint: Label
var target_picture: TextureRect
var stars: HBoxContainer
var finish_actions: ActivityFinish
var covers: Array[Button] = []
var pictures: Array[TextureRect] = []
var lifted: Array[bool] = []
var paused := false
var generation := 0
var motion: Tween

func _ready() -> void:
	var column := UiKit.column(6)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	title = UiKit.title("HIDE_TITLE")
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(title)
	hint = UiKit.paragraph("HIDE_WATCH", 21)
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
	var status := UiKit.row(18)
	status.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(status)
	target_picture = TextureRect.new()
	target_picture.name = "TargetPicture"
	target_picture.custom_minimum_size = Vector2(84, 70)
	target_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	target_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	status.add_child(target_picture)
	stars = UiKit.row(12)
	status.add_child(stars)
	for index: int in range(HideRound.FINDS):
		var star := TextureRect.new()
		star.name = "Star_%d" % index
		star.texture = preload("res://assets/ui/star.svg")
		star.custom_minimum_size = Vector2(40, 40)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stars.add_child(star)
	stage.name = "HideStage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(520, 300)
	stage.resized.connect(layout)
	column.add_child(stage)
	finish_actions = ActivityFinish.new(replay, next_variant)
	column.add_child(finish_actions)
	start_variant(WonderCatalog.HIDE[randi() % WonderCatalog.HIDE.size()].id)

func start_variant(id: String, seed_value: int = -1) -> void:
	var value := WonderCatalog.entry(WonderCatalog.HIDE, id)
	if value.is_empty() or not model.begin(value, SkillLevels.difficulty(), SettingsManager.values.reduced_motion, seed_value):
		return
	variant_id = id
	title.text = LocalizationManager.text(value.title).trim_suffix(".")
	finish_actions.hide()
	for star: Control in stars.get_children():
		star.modulate = Color(0.62, 0.66, 0.64, 0.7)
	begin_find()

func replay() -> void:
	start_variant(variant_id)

func next_variant() -> void:
	if paused:
		return
	var options: Array = []
	for value: Dictionary in WonderCatalog.HIDE:
		if value.id != variant_id:
			options.append(value.id)
	start_variant(options[randi() % options.size()])

func open_catalog() -> void:
	if paused:
		return
	var picker := MaterialPicker.show_for(self, WonderCatalog.picker_entries("hide"), func(ids: Array) -> void:
		if ids.is_empty():
			next_variant()
		else:
			start_variant(str(ids[0]))
	, 1)
	if picker != null:
		picker.groups = WonderCatalog.HIDE_GROUPS

func repeat_hint() -> void:
	if paused:
		return
	match phase:
		Phase.FIND: AudioManager.say(model.prompt_key())
		Phase.DONE: AudioManager.say("HIDE_DONE")
		_: AudioManager.say("HIDE_WATCH")

func begin_find() -> void:
	generation += 1
	if motion != null:
		motion.kill()
	for node: Node in covers + pictures:
		stage.remove_child(node)
		node.queue_free()
	covers.clear()
	pictures.clear()
	lifted.clear()
	for index: int in range(model.hidden.size()):
		var picture := TextureRect.new()
		picture.name = "Hidden_%d" % index
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not model.hidden[index].is_empty():
			picture.texture = load(WonderCatalog.item(model.hidden[index]).art)
		stage.add_child(picture)
		pictures.append(picture)
		var cover := Button.new()
		cover.name = "Cover_%d" % index
		cover.flat = true
		cover.focus_mode = Control.FOCUS_NONE
		cover.accessibility_name = LocalizationManager.text("HIDE_COVER")
		var art := TextureRect.new()
		art.texture = load(model.variant.cover)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cover.pressed.connect(pick.bind(index))
		stage.add_child(cover)
		covers.append(cover)
		lifted.append(true)
	var shown := WonderCatalog.item(model.target)
	target_picture.texture = load(shown.art)
	target_picture.visible = model.mode == "memory"
	phase = Phase.SHOW
	hint.text = LocalizationManager.text("HIDE_WATCH" if model.mode == "shell" else "HIDE_REMEMBER")
	layout()
	AudioManager.say("HIDE_WATCH" if model.mode == "shell" else "HIDE_REMEMBER")
	run_hiding(generation)

func show_seconds() -> float:
	var base: float = {"easy": 2.6, "normal": 2.1, "advanced": 1.7, "expert": 1.5}[SkillLevels.difficulty()]
	return base + (0.8 if model.mode == "memory" else 0.0)

func swap_seconds() -> float:
	return {"easy": 0.75, "normal": 0.6, "advanced": 0.45, "expert": 0.38}[SkillLevels.difficulty()]

func run_hiding(round_id: int) -> void:
	await wait(show_seconds(), round_id)
	if round_id != generation:
		return
	phase = Phase.HIDING
	for index: int in range(lifted.size()):
		lifted[index] = false
	await animate_layout(0.35, round_id)
	if round_id != generation:
		return
	for pair: Vector2i in model.swaps:
		model.apply_swap(pair)
		await animate_layout(swap_seconds(), round_id, pair)
		if round_id != generation:
			return
	phase = Phase.FIND
	hint.text = LocalizationManager.text("HIDE_FIND" if model.mode == "shell" else "HIDE_FIND_ANIMAL")
	target_picture.visible = true
	AudioManager.say(model.prompt_key())

# Waits in game time and keeps waiting while a grown-up overlay pauses the game.
func wait(seconds: float, round_id: int) -> void:
	var left := seconds
	while left > 0 and round_id == generation and is_inside_tree():
		await get_tree().process_frame
		if not paused:
			left -= get_process_delta_time()

func pick(cover: int) -> void:
	if paused or phase != Phase.FIND or lifted[cover]:
		return
	lifted[cover] = true
	pictures[cover].visible = true
	animate_layout(0.2, generation)
	var found := model.pick(cover)
	ProgressManager.record_answer("hide_game", model.mode, found)
	if found:
		phase = Phase.REVEAL
		AudioManager.play_sfx("correct")
		AudioManager.say("HIDE_FOUND")
		hint.text = LocalizationManager.text("HIDE_FOUND")
		var star := stars.get_child(model.found - 1) as Control
		star.modulate = Color.WHITE
		finish_find(generation)
	else:
		AudioManager.play_sfx("try")
		AudioManager.say("HIDE_TRY")
		hint.text = LocalizationManager.text("HIDE_TRY")
		close_again(cover, generation)

func close_again(cover: int, round_id: int) -> void:
	await wait(0.9, round_id)
	if round_id != generation or phase != Phase.FIND:
		return
	lifted[cover] = false
	animate_layout(0.2, round_id)

func finish_find(round_id: int) -> void:
	await wait(1.4, round_id)
	if round_id != generation:
		return
	if model.finished():
		phase = Phase.DONE
		hint.text = LocalizationManager.text("HIDE_DONE")
		AudioManager.say("HIDE_DONE")
		ProgressManager.record_session_completed("hide_game")
		finish_actions.show()
		return
	model.next_find(SkillLevels.difficulty(), SettingsManager.values.reduced_motion)
	begin_find()

func place_rect(place: int) -> Rect2:
	var count := model.hidden.size()
	var columns := count if count <= 4 else 3
	var rows := ceili(count / float(columns))
	var side := 190.0 if count <= 3 else 165.0 if count == 4 else 140.0
	var gap := 44.0
	var width := columns * side + (columns - 1) * gap
	var row := place / columns
	var col := place % columns
	var top := 300.0 - rows * (side + 40) * 0.5 + 60
	return Rect2((WORLD.x - width) * 0.5 + col * (side + gap), top + row * (side + 50), side, side)

func world_scale() -> float:
	return minf(stage.size.x / WORLD.x, stage.size.y / WORLD.y)

func to_stage(rect: Rect2) -> Rect2:
	var zoom := world_scale()
	var origin := (stage.size - WORLD * zoom) * 0.5
	return Rect2(origin + rect.position * zoom, rect.size * zoom)

func cover_rect(cover: int) -> Rect2:
	var rect := place_rect(model.place_of(cover))
	if lifted[cover]:
		rect.position.y -= rect.size.y * 0.62
	return rect

func picture_rect(cover: int) -> Rect2:
	var rect := place_rect(model.place_of(cover))
	return Rect2(rect.position + rect.size * Vector2(0.2, 0.3), rect.size * Vector2(0.6, 0.62))

func layout() -> void:
	if world_scale() <= 0:
		return
	for cover: int in range(covers.size()):
		var rect := to_stage(cover_rect(cover))
		covers[cover].position = rect.position
		covers[cover].size = rect.size
		var under := to_stage(picture_rect(cover))
		pictures[cover].position = under.position
		pictures[cover].size = under.size
		# Nothing peeks out from under a lowered cover.
		pictures[cover].visible = lifted[cover]

func animate_layout(seconds: float, round_id: int, pair := Vector2i(-1, -1)) -> void:
	if SettingsManager.values.reduced_motion or world_scale() <= 0:
		layout()
		return
	motion = create_tween().set_parallel(true)
	for cover: int in range(covers.size()):
		var rect := to_stage(cover_rect(cover))
		var under := to_stage(picture_rect(cover))
		var place := model.place_of(cover)
		if pair.x >= 0 and (place == pair.x or place == pair.y):
			# Swapping covers travel on arcs so the child can follow them.
			var start := covers[cover].position
			var lift := (-1.0 if place == pair.x else 1.0) * 60.0 * world_scale()
			motion.tween_method(func(t: float) -> void:
				if is_instance_valid(covers[cover]):
					covers[cover].position = start.lerp(rect.position, t) + Vector2(0, sin(t * PI) * lift)
			, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
		else:
			motion.tween_property(covers[cover], "position", rect.position, seconds)
		motion.tween_property(covers[cover], "size", rect.size, seconds)
		motion.tween_property(pictures[cover], "position", under.position, seconds)
		motion.tween_property(pictures[cover], "size", under.size, seconds)
	while is_instance_valid(motion) and motion.is_running() and round_id == generation:
		if paused:
			motion.pause()
		else:
			motion.play()
		await get_tree().process_frame
	if round_id == generation:
		layout()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or phase != Phase.FIND:
		return {}
	for cover: int in range(covers.size()):
		if not lifted[cover]:
			return {"from": covers[cover].get_global_rect().get_center()}
	return {}
