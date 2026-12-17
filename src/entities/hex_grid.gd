
extends Node2D
class_name HexGrid

const ActionValidatorScript = preload("res://src/core/action_validator.gd")
const HexBoardScript = preload("res://src/core/hex_board.gd")

const HEX_SIZE: float = 28.0
const GRID_MARGIN: float = 24.0

const CELL_COLOR := Color("#303b46")
const CELL_BORDER_COLOR := Color("#8295a8")
const REACHABLE_COLOR := Color("#426b68")

var unit: TacticalUnit
var units_layer: Node2D
var unit_selected: bool = false
var _click_handler: Callable
var _action_validator: ActionValidator = ActionValidatorScript.new()
var _board: HexBoard = HexBoardScript.new()


func _ready() -> void:
	print("Battle: _ready iniciado")
	print("Viewport: ", get_viewport_rect().size)

	center_grid()
	print("PosiÃ§Ã£o da grade: ", position)
	print("Escala da grade: ", scale)

	queue_redraw()

func configure_test_unit(test_unit: TacticalUnit, unit_layer: Node2D) -> void:
	unit = test_unit
	units_layer = unit_layer


func set_click_handler(handler: Callable) -> void:
	_click_handler = handler


func set_interaction_state(active_unit: TacticalUnit, is_selected: bool) -> void:
	unit = active_unit
	unit_selected = is_selected
	queue_redraw()


func cell_to_units_local(cell: Vector2i) -> Vector2:
	var cell_global_position: Vector2 = to_global(cell_to_local(cell))
	return units_layer.to_local(cell_global_position)


func global_position_to_cell(global_position: Vector2) -> Vector2i:
	return get_cell_at_position(to_local(global_position))


func cell_to_local(cell: Vector2i) -> Vector2:
	var col := float(cell.x)
	var row := float(cell.y)

	return Vector2(
		HEX_SIZE * 1.5 * col,
		HEX_SIZE * sqrt(3.0) * (row + col * 0.5)
	)


func get_hex_points(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()

	for i in range(6):
		var angle := deg_to_rad(60.0 * i)

		points.append(
			center + Vector2(
				HEX_SIZE * cos(angle),
				HEX_SIZE * sin(angle)
			)
		)

	return points


func get_grid_bounds() -> Rect2:
	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF

	for row in range(_board.height):
		for col in range(_board.width):
			var center := cell_to_local(Vector2i(col, row))

			for point in get_hex_points(center):
				min_x = minf(min_x, point.x)
				min_y = minf(min_y, point.y)
				max_x = maxf(max_x, point.x)
				max_y = maxf(max_y, point.y)

	return Rect2(
		Vector2(min_x, min_y),
		Vector2(max_x - min_x, max_y - min_y)
	)


func center_grid() -> void:
	var bounds := get_grid_bounds()
	var viewport_size := get_viewport_rect().size
	var available_size := viewport_size - Vector2(
		GRID_MARGIN * 2.0,
		GRID_MARGIN * 2.0
	)

	var scale_factor := minf(
		1.0,
		minf(
			available_size.x / bounds.size.x,
			available_size.y / bounds.size.y
		)
	)

	scale = Vector2.ONE * scale_factor

	position = viewport_size * 0.5 - (
		bounds.position + bounds.size * 0.5
	) * scale_factor


func hex_distance(a: Vector2i, b: Vector2i) -> int:
	return _action_validator.hex_distance(a, b)


func is_inside_grid(cell: Vector2i) -> bool:
	return _board.contains_cell(cell)


func is_reachable(cell: Vector2i) -> bool:
	return is_reachable_from(
		cell,
		unit.grid_cell,
		unit.movement_range,
		unit.current_hp
	)


func is_reachable_from(
	cell: Vector2i,
	origin: Vector2i,
	movement_range: int,
	current_hp: int
) -> bool:
	return _action_validator.validate_move(
		current_hp,
		origin,
		cell,
		movement_range,
		Vector2i(_board.width, _board.height)
	).is_valid


func _draw() -> void:
	for row in range(_board.height):
		for col in range(_board.width):
			var cell := Vector2i(col, row)
			var points := get_hex_points(cell_to_local(cell))

			var fill_color := CELL_COLOR

			if unit_selected and is_reachable(cell):
				fill_color = REACHABLE_COLOR

			draw_colored_polygon(points, fill_color)

			var outline := points.duplicate()
			outline.append(points[0])

			draw_polyline(
				outline,
				CELL_BORDER_COLOR,
				1.5,
				true
			)


func get_cell_at_position(local_mouse: Vector2) -> Vector2i:
	for row in range(_board.height):
		for col in range(_board.width):
			var cell := Vector2i(col, row)
			var polygon := get_hex_points(cell_to_local(cell))

			if Geometry2D.is_point_in_polygon(
				local_mouse,
				polygon
			):
				return cell

	return Vector2i(-1, -1)


func handle_click_at_global_position(global_mouse_position: Vector2) -> void:
	if _click_handler.is_valid():
		_click_handler.call(global_mouse_position)

