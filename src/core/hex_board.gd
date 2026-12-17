extends RefCounted
class_name HexBoard

const DEFAULT_WIDTH: int = 12
const DEFAULT_HEIGHT: int = 12

# Cells use offset coordinates: x is the column and y is the row. The board is
# flat-top with odd columns shifted down, matching HexGrid.cell_to_local().
const EVEN_COLUMN_NEIGHBOR_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, 1)
]
const ODD_COLUMN_NEIGHBOR_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)
]

var width: int
var height: int


func _init(board_width: int = DEFAULT_WIDTH, board_height: int = DEFAULT_HEIGHT) -> void:
	width = maxi(0, board_width)
	height = maxi(0, board_height)


func contains_cell(cell: Vector2i) -> bool:
	return (
		cell.x >= 0
		and cell.x < width
		and cell.y >= 0
		and cell.y < height
	)


func get_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in range(height):
		for column in range(width):
			cells.append(Vector2i(column, row))
	return cells


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	if not contains_cell(cell):
		return neighbors
	var offsets: Array[Vector2i] = (
		ODD_COLUMN_NEIGHBOR_OFFSETS
		if cell.x % 2 != 0
		else EVEN_COLUMN_NEIGHBOR_OFFSETS
	)
	for offset: Vector2i in offsets:
		var candidate: Vector2i = cell + offset
		if contains_cell(candidate):
			neighbors.append(candidate)
	return neighbors
