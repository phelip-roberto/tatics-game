extends RefCounted
class_name ActionValidator

const REASON_ACTOR_INCAPACITATED: StringName = &"actor_incapacitated"
const REASON_INVALID_GRID_SIZE: StringName = &"invalid_grid_size"
const REASON_INVALID_MOVEMENT_RANGE: StringName = &"invalid_movement_range"
const REASON_ACTOR_OUT_OF_BOUNDS: StringName = &"actor_out_of_bounds"
const REASON_DESTINATION_OUT_OF_BOUNDS: StringName = &"destination_out_of_bounds"
const REASON_DESTINATION_IS_ORIGIN: StringName = &"destination_is_origin"
const REASON_DESTINATION_OUT_OF_RANGE: StringName = &"destination_out_of_range"

# TODO(RPG-005): the current prototype only has a player action flow. When an
# enemy action executor is added, route its movement checks through this class.


func validate_actor(current_hp: int) -> ActionValidationResult:
	if current_hp <= 0:
		return ActionValidationResult.new(false, REASON_ACTOR_INCAPACITATED)

	return ActionValidationResult.new(true)


func validate_move(
	current_hp: int,
	origin: Vector2i,
	destination: Vector2i,
	movement_range: int,
	grid_size: Vector2i
) -> ActionValidationResult:
	var actor_result: ActionValidationResult = validate_actor(current_hp)
	if not actor_result.is_valid:
		return actor_result

	if grid_size.x <= 0 or grid_size.y <= 0:
		return ActionValidationResult.new(false, REASON_INVALID_GRID_SIZE)

	if movement_range < 0:
		return ActionValidationResult.new(false, REASON_INVALID_MOVEMENT_RANGE)

	if not _is_inside_grid(origin, grid_size):
		return ActionValidationResult.new(false, REASON_ACTOR_OUT_OF_BOUNDS)

	if not _is_inside_grid(destination, grid_size):
		return ActionValidationResult.new(false, REASON_DESTINATION_OUT_OF_BOUNDS)

	if destination == origin:
		return ActionValidationResult.new(false, REASON_DESTINATION_IS_ORIGIN)

	if hex_distance(origin, destination) > movement_range:
		return ActionValidationResult.new(false, REASON_DESTINATION_OUT_OF_RANGE)

	return ActionValidationResult.new(true)


func hex_distance(first: Vector2i, second: Vector2i) -> int:
	var dq: int = first.x - second.x
	var dr: int = first.y - second.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


func _is_inside_grid(cell: Vector2i, grid_size: Vector2i) -> bool:
	return (
		cell.x >= 0
		and cell.x < grid_size.x
		and cell.y >= 0
		and cell.y < grid_size.y
	)
