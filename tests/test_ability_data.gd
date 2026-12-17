extends SceneTree

const AbilityDataScript = preload("res://src/core/ability_data.gd")

var failures: int = 0


func _initialize() -> void:
	var ability: Variant = AbilityDataScript.new()
	_check(not ability.is_valid(), "incomplete ability data is rejected")
	_check(not ability.validate().is_empty(), "invalid data reports a reason")

	ability.ability_id = &"generic"
	ability.display_name = "Generic ability"
	ability.ability_type = AbilityDataScript.AbilityType.SUPPORT
	ability.mana_cost = 2
	_check(ability.is_valid(), "complete generic ability data is valid")
	_check(ability.parameters.is_empty(), "no unapproved ability parameters are assumed")

	ability.mana_cost = -1
	_check(not ability.is_valid(), "negative mana cost is rejected")
	ability = null
	if failures == 0:
		print("All ability data checks passed.")
		quit(0)
	else:
		push_error("Ability data checks failed: %d" % failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
