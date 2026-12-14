extends Control
# "Pixel pictures": paint by number or copy a sample, from a catalog of pictures in three sizes.

var model := GridRound.new()
var variant_id := ""
var mode := "number"
var selected := 1
var title: Label
var hint: Label
var board: GridContainer
var sample: GridContainer
var palette_row: HBoxContainer
var board_holder: CenterContainer
var cells: Array[Button] = []
var swatches: Dictionary = {}
var mode_buttons: Dictionary = {}
var finish_actions: ActivityFinish
var paused := false
var finished := false
var mistakes := 0

func _ready() -> void:
	var column := UiKit.column(8)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := UiKit.row(10)
	column.add_child(toolbar)
	title = UiKit.title("GRID_TITLE")
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(title)
	hint = UiKit.paragraph("GRID_HINT_NUMBER", 21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(hint)
	for option: String in ["number", "copy"]:
		var button := UiKit.button("GRID_MODE_" + option.to_upper(), choose_mode.bind(option), UiKit.CREAM)
		button.name = "Mode_" + option
		button.add_theme_font_size_override("font_size", 20)
		toolbar.add_child(button)
		mode_buttons[option] = button
	var speak := UiKit.compact_tool_button("VOICE_TEST", repeat_hint, "speaker")
	speak.name = "RepeatHint"
	toolbar.add_child(speak)
	var choose := UiKit.button("MATERIAL_CHOOSE", open_catalog, UiKit.MINT, "gallery")
	choose.name = "ChooseVariant"
	toolbar.add_child(choose)
	board_holder = CenterContainer.new()
	board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(board_holder)
	var pair := UiKit.row(40)
	board_holder.add_child(pair)
	sample = GridContainer.new()
	sample.name = "Sample"
	pair.add_child(sample)
	board = GridContainer.new()
	board.name = "Board"
	pair.add_child(board)
	palette_row = UiKit.row(12)
	palette_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(palette_row)
	finish_actions = ActivityFinish.new(replay, next_variant)
	column.add_child(finish_actions)
	board_holder.resized.connect(fit_cells)
	start_variant(pick_for_level(), "number")

func pick_for_level() -> String:
	var options: Array = []
	for value: Dictionary in WonderCatalog.GRIDS:
		if WonderCatalog.grid_level(value) == SkillLevels.capped() and value.id != variant_id:
			options.append(value.id)
	return options[randi() % options.size()]

func start_variant(id: String, chosen_mode: String = "") -> void:
	var value := WonderCatalog.entry(WonderCatalog.GRIDS, id)
	var next_mode := mode if chosen_mode.is_empty() else chosen_mode
	if value.is_empty() or not model.begin(value, next_mode):
		return
	variant_id = id
	mode = next_mode
	finished = false
	mistakes = 0
	finish_actions.hide()
	title.text = LocalizationManager.text(value.title).trim_suffix(".")
	hint.text = LocalizationManager.text("GRID_HINT_" + mode.to_upper())
	for option: String in mode_buttons:
		mode_buttons[option].add_theme_stylebox_override("normal", UiKit.panel(UiKit.MINT if option == mode else UiKit.CREAM, 22, 16))
	for child: Node in board.get_children() + sample.get_children() + palette_row.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	cells.clear()
	swatches.clear()
	board.columns = model.size
	sample.columns = model.size
	sample.visible = mode == "copy"
	for index: int in range(model.goal.size()):
		var dot := ColorRect.new()
		dot.color = WonderCatalog.PIXEL_COLORS[model.goal[index]]
		sample.add_child(dot)
		var cell := Button.new()
		cell.name = "Pixel_%d" % index
		cell.focus_mode = Control.FOCUS_NONE
		cell.add_theme_font_size_override("font_size", 24)
		cell.add_theme_color_override("font_color", UiKit.INK)
		cell.add_theme_color_override("font_disabled_color", UiKit.INK)
		cell.pressed.connect(paint.bind(index))
		board.add_child(cell)
		cells.append(cell)
		refresh_cell(index)
	for color: int in model.palette:
		var swatch := UiKit.button("", choose_color.bind(color), WonderCatalog.PIXEL_COLORS[color])
		swatch.name = "Color_%d" % color
		swatch.custom_minimum_size = Vector2(92, 62)
		swatch.text = str(model.number_of(color)) if mode == "number" else ""
		swatch.add_theme_font_size_override("font_size", 26)
		palette_row.add_child(swatch)
		swatches[color] = swatch
	if mode == "copy":
		var eraser := UiKit.compact_tool_button("DRAW_ERASER", choose_color.bind(0), "eraser")
		eraser.name = "Color_0"
		eraser.custom_minimum_size = Vector2(74, 62)
		palette_row.add_child(eraser)
		swatches[0] = eraser
	choose_color(model.palette[0])
	fit_cells.call_deferred()
	AudioManager.say("GRID_HINT_" + mode.to_upper())

func choose_mode(option: String) -> void:
	if paused or option == mode:
		return
	start_variant(variant_id, option)

func replay() -> void:
	start_variant(variant_id)

func next_variant() -> void:
	if paused:
		return
	start_variant(pick_for_level())

func open_catalog() -> void:
	if paused:
		return
	var picker := MaterialPicker.show_for(self, WonderCatalog.picker_entries("grid"), func(ids: Array) -> void:
		if ids.is_empty():
			next_variant()
		else:
			start_variant(str(ids[0]))
	, 1)
	if picker != null:
		picker.groups = WonderCatalog.GRID_GROUPS

func repeat_hint() -> void:
	if not paused:
		AudioManager.say("GRID_DONE" if finished else "GRID_HINT_" + mode.to_upper())

func fit_cells() -> void:
	if not is_instance_valid(board_holder) or model.size == 0:
		return
	var room := board_holder.size
	var boards := 2.0 if mode == "copy" else 1.0
	var side := floorf(minf((room.y - 10) / model.size, (room.x - 60) / (model.size * (boards + (0.55 if boards > 1 else 0.0)))) - 6)
	side = clampf(side, 30, 76)
	board.add_theme_constant_override("h_separation", 6)
	board.add_theme_constant_override("v_separation", 6)
	sample.add_theme_constant_override("h_separation", 3)
	sample.add_theme_constant_override("v_separation", 3)
	for cell: Button in cells:
		cell.custom_minimum_size = Vector2(side, side)
	for dot: Node in sample.get_children():
		(dot as Control).custom_minimum_size = Vector2(side, side) * 0.55

func refresh_cell(index: int) -> void:
	var cell := cells[index]
	var value := model.cells[index]
	var goal := model.goal[index]
	var color: Color = WonderCatalog.PIXEL_COLORS[value] if value > 0 else Color("fffdf5")
	if mode == "number" and goal == 0:
		color = Color("eef1ea")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := UiKit.panel(color.lightened(0.06) if state == "hover" and value == 0 else color, 10, 0)
		box.set_border_width_all(2)
		box.border_color = Color("c9d4c8")
		cell.add_theme_stylebox_override(state, box)
	cell.text = str(model.number_of(goal)) if mode == "number" and goal > 0 and value != goal else ""
	cell.disabled = mode == "number" and (goal == 0 or value == goal)

func choose_color(color: int) -> void:
	if paused or finished:
		return
	selected = color
	for value: int in swatches:
		var swatch: Button = swatches[value]
		var fill: Color = UiKit.MINT if value == 0 else WonderCatalog.PIXEL_COLORS[value]
		var box := UiKit.panel(fill, 18, 0)
		if value == selected:
			box.set_border_width_all(5)
			box.border_color = UiKit.INK
		swatch.add_theme_stylebox_override("normal", box)
		swatch.add_theme_stylebox_override("hover", box)

func paint(index: int) -> void:
	if paused or finished:
		return
	if model.is_wrong_number(index, selected):
		mistakes += 1
		AudioManager.play_sfx("try")
		hint.text = LocalizationManager.text("GRID_TRY")
		if mistakes % 3 == 1:
			AudioManager.say("GRID_TRY")
		return
	if not model.paint(index, selected):
		return
	AudioManager.play_sfx("bubble")
	refresh_cell(index)
	hint.text = LocalizationManager.text("GRID_HINT_" + mode.to_upper())
	if model.complete():
		finished = true
		hint.text = LocalizationManager.text("GRID_DONE")
		AudioManager.play_sfx("correct")
		AudioManager.say("GRID_DONE")
		ProgressManager.record_session_completed("grid_game")
		finish_actions.show()

func set_overlay_paused(value: bool) -> void:
	paused = value

func get_idle_action() -> Dictionary:
	if paused or finished or cells.is_empty():
		return {}
	var index := model.next_cell(selected)
	if index < 0:
		return {}
	var needed := model.goal[index]
	if needed != selected and swatches.has(needed):
		return {"from": (swatches[needed] as Control).get_global_rect().get_center()}
	return {"from": cells[index].get_global_rect().get_center()}
