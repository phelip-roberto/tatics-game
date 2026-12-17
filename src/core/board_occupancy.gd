extends RefCounted
class_name BoardOccupancy

var _occupants_by_cell: Dictionary[Vector2i, Variant] = {}
var _cells_by_occupant_id: Dictionary[int, Vector2i] = {}


func register(occupant_id: int, cell: Vector2i) -> bool:
	if occupant_id < 0 or _cells_by_occupant_id.has(occupant_id):
		return false
	if _occupants_by_cell.has(cell):
		return false

	_occupants_by_cell[cell] = occupant_id
	_cells_by_occupant_id[occupant_id] = cell
	return true


func release(occupant_id: int) -> bool:
	if not _cells_by_occupant_id.has(occupant_id):
		return false

	var cell: Vector2i = _cells_by_occupant_id[occupant_id]
	_occupants_by_cell.erase(cell)
	_cells_by_occupant_id.erase(occupant_id)
	return true


func move(occupant_id: int, destination: Vector2i) -> bool:
	if not _cells_by_occupant_id.has(occupant_id):
		return false
	var current_cell: Vector2i = _cells_by_occupant_id[occupant_id]
	if current_cell == destination:
		return false
	if _occupants_by_cell.has(destination):
		return false

	_occupants_by_cell.erase(current_cell)
	_occupants_by_cell[destination] = occupant_id
	_cells_by_occupant_id[occupant_id] = destination
	return true


func get_occupant(cell: Vector2i) -> Variant:
	return _occupants_by_cell.get(cell)


func get_cell(occupant_id: int) -> Vector2i:
	return _cells_by_occupant_id.get(occupant_id, Vector2i(-1, -1))
