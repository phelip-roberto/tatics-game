extends RefCounted
class_name Pathfinder

const HexBoardScript = preload("res://src/core/hex_board.gd")
const BoardOccupancyScript = preload("res://src/core/board_occupancy.gd")


func get_reachable_cells(
	board: Variant,
	occupancy: Variant,
	start: Vector2i,
	unit_id: int,
	unit_side: int,
	max_movement: int,
	unit_sides: Dictionary
) -> Array[Vector2i]:
	var reachable: Array[Vector2i] = []
	if max_movement <= 0 or not board.contains_cell(start):
		return reachable

	var distances: Dictionary[Vector2i, int] = {start: 0}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		var current_distance: int = distances[current]
		if current_distance >= max_movement:
			continue
		for neighbor: Vector2i in _get_neighbors(board, current):
			if distances.has(neighbor) or _is_blocked(neighbor, occupancy, unit_id, unit_side, unit_sides):
				continue
			distances[neighbor] = current_distance + 1
			frontier.push_back(neighbor)
			if occupancy.get_occupant(neighbor) == null:
				reachable.append(neighbor)
	return reachable


func _get_neighbors(board: Variant, cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for neighbor: Vector2i in board.get_neighbors(cell):
		result.append(neighbor)
	return result


func _is_blocked(
	cell: Vector2i,
	occupancy: Variant,
	unit_id: int,
	unit_side: int,
	unit_sides: Dictionary
) -> bool:
	var occupant: Variant = occupancy.get_occupant(cell)
	if occupant == null or int(occupant) == unit_id:
		return false
	return int(unit_sides.get(int(occupant), -1)) != unit_side
