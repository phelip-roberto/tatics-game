extends RefCounted
class_name TurnManager

var initiative: Array[Dictionary] = []
var active_index: int = -1
var round_number: int = 0


func start_battle(units: Array[Dictionary]) -> void:
	initiative = calculate_initiative(units)
	active_index = -1
	round_number = 0
	_advance_to_next_active()


func get_active_unit() -> Dictionary:
	if active_index < 0 or active_index >= initiative.size():
		return {}
	return initiative[active_index]


func advance_turn() -> Dictionary:
	if initiative.is_empty():
		return {}
	_advance_to_next_active()
	return get_active_unit()


func _advance_to_next_active() -> void:
	var start_index: int = active_index
	for _step: int in range(initiative.size()):
		active_index = (active_index + 1) % initiative.size()
		if active_index == 0 and start_index >= 0:
			round_number += 1
		if _is_unit_active(initiative[active_index]):
			if round_number == 0:
				round_number = 1
			return
	active_index = -1


func _is_unit_active(unit: Dictionary) -> bool:
	if bool(unit.get("removed", false)):
		return false
	var lifecycle: Variant = unit.get("lifecycle", 0)
	if lifecycle is String:
		return lifecycle == "ACTIVE" or lifecycle == "active"
	return int(lifecycle) == 0

## Computes a fixed initiative order from unit data dictionaries.
## Each entry must provide integer `speed` and `intelligence` fields.
## Equal values on both fields remain tied; input order is retained only so
## the returned array is stable, and is not a gameplay tiebreaker.


func calculate_initiative(units: Array[Dictionary]) -> Array[Dictionary]:
	var ordered_units: Array[Dictionary] = []
	for unit: Dictionary in units:
		var insertion_index: int = ordered_units.size()
		while insertion_index > 0 and _initiative_precedes(
			unit, ordered_units[insertion_index - 1]
		):
			insertion_index -= 1
		ordered_units.insert(insertion_index, unit)
	return ordered_units


func _initiative_precedes(first: Dictionary, second: Dictionary) -> bool:
	var first_speed: int = int(first.get("speed", 0))
	var second_speed: int = int(second.get("speed", 0))
	if first_speed != second_speed:
		return first_speed > second_speed

	var first_intelligence: int = int(first.get("intelligence", 0))
	var second_intelligence: int = int(second.get("intelligence", 0))
	return first_intelligence > second_intelligence
