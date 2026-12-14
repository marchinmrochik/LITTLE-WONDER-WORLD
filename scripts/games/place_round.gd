class_name PlaceRound
extends RefCounted
# Pure rules for "Put it in place". A round has slots (where things go) and tray items.
# Every slot accepts one item kind; zones (sorting) accept several items.

const TRAY_TOP := 440.0
const WORLD := Vector2(1000, 600)

var variant: Dictionary
var kind := ""
var slots: Array[Dictionary] = []
var items: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func begin(value: Dictionary, difficulty: String, seed_value: int = -1) -> bool:
	if value.is_empty():
		return false
	variant = value
	kind = value.kind
	slots.clear()
	items.clear()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	match kind:
		"build": _build()
		"sort": _sort(difficulty)
		"size": _size(difficulty)
		"pattern": _pattern(difficulty)
		"color": _color(difficulty)
	_layout_tray()
	return not items.is_empty()

func _slot(id: String, accepts: String, rect: Rect2, art: String, extra: Dictionary = {}) -> void:
	var slot := {"id": id, "accepts": accepts, "rect": rect, "art": art, "capacity": 1, "filled": [], "tint": Color(0, 0, 0, 0)}
	slot.merge(extra, true)
	slots.append(slot)

func _item(accepts: String, art: String, word: String, extra: Dictionary = {}) -> void:
	var entry := {"uid": items.size(), "kind": accepts, "art": art, "word": word, "placed": -1, "size": Vector2(118, 104), "tint": Color.WHITE}
	entry.merge(extra, true)
	items.append(entry)

func _build() -> void:
	for index: int in range(variant.parts.size()):
		var part: Array = variant.parts[index]
		var box: Array = part[2]
		_slot("part_%d" % index, part[0], Rect2(box[0], box[1], box[2], box[3]), part[1], {"order": index, "flip": part[0] == "ear" and box[0] > 500, "fill": true})
		# The tray copy keeps the exact shape of its place, scaled to fit the tray.
		var shape := Vector2(box[2], box[3])
		var fit := minf(1.0, minf(130.0 / shape.x, 104.0 / shape.y))
		_item(part[0], part[1], part[3], {"size": Vector2(maxf(shape.x * fit, 14.0), maxf(shape.y * fit, 14.0)), "flip": part[0] == "ear" and box[0] > 500, "fill": true})

func _sort(difficulty: String) -> void:
	var zones: Array = variant.zones
	var per_zone: int = {"easy": 2, "normal": 3, "advanced": 4}[difficulty]
	var used_zones: int = zones.size() if zones.size() <= 2 or difficulty == "advanced" else 2
	var width := (WORLD.x - 40.0) / used_zones
	for index: int in range(used_zones):
		var zone: Array = zones[index]
		var rect := Rect2(20 + index * width + 8, 12, width - 16, 412)
		_slot("zone_" + zone[0], zone[0], rect, zone[1], {"zone": true, "word": zone[2], "capacity": 99})
		var pool: Array = zone[3].duplicate()
		_shuffle(pool)
		var count := mini(per_zone if used_zones == 2 else 3, pool.size())
		for pick: int in range(count):
			var picture := WonderCatalog.item(pool[pick])
			_item(zone[0], picture.art, picture.word)

func _size(difficulty: String) -> void:
	var count: int = {"easy": 3, "normal": 4, "advanced": 5}[difficulty]
	var picture := WonderCatalog.item(variant.item)
	var smallest := 74.0
	var largest := 220.0 if count < 5 else 190.0
	var gap := 22.0
	var sizes: Array[float] = []
	for index: int in range(count):
		sizes.append(lerpf(smallest, largest, index / float(count - 1)))
	var total := gap * (count - 1)
	for value: float in sizes:
		total += value
	var x := (WORLD.x - total) * 0.5
	for index: int in range(count):
		var side: float = sizes[index]
		_slot("size_%d" % index, "size_%d" % index, Rect2(x, 400 - side, side, side), picture.art)
		x += side + gap
	var order := range(count)
	_shuffle(order)
	if order == range(count):
		order.reverse()
	for index: int in order:
		var side: float = sizes[index]
		var shown := lerpf(56.0, 112.0, index / float(count - 1))
		_item("size_%d" % index, picture.art, picture.word, {"size": Vector2(shown, shown), "scale_hint": side})

func _pattern(difficulty: String) -> void:
	var names: Array = variant.items.duplicate()
	var unit: Array
	var gaps := 1
	match difficulty:
		"easy": unit = [0, 1]
		"normal": unit = [0, 0, 1] if rng.randi_range(0, 1) == 0 else [0, 1, 1]
		_:
			unit = [0, 1, 2]
			gaps = 2
	var length := 7 if unit.size() == 2 else 8 if gaps == 1 else 9
	var cell := minf(108.0, (WORLD.x - 60.0) / length - 8.0)
	var start := (WORLD.x - length * (cell + 8.0)) * 0.5
	for index: int in range(length):
		var value: int = unit[index % unit.size()]
		var picture := WonderCatalog.item(names[value])
		var rect := Rect2(start + index * (cell + 8.0), 150, cell, cell)
		if index >= length - gaps:
			_slot("pattern_%d" % index, names[value], rect, picture.art, {"hidden": true})
		else:
			slots.append({"id": "shown_%d" % index, "accepts": "", "rect": rect, "art": picture.art, "capacity": 0, "filled": [], "shown": true, "tint": Color(0, 0, 0, 0)})
	var needed: Array = []
	for slot: Dictionary in slots:
		if slot.get("hidden", false):
			needed.append(slot.accepts)
	# The tray offers what fills the gaps plus pictures from the set that do not fit.
	var offers: Array = needed.duplicate()
	for name: String in names:
		if offers.size() >= 3:
			break
		if not needed.has(name):
			offers.append(name)
	_shuffle(offers)
	for name: String in offers:
		var picture := WonderCatalog.item(name)
		_item(name, picture.art, picture.word)

func _color(difficulty: String) -> void:
	if variant.id == "color_ice_cream":
		var art := "res://assets/ui/reference_games/"
		slots.append({"id": "cone", "accepts": "", "rect": Rect2(455, 262, 104, 140), "art": art + "cone.svg", "capacity": 0, "filled": [], "shown": true, "fill": true, "tint": Color(0, 0, 0, 0)})
		# Each place shows the real color of its scoop (pink, purple, mint), bottom to top.
		var tints := [Color("eea0ad"), Color("ad91d4"), Color("8cccb7")]
		var boxes := [Rect2(437, 198, 140, 109), Rect2(447, 128, 120, 94), Rect2(457, 66, 100, 78)]
		for index: int in range(3):
			_slot("scoop_%d" % index, "scoop_%d" % (index + 1), boxes[index], art + "scoop_%d.svg" % (index + 1), {"tint": tints[index], "fill": true, "order": index + 1})
		for index: int in [2, 0, 1]:
			_item("scoop_%d" % (index + 1), art + "scoop_%d.svg" % (index + 1), "", {"size": Vector2(118, 92), "fill": true})
		return
	var count: int = {"easy": 3, "normal": 4, "advanced": 6}[difficulty]
	var names: Array = WonderCatalog.BALL_COLORS.keys()
	_shuffle(names)
	names = names.slice(0, count)
	var side := 128.0 if count <= 4 else 112.0
	var gap := 30.0
	var start := (WORLD.x - count * side - (count - 1) * gap) * 0.5
	for index: int in range(count):
		var picture := WonderCatalog.item(names[index])
		_slot("color_" + names[index], names[index], Rect2(start + index * (side + gap), 150, side, side), picture.art, {"tint": WonderCatalog.BALL_COLORS[names[index]]})
	var order: Array = names.duplicate()
	_shuffle(order)
	for name: String in order:
		var picture := WonderCatalog.item(name)
		_item(name, picture.art, picture.word)

func _layout_tray() -> void:
	var count := items.size()
	if count == 0:
		return
	var width := 0.0
	for entry: Dictionary in items:
		width += entry.size.x
	var gap := clampf((WORLD.x - 40.0 - width) / maxf(1, count - 1), 6.0, 40.0)
	var scale := 1.0
	if width + gap * (count - 1) > WORLD.x - 40.0:
		scale = (WORLD.x - 40.0 - gap * (count - 1)) / width
	var x := (WORLD.x - (width * scale + gap * (count - 1))) * 0.5
	for entry: Dictionary in items:
		entry.size = entry.size * scale
		entry.home = Vector2(x + entry.size.x * 0.5, TRAY_TOP + 80.0)
		x += entry.size.x + gap

func _shuffle(values: Array) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var swap: Variant = values[index]
		values[index] = values[other]
		values[other] = swap

# Slot that would take this item when dropped at a world point, or -1.
func target_for(uid: int, point: Vector2) -> int:
	var entry: Dictionary = items[uid]
	var best := -1
	var distance := INF
	# A drop right on top of open places decides among them only: landing on a wrong place is a
	# mistake even when the right place overlaps it (stacked ice cream scoops, a window on a wall).
	var covering := false
	for index: int in range(slots.size()):
		var slot: Dictionary = slots[index]
		if slot.accepts.is_empty() or slot.filled.size() >= slot.capacity or not slot.rect.has_point(point):
			continue
		covering = true
		if slot.accepts == entry.kind:
			var gap: float = slot.rect.get_center().distance_to(point)
			if gap < distance:
				distance = gap
				best = index
	if covering:
		return best
	for index: int in range(slots.size()):
		var slot: Dictionary = slots[index]
		if slot.accepts.is_empty() or slot.filled.size() >= slot.capacity:
			continue
		var grown: Rect2 = slot.rect.grow(36 if not slot.get("zone", false) else 4)
		if not grown.has_point(point):
			continue
		var gap: float = slot.rect.get_center().distance_to(point)
		if slot.accepts == entry.kind and gap < distance:
			distance = gap
			best = index
	return best

# Any open slot under the point, whether or not it matches (for "try again" feedback).
func slot_at(point: Vector2) -> int:
	for index: int in range(slots.size()):
		var slot: Dictionary = slots[index]
		if not slot.accepts.is_empty() and slot.rect.grow(20).has_point(point):
			return index
	return -1

func place(uid: int, slot_index: int) -> bool:
	if uid < 0 or uid >= items.size() or slot_index < 0 or slot_index >= slots.size():
		return false
	var entry: Dictionary = items[uid]
	var slot: Dictionary = slots[slot_index]
	if entry.placed >= 0 or slot.accepts != entry.kind or slot.filled.size() >= slot.capacity:
		return false
	entry.placed = slot_index
	slot.filled.append(uid)
	return true

func first_open_slot_for(uid: int) -> int:
	for index: int in range(slots.size()):
		var slot: Dictionary = slots[index]
		if slot.accepts == items[uid].kind and slot.filled.size() < slot.capacity:
			return index
	return -1

func complete() -> bool:
	if kind == "pattern":
		for slot: Dictionary in slots:
			if slot.get("hidden", false) and slot.filled.is_empty():
				return false
		return true
	for entry: Dictionary in items:
		if entry.placed < 0:
			return false
	return true

# Where a placed item sits inside its slot (zones stack items in a grid under the zone picture).
func placed_rect(uid: int) -> Rect2:
	var entry: Dictionary = items[uid]
	var slot: Dictionary = slots[entry.placed]
	if not slot.get("zone", false):
		return slot.rect
	var order: int = slot.filled.find(uid)
	var columns := 3 if slot.rect.size.x > 300 else 2
	var cell := minf((slot.rect.size.x - 20) / columns, 92.0)
	var origin := Vector2(slot.rect.position.x + (slot.rect.size.x - cell * columns) * 0.5, slot.rect.position.y + 170)
	return Rect2(origin + Vector2(order % columns, order / columns) * cell, Vector2(cell - 6, cell - 6))
