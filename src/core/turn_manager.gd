extends RefCounted
class_name TurnManager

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
