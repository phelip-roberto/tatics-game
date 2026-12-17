extends SceneTree

const HEX_GRID_SCRIPT: GDScript = preload("res://src/entities/hex_grid.gd")
const HEX_BOARD_SCRIPT: GDScript = preload("res://src/core/hex_board.gd")
const HEX_SIZE: float = 28.0
const POSITION_TOLERANCE: float = 0.01

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var grid: Node2D = HEX_GRID_SCRIPT.new() as Node2D
	root.add_child(grid)
	await process_frame

	var board: RefCounted = HEX_BOARD_SCRIPT.new(12, 12)
	_check(board.get_neighbors(Vector2i(5, 5)).size() == 6, "interior cell has six neighbors")
	_check(board.get_neighbors(Vector2i.ZERO).size() == 3, "top-left corner filters outside neighbors")
	_check(board.get_neighbors(Vector2i(11, 11)).size() == 3, "bottom-right corner filters outside neighbors")

	for cell: Vector2i in board.get_cells():
		var neighbors: Array[Vector2i] = board.get_neighbors(cell)
		var unique_neighbors: Dictionary = {}
		for neighbor: Vector2i in neighbors:
			unique_neighbors[neighbor] = true
			_check(board.contains_cell(neighbor), "neighbor is inside board")
			_check(board.get_neighbors(neighbor).has(cell), "neighbor relation is symmetric")
			_check(grid.hex_distance(cell, neighbor) == 1, "neighbor has hex distance one")
		_check(unique_neighbors.size() == neighbors.size(), "neighbors are unique")

	for cell: Vector2i in [Vector2i.ZERO, Vector2i(5, 5), Vector2i(11, 11)]:
		var expected_global: Vector2 = grid.to_global(grid.cell_to_local(cell))
		_check(
			grid.global_position_to_cell(expected_global) == cell,
			"global cell center converts back to the same cell"
		)

	var horizontal_neighbor: Vector2i = Vector2i(6, 5)
	var first_center: Vector2 = grid.cell_to_local(Vector2i(5, 5))
	var second_center: Vector2 = grid.cell_to_local(horizontal_neighbor)
	var expected_neighbor_distance: float = HEX_SIZE * sqrt(3.0)
	_check(
		absf(first_center.distance_to(second_center) - expected_neighbor_distance) <= POSITION_TOLERANCE,
		"neighbor centers have one hex-edge distance"
	)

	grid.queue_free()
	await process_frame
	_finish()


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	_failures += 1
	push_error("FAIL: " + description)


func _finish() -> void:
	if _failures > 0:
		push_error("Grid geometry checks failed: %d" % _failures)
		quit(1)
		return
	print("All grid geometry checks passed.")
	quit(0)
