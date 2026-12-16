extends RefCounted
class_name HexBoard

const DEFAULT_WIDTH: int = 12
const DEFAULT_HEIGHT: int = 12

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
