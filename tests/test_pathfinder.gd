extends SceneTree

const PathfinderScript = preload("res://scripts/grid/pathfinder.gd")
const HexBoardScript = preload("res://src/core/hex_board.gd")
const BoardOccupancyScript = preload("res://src/core/board_occupancy.gd")


func _initialize() -> void:
	var board: Variant = HexBoardScript.new(5, 5)
	var occupancy: Variant = BoardOccupancyScript.new()
	var pathfinder: Variant = PathfinderScript.new()
	assert(occupancy.register(1, Vector2i(1, 1)))
	assert(occupancy.register(2, Vector2i(2, 1)))
	assert(occupancy.register(3, Vector2i(2, 0)))
	var sides: Dictionary = {1: 0, 2: 0, 3: 1}
	var reachable: Array[Vector2i] = pathfinder.get_reachable_cells(
		board, occupancy, Vector2i(1, 1), 1, 0, 2, sides
	)
	assert(not reachable.has(Vector2i(2, 1)), "ally cell cannot be a destination")
	assert(not reachable.has(Vector2i(2, 0)), "enemy cells cannot be destinations")
	assert(reachable.has(Vector2i(3, 1)), "allies can be traversed")
	assert(not reachable.has(Vector2i(4, 4)), "cells beyond movement range are excluded")
	var corridor: Variant = HexBoardScript.new(3, 1)
	var corridor_occupancy: Variant = BoardOccupancyScript.new()
	assert(corridor_occupancy.register(10, Vector2i(0, 0)))
	assert(corridor_occupancy.register(11, Vector2i(1, 0)))
	var beyond_enemy: Array[Vector2i] = pathfinder.get_reachable_cells(
		corridor, corridor_occupancy, Vector2i.ZERO, 10, 0, 2, {10: 0, 11: 1}
	)
	assert(beyond_enemy.is_empty(), "enemy blocks propagation through a corridor")
	var edge_cells: Array[Vector2i] = pathfinder.get_reachable_cells(
		board, occupancy, Vector2i.ZERO, 1, 0, 1, sides
	)
	assert(edge_cells.all(func(cell: Vector2i) -> bool: return board.contains_cell(cell)))
	print("RPG-010 reachable-cell checks passed.")
	quit(0)
