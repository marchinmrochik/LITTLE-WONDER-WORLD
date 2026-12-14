class_name SeasonLayer
extends Control
# A light touch of the real season over the meadow: snowflakes in winter, petals in spring,
# fireflies in summer, leaves in autumn. Slow, few and behind everything a child taps.

const COUNT := 14
var season := ""
var flakes: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

static func season_for_month(month: int) -> String:
	if month in [12, 1, 2]:
		return "winter"
	if month in [3, 4, 5]:
		return "spring"
	if month in [6, 7, 8]:
		return "summer"
	return "autumn"

func _ready() -> void:
	name = "SeasonLayer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.seed = 11
	season = season_for_month(int(Time.get_date_dict_from_system().month))
	for index: int in range(COUNT):
		flakes.append({"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(0.012, 0.03), "size": rng.randf_range(5, 11), "phase": rng.randf() * TAU})

func _process(delta: float) -> void:
	if SettingsManager.values.reduced_motion or not is_visible_in_tree():
		return
	for flake: Dictionary in flakes:
		flake.y += flake.speed * delta * (0.4 if season == "summer" else 1.0)
		flake.phase += delta * 0.8
		if flake.y > 1.05:
			flake.y = -0.05
			flake.x = rng.randf()
	queue_redraw()

func _draw() -> void:
	for flake: Dictionary in flakes:
		var at := Vector2((flake.x + sin(flake.phase) * 0.015) * size.x, flake.y * size.y)
		match season:
			"winter":
				draw_circle(at, flake.size * 0.5, Color(1, 1, 1, 0.75))
			"spring":
				draw_circle(at, flake.size * 0.55, Color("f6c3d4", 0.7))
				draw_circle(at + Vector2(flake.size * 0.4, 0), flake.size * 0.4, Color("f9d9e6", 0.7))
			"summer":
				draw_circle(at, flake.size * 0.9, Color("fff3a8", 0.18 + 0.15 * sin(flake.phase * 2.0)))
				draw_circle(at, flake.size * 0.3, Color("fff3a8", 0.6))
			_:
				var leaf := PackedVector2Array([at + Vector2(0, -flake.size), at + Vector2(flake.size * 0.6, 0), at + Vector2(0, flake.size), at + Vector2(-flake.size * 0.6, 0)])
				draw_colored_polygon(leaf, Color("e3a35a", 0.7))
