extends RefCounted
class_name BattleDeployment

const HexBoardScript = preload("res://src/core/hex_board.gd")
const UnitDeploymentScript = preload("res://src/core/unit_deployment.gd")
const Side = UnitDeploymentScript.Side

var _units: Array[Variant] = []


func add_unit(unit_id: int, side: int, cell: Vector2i) -> bool:
	if unit_id < 0 or side < Side.ALLY or side > Side.ENEMY:
		return false
	var board: Variant = HexBoardScript.new()
	if not board.contains_cell(cell):
		return false
	for entry: Variant in _units:
		if entry.unit_id == unit_id or entry.cell == cell:
			return false
	_units.append(UnitDeploymentScript.new(unit_id, side, cell))
	return true


func get_units() -> Array[Variant]:
	return _units.duplicate()


func is_valid() -> bool:
	if _units.size() != 2:
		return false
	var ally_count: int = 0
	var enemy_count: int = 0
	for entry: Variant in _units:
		ally_count += int(entry.side == Side.ALLY)
		enemy_count += int(entry.side == Side.ENEMY)
	return ally_count == 1 and enemy_count == 1
