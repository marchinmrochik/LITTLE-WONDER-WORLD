class_name GridRound
extends RefCounted
# Pure rules for "Pixel pictures". number: paint each numbered square with its color.
# copy: rebuild the sample picture; any square can take any color, the eraser clears it.

var variant: Dictionary
var mode := "number"
var size := 0
var goal: Array[int] = []
var cells: Array[int] = []
var palette: Array[int] = []

func begin(value: Dictionary, chosen_mode: String) -> bool:
	if value.is_empty() or chosen_mode not in ["number", "copy"]:
		return false
	variant = value
	mode = chosen_mode
	size = value.rows.size()
	goal.clear()
	cells.clear()
	palette.clear()
	for row: String in value.rows:
		for digit: String in row:
			var color := int(digit)
			goal.append(color)
			cells.append(0)
			if color > 0 and not palette.has(color):
				palette.append(color)
	palette.sort()
	return true

func paint(index: int, color: int) -> bool:
	if index < 0 or index >= cells.size():
		return false
	if mode == "number":
		if goal[index] == 0 or color != goal[index] or cells[index] == color:
			return false
		cells[index] = color
		return true
	if cells[index] == color:
		return false
	cells[index] = color
	return true

func is_wrong_number(index: int, color: int) -> bool:
	return mode == "number" and goal[index] > 0 and cells[index] != goal[index] and color != goal[index]

# Children see the picture's colors numbered 1, 2, 3... whatever the palette index is.
func number_of(color: int) -> int:
	return palette.find(color) + 1

func complete() -> bool:
	return cells == goal

# Next square that still differs from the picture, preferring the selected color.
func next_cell(color: int) -> int:
	var fallback := -1
	for index: int in range(cells.size()):
		if cells[index] != goal[index]:
			if goal[index] == color:
				return index
			if fallback < 0:
				fallback = index
	return fallback
