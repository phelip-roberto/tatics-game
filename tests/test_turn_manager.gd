extends SceneTree

const TurnManagerScript = preload("res://src/core/turn_manager.gd")


func _initialize() -> void:
	var manager: Variant = TurnManagerScript.new()
	var units: Array[Dictionary] = [
		{"id": "slow", "speed": 4, "intelligence": 20},
		{"id": "fast_low_int", "speed": 8, "intelligence": 2},
		{"id": "fast_high_int", "speed": 8, "intelligence": 5},
		{"id": "tie_a", "speed": 8, "intelligence": 5},
	]
	var ordered: Array[Dictionary] = manager.calculate_initiative(units)
	assert(ordered[0]["id"] == "fast_high_int")
	assert(ordered[1]["id"] == "tie_a")
	assert(ordered[2]["id"] == "fast_low_int")
	assert(ordered[3]["id"] == "slow")
	assert(units[0]["id"] == "slow", "initiative calculation must not mutate input")
	var turn_units: Array[Dictionary] = [
		{"id": "fast", "speed": 9, "intelligence": 1},
		{"id": "incapacitated", "speed": 8, "intelligence": 9, "lifecycle": 1},
		{"id": "slow", "speed": 4, "intelligence": 1},
	]
	manager.start_battle(turn_units)
	assert(manager.get_active_unit()["id"] == "fast", "battle starts at first eligible unit")
	assert(manager.round_number == 1, "first active turn belongs to round one")
	assert(manager.advance_turn()["id"] == "slow", "incapacitated units are skipped")
	assert(manager.round_number == 1, "round remains unchanged within initiative")
	assert(manager.advance_turn()["id"] == "fast", "initiative wraps to the next round")
	assert(manager.round_number == 2, "round increments at the wrap")
	var unavailable_units: Array[Dictionary] = [
		{"id": "removed", "speed": 9, "intelligence": 9, "removed": true},
		{"id": "defeated", "speed": 8, "intelligence": 8, "lifecycle": 2},
	]
	manager.start_battle(unavailable_units)
	assert(manager.get_active_unit().is_empty(), "no active unit exists when all are unavailable")
	print("RPG-016 initiative checks passed; complete ties retain input order.")
	quit(0)
