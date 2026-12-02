class_name TopdownLayouts
extends RefCounted
## Floor plans for the existing lessons and their shared objectives.

const COLS := 32
const ROWS := 13


static func apply(id: String, level: Dictionary) -> void:
	var cells: Array = []
	for y in ROWS:
		var row: Array[String] = []
		for x in COLS:
			row.append("#" if x == 0 or x == COLS - 1 or y == 0 or y == ROWS - 1 else ".")
		cells.append(row)

	match id:
		"l1":
			_fill(cells, Rect2i(0, 0, 2, 13), "#")
			_fill(cells, Rect2i(30, 0, 2, 13), "#")
			_fill(cells, Rect2i(0, 0, 32, 3), "#")
			_fill(cells, Rect2i(14, 5, 4, 2), "Z")
			_place(cells, {Vector2i(11, 9): "P", Vector2i(15, 9): "b"})
			_fill(cells,Rect2i(27,12,3,1),".") # south doorway; furniture scene supplies precise jamb collision
		"l2":
			_ledge(level, 22, 43.0)
			_fill(cells, Rect2i(5, 3, 12, 1), "#")
			_fill(cells, Rect2i(5, 9, 12, 1), "#")
			_place(cells, {Vector2i(5, 6): "P", Vector2i(13, 6): "c", Vector2i(27, 6): "E"})
		"l3":
			_fill(cells, Rect2i(11, 3, 10, 3), "Z")
			_place(cells, {Vector2i(16, 10): "P", Vector2i(7, 4): "b", Vector2i(10, 8): "b",
				Vector2i(16, 7): "b", Vector2i(22, 8): "b", Vector2i(25, 4): "b"})
		"l4":
			_partition(cells, 22, 5, 3, "G")
			_fill(cells, Rect2i(10, 6, 2, 1), "_")
			_place(cells, {Vector2i(5, 7): "P", Vector2i(8, 6): "b", Vector2i(28, 6): "E"})
		"l5":
			_partition(cells, 17, 6, 1, "C")
			_fill(cells, Rect2i(9, 3, 5, 1), "#")
			_fill(cells, Rect2i(9, 9, 5, 1), "#")
			_place(cells, {Vector2i(5, 6): "P", Vector2i(26, 6): "E"})
		"l6":
			_place(cells, {Vector2i(4, 6): "P", Vector2i(8, 3): "b", Vector2i(11, 6): "s",
				Vector2i(11, 9): "w", Vector2i(25, 3): "T", Vector2i(25, 6): "X", Vector2i(25, 9): "T"})
		"d1", "d2", "d3":
			_arena(cells, id)
		"l7":
			_partition(cells, 17, 6, 1, "W")
			_partition(cells, 23, 6, 1, "I")
			_place(cells, {Vector2i(5, 7): "P", Vector2i(7, 9): "b", Vector2i(9, 4): "b",
				Vector2i(11, 6): "L", Vector2i(28, 6): "E"})
		"l8":
			_fill(cells, Rect2i(12, 1, 6, 11), "~")
			_place(cells, {Vector2i(7, 6): "P", Vector2i(9, 5): "c", Vector2i(10, 8): "c",
				Vector2i(6, 9): "b", Vector2i(26, 6): "E"})
		"l9":
			_partition(cells, 23, 5, 3, "G")
			_place(cells, {Vector2i(6, 7): "P", Vector2i(9, 9): "b", Vector2i(11, 6): "c",
				Vector2i(16, 6): "R", Vector2i(28, 6): "E"})
		"l10":
			_fill(cells, Rect2i(2, 4, 6, 5), "Z")
			_fill(cells, Rect2i(24, 4, 6, 5), "Y")
			_place(cells, {Vector2i(16, 10): "P", Vector2i(11, 4): "o", Vector2i(14, 6): "o",
				Vector2i(19, 8): "o", Vector2i(13, 8): "w", Vector2i(17, 4): "w",
				Vector2i(20, 5): "s", Vector2i(21, 9): "w"})
		"l11":
			_ledge(level, 22, 51.0)
			_place(cells, {Vector2i(6, 7): "P", Vector2i(20, 8): "c", Vector2i(14, 9): "o",
				Vector2i(23, 6): "M", Vector2i(28, 6): "E"})
		"l12":
			_fill(cells, Rect2i(12, 1, 5, 11), "~")
			_partition(cells, 23, 6, 1, "1")
			_place(cells, {Vector2i(6, 6): "P", Vector2i(8, 8): "b", Vector2i(28, 6): "E"})
		"lab":
			_place(cells, {Vector2i(6, 7): "P", Vector2i(26, 7): "H", Vector2i(9, 4): "c",
				Vector2i(12, 4): "b", Vector2i(15, 4): "w", Vector2i(18, 4): "s", Vector2i(21, 4): "C",
				Vector2i(9, 9): "k", Vector2i(12, 9): "q", Vector2i(15, 9): "o", Vector2i(18, 9): "L",
				Vector2i(21, 9): "F"})

	var rows: Array[String] = []
	# Course continuation uses a real south cutaway doorway. Objective positions,
	# walls, gates, ledges and all spell targets inside the lesson remain unchanged.
	_fill(cells,Rect2i(27,12,3,1),".")
	for row in cells:
		rows.append("".join(row))
	level["rows"] = rows


static func _fill(cells: Array, rect: Rect2i, mark: String) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells[y][x] = mark


static func _place(cells: Array, items: Dictionary) -> void:
	for cell: Vector2i in items:
		cells[cell.y][cell.x] = items[cell]


static func _partition(cells: Array, x: int, start: int, extent: int, mark: String) -> void:
	_fill(cells, Rect2i(x, 1, 1, ROWS - 2), "#")
	_fill(cells, Rect2i(x, start, 1, extent), mark)


static func _ledge(level: Dictionary, x: int, height: float) -> void:
	level["ledge"] = {"column": x, "height": height}


static func _arena(cells: Array, id: String) -> void:
	_fill(cells, Rect2i(10, 3, 2, 2), "#")
	_fill(cells, Rect2i(20, 8, 2, 2), "#")
	_place(cells, {Vector2i(5, 7): "P", Vector2i(26, 6): "H", Vector2i(8, 6): "s",
		Vector2i(12, 8): "c", Vector2i(15, 6): "b", Vector2i(17, 7): "s",
		Vector2i(21, 5): "b", Vector2i(24, 8): "c"})
	if id == "d2":
		_place(cells, {Vector2i(9, 8): "q", Vector2i(14, 5): "L", Vector2i(22, 6): "w",
			Vector2i(24, 7): "b", Vector2i(19, 4): "L"})
	elif id == "d3":
		_place(cells, {Vector2i(9, 8): "o", Vector2i(14, 5): "o", Vector2i(22, 6): "o",
			Vector2i(19, 4): "o", Vector2i(24, 4): "s"})
