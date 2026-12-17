extends Node
class_name BattleController

const ActionValidatorScript = preload("res://src/core/action_validator.gd")
const GRID_SIZE: Vector2i = Vector2i(12, 12)

var _grid: HexGrid
var _units: Array[TacticalUnit] = []
var _selected_unit: TacticalUnit
var _action_validator: ActionValidator = ActionValidatorScript.new()


func configure(grid: HexGrid, unit: TacticalUnit) -> void:
	_grid = grid
	_units = [unit]
	_grid.set_click_handler(Callable(self, "handle_click_at_global_position"))
	_grid.set_interaction_state(null, false)


func configure_units(grid: HexGrid, units: Array[TacticalUnit]) -> void:
	_grid = grid
	_units = units.duplicate()
	_selected_unit = null
	_grid.set_click_handler(Callable(self, "handle_click_at_global_position"))
	_grid.set_interaction_state(null, false)


func _unhandled_input(event: InputEvent) -> void:
	if _grid == null or _units.is_empty():
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return

	handle_click_at_global_position(_grid.get_global_mouse_position())
	get_viewport().set_input_as_handled()


func handle_click_at_global_position(global_mouse_position: Vector2) -> void:
	if _grid == null or _units.is_empty():
		return

	var clicked_unit: TacticalUnit = _get_unit_at_global_position(global_mouse_position)
	if clicked_unit != null:
		_set_selected_unit(null if clicked_unit == _selected_unit else clicked_unit)
		return

	if _selected_unit == null:
		return

	var target_cell: Vector2i = _grid.get_cell_at_position(
		_grid.to_local(global_mouse_position)
	)
	var validation: ActionValidationResult = _action_validator.validate_move(
		_selected_unit.current_hp,
		_selected_unit.grid_cell,
		target_cell,
		_selected_unit.movement_range,
		GRID_SIZE
	)
	if validation.is_valid:
		_selected_unit.set_grid_cell(target_cell, _grid.cell_to_units_local(target_cell))
		_grid.queue_redraw()
		return

	_set_selected_unit(null)


func _get_unit_at_global_position(global_position: Vector2) -> TacticalUnit:
	for unit: TacticalUnit in _units:
		if global_position.distance_to(unit.global_position) <= TacticalUnit.UNIT_RADIUS + 5.0:
			return unit
	return null


func _set_selected_unit(unit: TacticalUnit) -> void:
	if _selected_unit != null:
		_selected_unit.set_selected(false)
	_selected_unit = unit
	if _selected_unit != null:
		_selected_unit.set_selected(true)
	_grid.set_interaction_state(_selected_unit, _selected_unit != null)

