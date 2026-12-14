extends Control

const SIZE := Vector2(800, 500)
const PAGES := {
	"garden": {
		"title": "NUMBER_GARDEN",
		"colors": ["#f69b4f", "#85c867", "#f8d65f"],
		"base": '<rect width="800" height="500" fill="#fff3d9"/><path d="M0 370Q148 253 323 393Q537 309 800 360V500H0Z" fill="#e3eec5"/><path d="M0 416Q196 366 385 438T800 402V500H0Z" fill="#cce3ac"/><ellipse cx="398" cy="451" rx="124" ry="19" fill="#91b77e" opacity=".26"/><path d="M90 385q14-35 29-45m-14 38q-5-20-20-29m595 42q18-43 34-47m-16 36q-9-19-24-24" fill="none" stroke="#a2c293" stroke-width="6" stroke-linecap="round"/><path d="M111 145c-29 0-31-32-4-37 11-28 50-30 61-3 23-8 44 4 44 22 0 11-8 18-24 18Z" fill="#fff9ec"/>',
		"regions": [
			[1, Vector2(397, 312), "M330 249C343 224 397 218 439 229C482 241 492 259 477 292C459 331 421 402 385 443C372 458 356 457 353 435C349 397 338 354 324 304C317 278 321 263 330 249Z"],
			[2, Vector2(354, 193), "M395 229C350 232 317 218 305 184C300 172 305 159 318 158C348 155 385 177 399 213C401 220 401 225 395 229Z"],
			[2, Vector2(449, 179), "M407 224C403 181 429 150 474 139C486 136 493 144 492 155C489 192 455 224 420 234C412 237 407 232 407 224Z"],
			[3, Vector2(665, 144), "M665 92 A52 52 0 1 0 665 196 A52 52 0 1 0 665 92Z"],
		]
	},
	"boat": {
		"title": "NUMBER_BOAT",
		"colors": ["#f9917d", "#67bed8", "#f8d65f"],
		"base": '<rect width="800" height="500" fill="#eef7eb"/><path d="M0 367Q100 312 200 367T400 367T600 367T800 367V500H0Z" fill="#ade5e8"/><path d="M0 407Q100 353 200 407T400 407T600 407T800 407V500H0Z" fill="#8ed1db"/><path d="M400 95V322" stroke="#8b7255" stroke-width="9" stroke-linecap="round"/><path d="M81 145c-22 0-23-28-2-32 12-24 38-23 51-2 24-9 40 5 34 22-4 9-15 12-26 12Z" fill="#fffaf0"/><path d="M86 423q29-8 58 0m516-21q32-9 62 0m-580 45q27-7 51 0" fill="none" stroke="#e6faf5" stroke-width="5" stroke-linecap="round"/>',
		"regions": [
			[1, Vector2(401, 354), "M245 321C324 331 468 331 554 315C572 312 581 322 571 339C551 374 520 396 479 402C424 410 347 408 307 396C271 386 245 365 232 340C226 327 231 319 245 321Z"],
			[2, Vector2(345, 233), "M376 127C383 114 392 117 392 131C389 181 387 238 390 284C391 294 384 300 373 300C327 298 283 293 252 282C241 278 247 270 255 263C302 222 347 178 376 127Z"],
			[3, Vector2(452, 228), "M411 149C411 137 420 135 430 142C477 175 523 226 547 276C552 288 546 298 532 298C486 294 448 297 425 303C414 306 408 298 410 287C418 238 417 190 411 149Z"],
			[3, Vector2(660, 117), "M660 68 A49 49 0 1 0 660 166 A49 49 0 1 0 660 68Z"],
		]
	},
	"butterfly": {
		"title": "NUMBER_BUTTERFLY",
		"colors": ["#f38fb1", "#a799dd", "#f8d65f"],
		"base": '<rect width="800" height="500" fill="#f1f7df"/><path d="M0 422 Q180 372 400 422T800 412V500H0Z" fill="#d4e8b1"/><path d="M392 218Q367 160 344 154M408 218Q433 160 456 154" fill="none" stroke="#876677" stroke-width="5" stroke-linecap="round"/><circle cx="344" cy="154" r="7" fill="#a58199"/><circle cx="456" cy="154" r="7" fill="#a58199"/><path d="M83 444q11-25 25-31m-4 20q12-14 19-11m559 14q6-19 22-25m-8 23q16-13 24-9" fill="none" stroke="#a7c885" stroke-width="5" stroke-linecap="round"/>',
		"regions": [
			[1, Vector2(275, 201), "M389 259C350 279 283 272 237 242C198 216 181 177 194 144C209 106 246 92 279 107C310 121 324 143 338 159C367 192 384 227 389 259Z"],
			[1, Vector2(525, 201), "M411 259C450 279 517 272 563 242C602 216 619 177 606 144C591 106 554 92 521 107C490 121 476 143 462 159C433 192 416 227 411 259Z"],
			[2, Vector2(312, 334), "M384 273C271 238 235 303 263 362 297 415 368 363 384 273Z"],
			[2, Vector2(488, 334), "M416 273C529 238 565 303 537 362 503 415 432 363 416 273Z"],
			[3, Vector2(400, 274), "M400 202C363 202 369 350 400 358 431 350 437 202 400 202Z"],
		]
	}
}

var page_id := "garden"
var pages: Dictionary = {}
var canvas: ColoringCanvas
var feedback: Label
var palette: VBoxContainer
var page_buttons: Dictionary = {}
var masks: Array[Image] = []
var marks: Array[Label] = []
var filled: Array = []
var selected := 1
var reward: TextureRect
const REWARDS := {
	"garden": preload("res://assets/objects/animals/rabbit.svg"),
	"boat": preload("res://assets/objects/animals/duck.svg"),
	"butterfly": preload("res://assets/illustrations/stories/bee.svg"),
}
const DETAIL := {
	"garden": '<g fill="none" stroke="#b87a53" stroke-opacity=".58" stroke-width="5" stroke-linecap="round"><path d="M342 284q18 8 37 5m42 46q15-1 24-7m-84 45q14 6 28 3m-58-194q27 12 46 32m75-39q-16 12-23 30"/></g>',
	"boat": '<g fill="none" stroke="#8d6261" stroke-opacity=".38" stroke-width="5" stroke-linecap="round"><path d="M270 351q110 22 247-4M368 167q-24 44-48 66m131-62q37 32 55 63"/></g>',
	"butterfly": '<g fill="none" stroke="#946981" stroke-opacity=".42" stroke-width="5" stroke-linecap="round"><path d="M224 149q23-23 52-8m300 8q-23-23-52-8m-226 213q18 14 35 7m169-7q-18 14-35 7M389 241q11 10 22 0"/></g><circle cx="389" cy="226" r="3" fill="#755265"/><circle cx="411" cy="226" r="3" fill="#755265"/>',
}

var finish_actions: ActivityFinish

func _ready() -> void:
	var saved := ArtworkManager.load_number_coloring_draft()
	pages = saved.get("pages", {})
	var last: String = GameManager.number_picture if not GameManager.number_picture.is_empty() else saved.get("last_page", page_id)
	GameManager.number_picture = ""
	if PAGES.has(last):
		page_id = last
	var layout := UiKit.column(6)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tabs := UiKit.row(8)
	layout.add_child(tabs)
	tabs.add_child(UiKit.title("WONDER_PAINT"))
	tabs.add_child(UiKit.spacer())
	for id: String in PAGES:
		var button := UiKit.button(PAGES[id].title, select_page.bind(id), UiKit.CREAM)
		button.name = "NumberPage_" + id
		button.toggle_mode = true
		button.custom_minimum_size.y = 52
		button.add_theme_font_size_override("font_size", 21)
		for style: String in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(style, UiKit.panel(UiKit.MINT if style.ends_with("pressed") else UiKit.CREAM, 18, 10))
		page_buttons[id] = button
		tabs.add_child(button)
	var body := UiKit.row(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(body)
	canvas = ColoringCanvas.new()
	canvas.name = "NumberCanvas"
	canvas.source_bounds = Rect2(Vector2.ZERO, SIZE)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.region_pressed.connect(paint_at)
	canvas.resized.connect(position_marks)
	body.add_child(canvas)
	reward = TextureRect.new()
	reward.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(reward)
	var center := CenterContainer.new()
	body.add_child(center)
	palette = UiKit.column(10)
	center.add_child(palette)
	feedback = UiKit.label("", 21, UiKit.GREEN)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(feedback)
	finish_actions = ActivityFinish.new(reset_page, func() -> void: advance_choice())
	layout.add_child(finish_actions)
	select_page(page_id, true)

func select_page(id: String, save_selection := true) -> void:
	page_id = id
	var page: Dictionary = PAGES[id]
	var regions: Array = page.regions
	filled = []
	filled.resize(regions.size())
	filled.fill(false)
	var previous: Array = pages.get(id, [])
	if previous.size() == filled.size():
		filled = previous.duplicate()
	masks.clear()
	for region: Array in regions:
		masks.append(render_svg('<path d="%s" fill="white"/>' % region[2]))
	for child: Node in palette.get_children():
		palette.remove_child(child)
		child.queue_free()
	for i: int in range(page.colors.size()):
		var paint := Color(page.colors[i])
		var button := UiKit.button("", choose_color.bind(i + 1), paint)
		button.text = str(i + 1)
		button.name = "Paint_%d" % (i + 1)
		button.custom_minimum_size = Vector2(64, 64)
		button.toggle_mode = true
		var chosen := UiKit.panel(paint, 20, 8)
		chosen.set_border_width_all(4)
		chosen.border_color = UiKit.INK
		button.add_theme_stylebox_override("pressed", chosen)
		button.add_theme_stylebox_override("hover_pressed", chosen)
		button.add_theme_color_override("font_pressed_color", UiKit.INK)
		button.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
		palette.add_child(button)
	var reset := UiKit.compact_tool_button("PET_MODE_REPLAY", reset_page, "replay")
	reset.name = "ResetNumberPaint"
	palette.add_child(reset)
	for key: String in page_buttons:
		page_buttons[key].set_pressed_no_signal(key == page_id)
	finish_actions.visible = not filled.has(false)
	choose_color(1)
	if save_selection:
		save_state()

func choose_color(value: int) -> void:
	selected = value
	for i: int in range(palette.get_child_count() - 1):
		(palette.get_child(i) as Button).set_pressed_no_signal(i + 1 == selected)
	feedback.text = LocalizationManager.text("WONDER_DONE" if not filled.has(false) else "NUMBER_HINT")
	render_picture()

func reset_page() -> void:
	filled.fill(false)
	finish_actions.visible = not filled.has(false)
	choose_color(1)
	save_state()

func save_state() -> void:
	pages[page_id] = filled.duplicate()
	if not ArtworkManager.save_number_coloring_draft({"version": 1, "last_page": page_id, "pages": pages}):
		feedback.text = LocalizationManager.text("SAVE_ERROR")

func paint_at(point: Vector2) -> void:
	var pixel := Vector2i(point)
	if not Rect2i(Vector2i.ZERO, Vector2i(SIZE)).has_point(pixel):
		return
	var regions: Array = PAGES[page_id].regions
	for i: int in range(regions.size() - 1, -1, -1):
		if masks[i].get_pixelv(pixel).a < 0.5:
			continue
		if filled[i]:
			return
		var number: int = regions[i][0]
		if number != selected:
			feedback.text = LocalizationManager.text("WONDER_PICK") % number
			return
		filled[i] = true
		finish_actions.visible = not filled.has(false)
		if not filled.has(false):
			ProgressManager.record_creation("number_coloring")
		var next_color := number
		var matching_left := false
		for index: int in range(regions.size()):
			if not filled[index] and regions[index][0] == number:
				matching_left = true
				break
		if not matching_left:
			for index: int in range(regions.size()):
				if not filled[index]:
					next_color = regions[index][0]
					break
		choose_color(next_color)
		AudioManager.play_sfx("correct")
		save_state()
		return

func render_svg(content: String) -> Image:
	var image := Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="800" height="500" viewBox="0 0 800 500">%s</svg>' % content)
	return image

func render_picture() -> void:
	var page: Dictionary = PAGES[page_id]
	var defs := "<defs>"
	for i: int in range(page.colors.size()):
		var paint := Color(page.colors[i])
		defs += '<linearGradient id="paint%d" x2=".8" y2="1"><stop stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient>' % [i, paint.lightened(0.24).to_html(false), paint.darkened(0.07).to_html(false)]
	var svg: String = defs + "</defs>" + page.base
	for i: int in range(page.regions.size()):
		var region: Array = page.regions[i]
		var active: bool = region[0] == selected and not filled[i]
		var paint := Color(page.colors[region[0] - 1])
		var color := 'url(#paint%d)' % (region[0] - 1) if filled[i] else '#' + paint.lightened(0.72).to_html(false) if active else "#fffaf0"
		var stroke := "#" + paint.darkened(0.31).to_html(false) if active else "#a48878"
		svg += '<path d="%s" fill="%s" stroke="%s" stroke-width="%d" stroke-linejoin="round" stroke-linecap="round"/>' % [region[2], color, stroke, 5 if active else 4]
	svg += DETAIL[page_id]
	canvas.set_image(render_svg(svg))
	reward.texture = REWARDS[page_id]
	reward.visible = not filled.has(false)
	for mark: Label in marks:
		canvas.remove_child(mark)
		mark.queue_free()
	marks.clear()
	for i: int in range(page.regions.size()):
		var mark := UiKit.label(str(page.regions[i][0]), 24)
		mark.custom_minimum_size = Vector2(38, 38)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.add_theme_stylebox_override("normal", UiKit.panel(Color("fff9ed"), 19, 0))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.visible = not filled[i]
		canvas.add_child(mark)
		marks.append(mark)
	position_marks()

func position_marks() -> void:
	var rect := canvas.image_rect()
	reward.size = Vector2.ONE * (rect.size.y * 0.24)
	reward.position = rect.position + rect.size * Vector2(0.064, 0.67)
	var regions: Array = PAGES[page_id].regions
	for i: int in range(marks.size()):
		marks[i].position = rect.position + (regions[i][1] as Vector2) * (rect.size / SIZE) - marks[i].size * 0.5

func get_idle_action() -> Dictionary:
	for index: int in range(marks.size()):
		if not filled[index] and PAGES[page_id].regions[index][0] == selected:
			return {"from": marks[index].get_global_rect().get_center()}
	return {}

func set_overlay_paused(value: bool) -> void:
	canvas.set_paused(value)

func _notification(what: int) -> void:
	if is_instance_valid(canvas) and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		canvas.pointer_owner = -2

func advance_choice() -> void:
	var ids := PAGES.keys()
	var index := ids.find(page_id) + 1
	if index < ids.size():
		select_page(ids[index])
	else:
		var app: Variant = get_tree().get_first_node_in_group("app_root")
		if app != null and GameManager.current_route == "wonder_preview":
			GameManager.navigate("clothes_pairs")
		else:
			GameManager.next_new_activity("number_coloring")
