extends Node
class_name BattleController

var _grid: HexGrid
var _unit: TacticalUnit
var _unit_selected: bool = false


func configure(grid: HexGrid, unit: TacticalUnit) -> void:
	_grid = grid
	_unit = unit
	_grid.set_click_handler(Callable(self, "handle_click_at_global_position"))
	_grid.set_interaction_state(_unit, _unit_selected)


func _unhandled_input(event: InputEvent) -> void:
	if _grid == null or _unit == null:
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return

	handle_click_at_global_position(get_global_mouse_position())
	get_viewport().set_input_as_handled()


func handle_click_at_global_position(global_mouse_position: Vector2) -> void:
	if _grid == null or _unit == null:
		return

	if global_mouse_position.distance_to(_unit.global_position) <= (
		TacticalUnit.UNIT_RADIUS + 5.0
	):
		_set_unit_selected(not _unit_selected)
		return

	if not _unit_selected:
		return

	var target_cell: Vector2i = _grid.get_cell_at_position(
		_grid.to_local(global_mouse_position)
	)
	if _grid.is_reachable_from(
		target_cell,
		_unit.grid_cell,
		_unit.movement_range
	):
		_unit.set_grid_cell(target_cell, _grid.cell_to_units_local(target_cell))
		_grid.queue_redraw()
		return

	if not has_meta("last_invalid_click"):
		set_meta("last_invalid_click", true)
		return

	remove_meta("last_invalid_click")
	_set_unit_selected(false)


func _set_unit_selected(value: bool) -> void:
	_unit_selected = value
	_unit.set_selected(value)
	_grid.set_interaction_state(_unit, value)

