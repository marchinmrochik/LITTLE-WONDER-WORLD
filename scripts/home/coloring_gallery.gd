extends Control

var notice: Label

const NUMBER_BOOK := preload("res://scripts/games/number_coloring.gd")

func _ready() -> void:
	var layout := UiKit.column(12)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UiKit.label("BOOK_CHOOSE_PICTURE", 36, UiKit.GREEN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	notice = UiKit.label("", 19, UiKit.GREEN)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.hide()
	layout.add_child(notice)
	var scroll := TouchScroll.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	if GameManager.current_route == "number_coloring_gallery":
		grid.columns = 3
		var saved: Dictionary = ArtworkManager.load_number_coloring_draft().get("pages", {})
		for id: String in NUMBER_BOOK.PAGES:
			var entry: Dictionary = NUMBER_BOOK.PAGES[id]
			var regions: Array = entry.regions
			var state: Array = saved.get(id, [])
			var svg: String = entry.base
			for i: int in range(regions.size()):
				var item: Array = regions[i]
				var colored: bool = i < state.size() and state[i] == true
				var color: String = entry.colors[item[0] - 1] if colored else "#fffaf0"
				svg += '<path d="%s" fill="%s" stroke="#a48878" stroke-width="4"/>' % [item[2], color]
			var image := Image.new()
			image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="800" height="500">%s</svg>' % (svg + NUMBER_BOOK.DETAIL[id]))
			add_tile(grid, id, LocalizationManager.text(entry.title), image, open_number.bind(id))
		return
	var draft := ArtworkManager.load_color_draft()
	var old_pictures: Array[Dictionary] = []
	for entry: Dictionary in ColoringDocument.available_catalog():
		var document := ColoringDocument.new(entry.id)
		var state: Dictionary = draft.get("pages", {}).get(entry.id, {})
		var caption := LocalizationManager.object_name(entry)
		if entry.id in ["cat", "fish"] and document.restore(state) and not document.is_blank() and document.state().art_revision == 1:
			var old := document.render_image()
			document = ColoringDocument.new(entry.id)
			add_tile(grid, entry.id, caption, picture_preview(document), open_current.bind(entry.id, state, old))
			old_pictures.append({"id": entry.id, "caption": caption, "image": old})
		else:
			add_tile(grid, entry.id, caption, picture_preview(document), open_picture.bind(entry.id))

	for old: Dictionary in old_pictures:
		add_tile(grid, old.id + "_saved", LocalizationManager.text("BOOK_RESUME_PICTURE") % old.caption, old.image, open_picture.bind(old.id))

func picture_preview(document: ColoringDocument) -> Image:
	var bounds: Array = document.page.get("bounds", [0, 0, 1024, 640])
	return document.render_image().get_region(Rect2i(bounds[0], bounds[1], bounds[2], bounds[3]))

func open_current(id: String, old_state: Dictionary, old_image: Image) -> void:
	var archived := ArtworkManager.entries.any(func(entry: Dictionary) -> bool:
		var saved: Dictionary = entry.get("coloring", {})
		return saved.get("page") == id and int(saved.get("art_revision", 1)) == int(old_state.art_revision) and saved.get("colors") == old_state.colors
	)
	if not archived and ArtworkManager.save_artwork(old_image, old_state).is_empty():
		notice.text = LocalizationManager.text("DRAW_FULL" if ArtworkManager.last_error == ERR_OUT_OF_MEMORY else "SAVE_ERROR")
		notice.show()
		return
	var draft := ArtworkManager.load_color_draft()
	draft.pages[id] = ColoringDocument.new(id).state()
	if not ArtworkManager.save_color_draft(draft):
		notice.text = LocalizationManager.text("SAVE_ERROR")
		notice.show()
		return
	open_picture(id)

func add_tile(grid: GridContainer, id: String, caption: String, image: Image, action: Callable) -> void:
	var tile := UiKit.button("", action, Color("fff4db"))
	tile.name = "ColoringPicture_" + id
	tile.text = caption
	tile.icon = ImageTexture.create_from_image(image)
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.expand_icon = true
	tile.add_theme_constant_override("icon_max_width", 178)
	tile.custom_minimum_size = Vector2(145, 230)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(tile)

func open_number(id: String) -> void:
	GameManager.number_picture = id
	GameManager.start_game("number_coloring")

func open_picture(id: String) -> void:
	GameManager.coloring_picture = id
	GameManager.start_game("coloring")
