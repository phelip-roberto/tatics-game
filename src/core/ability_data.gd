extends Resource
class_name AbilityData

enum AbilityType {
	UNSPECIFIED,
	OFFENSIVE,
	SUPPORT,
}

@export var ability_id: StringName = &""
@export var display_name: String = ""
@export var ability_type: AbilityType = AbilityType.UNSPECIFIED
@export_range(0, 2147483647) var mana_cost: int = 0
@export var parameters: Dictionary = {}


func validate() -> String:
	if ability_id == &"":
		return "Ability ID is required."
	if display_name.strip_edges().is_empty():
		return "Ability name is required."
	if ability_type == AbilityType.UNSPECIFIED:
		return "Ability type is required."
	if mana_cost < 0:
		return "Mana cost cannot be negative."
	return ""


func is_valid() -> bool:
	return validate().is_empty()
