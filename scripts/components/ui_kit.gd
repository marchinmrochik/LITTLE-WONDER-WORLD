class_name UiKit
extends RefCounted

const INK := Color("243b36")
const MUTED := Color("64796f")
const GREEN := Color("367b64")
const CREAM := Color("fff8ec")
const MINT := Color("d8eddf")
const CORAL := Color("ffd1ab")
const FONT = preload("res://assets/fonts/Nunito-Variable.ttf")

static func make_theme() -> Theme:
	var theme := Theme.new()
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0}
	theme.default_font = font
	theme.default_font_size = 23
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_stylebox("normal", "Button", panel(Color("fffdf7"), 24, 18))
	theme.set_stylebox("hover", "Button", panel(Color("f0f6e9"), 24, 18))
	theme.set_stylebox("pressed", "Button", panel(Color("d7e8ce"), 24, 18))
	theme.set_stylebox("disabled", "Button", panel(Color("eeeede"), 24, 18))
	theme.set_color("font_disabled_color", "Button", Color("829087"))
	var focus := panel(Color(0, 0, 0, 0), 24, 0)
	focus.set_border_width_all(3)
	focus.border_color = Color("b18336")
	theme.set_stylebox("focus", "Button", focus)
	theme.set_constant("h_separation", "Button", 14)
	theme.set_constant("icon_max_width", "Button", 34)
	theme.set_stylebox("slider", "HSlider", panel(Color("d9e3d8"), 6, 5))
	theme.set_stylebox("grabber_area", "HSlider", panel(GREEN, 6, 5))
	theme.set_stylebox("grabber_area_highlight", "HSlider", panel(GREEN, 6, 5))
	theme.set_icon("grabber", "HSlider", preload("res://assets/ui/slider_thumb.svg"))
	theme.set_icon("grabber_highlight", "HSlider", preload("res://assets/ui/slider_thumb.svg"))
	return theme

static func panel(color: Color, radius: int = 28, padding: int = 28) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

static func label(key: String, font_size: int = 24, color: Color = INK) -> Label:
	var result := Label.new()
	result.text = LocalizationManager.text(key)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

# Buttons a child presses: about 1.6 cm on a 2560x1600 tablet (design pixels at 1280x800).
const CHILD_TAP := 80
const CHILD_BUTTON_HEIGHT := 76

# Every activity names itself the same way: one size, one colour, at the start of its header row.
const TITLE_SIZE := 28
const HINT_SIZE := 20

static func title(key: String) -> Label:
	var result := label(key, TITLE_SIZE, GREEN)
	result.name = "ScreenTitle"
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return result

# The short instruction that sits between the title and the header buttons.
static func hint(key: String) -> Label:
	var result := label(key, HINT_SIZE, MUTED)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return result

static func paragraph(key: String, font_size: int = 21) -> Label:
	var result := label(key, font_size, MUTED)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result

static func button(key: String, action: Callable, color: Color = Color("fffdf7"), icon: String = "") -> ChildButton:
	var result := ChildButton.new()
	result.text = LocalizationManager.text(key)
	result.custom_minimum_size = Vector2(0, CHILD_BUTTON_HEIGHT)
	result.add_theme_stylebox_override("normal", raised(color))
	result.add_theme_stylebox_override("hover", raised(color.lightened(0.07)))
	result.add_theme_stylebox_override("pressed", panel(color.darkened(0.07), 22, 18))
	if not icon.is_empty():
		result.icon = load("res://assets/ui/" + icon + ".svg") as Texture2D
		result.expand_icon = false
	result.pressed.connect(action)
	return result

# Things to tap stand out from the pale background: a soft shadow under them, pressed flat.
static func raised(color: Color, radius: int = 22, padding: int = 18) -> StyleBoxFlat:
	var box := panel(color, radius, padding)
	box.shadow_color = Color(0.2, 0.32, 0.27, 0.2)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	box.border_width_bottom = 2
	box.border_color = color.darkened(0.12)
	return box

static func column(separation: int = 18) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result

static func tool_button(key: String, action: Callable, icon: String) -> ChildButton:
	var result := button("",action,MINT,icon)
	result.tooltip_text = LocalizationManager.text(key)
	result.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.custom_minimum_size = Vector2(CHILD_TAP + 8, CHILD_TAP)
	result.add_theme_constant_override("icon_max_width",44)
	return result

static func row(separation: int = 16) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result

static func spacer() -> Control:
	var result := Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result

static func card(color: Color = Color("fffdf7")) -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", panel(color))
	return result

static func compact_tool_button(key: String,action: Callable,icon: String) -> ChildButton:
	var button := tool_button(key,action,icon)
	button.custom_minimum_size=Vector2(CHILD_TAP,CHILD_TAP);button.add_theme_constant_override("icon_max_width",40)
	for state: String in ["normal","hover","pressed","disabled"]:button.add_theme_stylebox_override(state,panel(MINT if state=="normal" else MINT.lightened(.06) if state=="hover" else Color("e7ecdf") if state=="disabled" else MINT.darkened(.06),18,8))
	return button

static var _silhouette: Shader

# A clearly visible placeholder for "put the matching item here": a solid tinted
# silhouette of the picture instead of a faint, washed-out copy of it.
static func silhouette(node: CanvasItem, tint: Color = Color(0.36, 0.48, 0.43, 0.55)) -> void:
	if _silhouette == null:
		_silhouette = Shader.new()
		_silhouette.code = "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(0.36, 0.48, 0.43, 0.55);\nvoid fragment() {\n\tfloat a = texture(TEXTURE, UV).a;\n\tCOLOR = vec4(tint.rgb, tint.a * step(0.08, a));\n}\n"
	var material := ShaderMaterial.new()
	material.shader = _silhouette
	material.set_shader_parameter("tint", tint)
	node.material = material
	node.modulate = Color.WHITE

static func clear_silhouette(node: CanvasItem) -> void:
	node.material = null
	node.modulate = Color.WHITE

static var _trimmed: Dictionary = {}

# The picture cropped to its visible pixels, so it can fill a place exactly.
static func trimmed(path: String) -> Texture2D:
	if _trimmed.has(path):
		return _trimmed[path]
	var texture := load(path) as Texture2D
	var result: Texture2D = texture
	var image := texture.get_image() if texture != null else null
	if image != null:
		var used := image.get_used_rect()
		if used.has_area() and used.size != image.get_size():
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(used)
			result = atlas
	_trimmed[path] = result
	return result

static var _sharp: Dictionary = {}

# A picture that is drawn larger than its SVG size (for example the puzzle board) gets a
# DPITexture copy rendered at a larger base size, so it stays crisp on 2x screens. The SVG
# source travels inside the imported DPITexture, so this also works in exported builds.
static func sharp(path: String, base_scale: float) -> Texture2D:
	var key := "%s@%s" % [path, base_scale]
	if _sharp.has(key):
		return _sharp[key]
	var texture := load(path) as Texture2D
	var result: Texture2D = texture
	if texture is DPITexture and not is_equal_approx(base_scale, (texture as DPITexture).base_scale):
		result = DPITexture.create_from_string((texture as DPITexture).get_source(), base_scale)
	_sharp[key] = result
	return result
