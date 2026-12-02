extends SceneTree

const HexGridScript = preload("res://src/entities/hex_grid.gd")
const ActionValidatorScript = preload("res://src/core/action_validator.gd")
const HexBoardScript = preload("res://src/core/hex_board.gd")

var _failure_count: int = 0


func _initialize() -> void:
	_test_hex_distance()
	_test_grid_bounds()
	_test_hex_board()
	_test_action_validation()
	_finish()


func _test_hex_distance() -> void:
	var grid: Variant = HexGridScript.new()
	_check(grid.hex_distance(Vector2i(2, 2), Vector2i(2, 2)) == 0, "same cell has distance zero")
	_check(grid.hex_distance(Vector2i(2, 2), Vector2i(3, 2)) == 1, "adjacent cell has distance one")
	_check(grid.hex_distance(Vector2i(2, 2), Vector2i(4, 4)) == 4, "distance works across multiple axes")
	grid.free()


func _test_grid_bounds() -> void:
	var grid: Variant = HexGridScript.new()
	_check(grid.is_inside_grid(Vector2i.ZERO), "top-left cell is inside the grid")
	_check(grid.is_inside_grid(Vector2i(11, 11)), "bottom-right cell is inside the grid")
	_check(not grid.is_inside_grid(Vector2i(-1, 0)), "negative column is outside the grid")
	_check(not grid.is_inside_grid(Vector2i(12, 0)), "column past width is outside the grid")
	grid.free()


func _test_hex_board() -> void:
	var board: HexBoard = HexBoardScript.new()
	_check(board.width == 12 and board.height == 12, "logical board defaults to 12 by 12")
	_check(board.contains_cell(Vector2i(5, 5)), "logical board contains its center cell")
	_check(board.contains_cell(Vector2i.ZERO), "logical board contains top-left corner")
	_check(board.contains_cell(Vector2i(11, 11)), "logical board contains bottom-right corner")
	_check(not board.contains_cell(Vector2i(-1, 0)), "logical board rejects left edge overflow")
	_check(not board.contains_cell(Vector2i(12, 0)), "logical board rejects right edge overflow")
	_check(not board.contains_cell(Vector2i(0, 12)), "logical board rejects bottom edge overflow")
	_check(board.get_cells().size() == 144, "logical board exposes all 144 cells without rendering")
	board.free()


func _test_action_validation() -> void:
	var validator: ActionValidator = ActionValidatorScript.new()
	var origin: Vector2i = Vector2i(2, 2)
	var grid_size: Vector2i = Vector2i(12, 12)
	var original_hp: int = 100
	var original_origin: Vector2i = origin

	var valid_move: ActionValidationResult = validator.validate_move(
		original_hp, origin, Vector2i(3, 2), 3, grid_size
	)
	_check(valid_move.is_valid, "living actor can move within range")
	_check(valid_move.reason == &"", "valid action has no failure reason")

	var incapacitated_move: ActionValidationResult = validator.validate_move(
		0, origin, Vector2i(3, 2), 3, grid_size
	)
	_check(
		not incapacitated_move.is_valid
		and incapacitated_move.reason == ActionValidator.REASON_ACTOR_INCAPACITATED,
		"incapacitated actor cannot move"
	)

	var distant_move: ActionValidationResult = validator.validate_move(
		original_hp, origin, Vector2i(6, 2), 3, grid_size
	)
	_check(
		not distant_move.is_valid
		and distant_move.reason == ActionValidator.REASON_DESTINATION_OUT_OF_RANGE,
		"destination outside movement range is rejected"
	)

	var outside_move: ActionValidationResult = validator.validate_move(
		original_hp, origin, Vector2i(-1, 2), 3, grid_size
	)
	_check(
		not outside_move.is_valid
		and outside_move.reason == ActionValidator.REASON_DESTINATION_OUT_OF_BOUNDS,
		"destination outside the grid is rejected"
	)
	var invalid_origin_move: ActionValidationResult = validator.validate_move(
		original_hp, Vector2i(-1, 2), Vector2i(0, 2), 3, grid_size
	)
	_check(
		not invalid_origin_move.is_valid
		and invalid_origin_move.reason == ActionValidator.REASON_ACTOR_OUT_OF_BOUNDS,
		"actor outside the grid cannot move"
	)

	var same_cell_move: ActionValidationResult = validator.validate_move(
		original_hp, origin, origin, 3, grid_size
	)
	_check(
		not same_cell_move.is_valid
		and same_cell_move.reason == ActionValidator.REASON_DESTINATION_IS_ORIGIN,
		"destination equal to origin is rejected"
	)
	_check(original_hp == 100 and origin == original_origin, "validation has no side effects")
	validator.free()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
		return

	_failure_count += 1
	push_error("FAIL: " + description)


func _finish() -> void:
	if _failure_count > 0:
		push_error("Test run failed with %d failure(s)." % _failure_count)
		quit(1)
		return

	print("All tests passed.")
	quit(0)
