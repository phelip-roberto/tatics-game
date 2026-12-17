extends SceneTree

const TurnManagerScript = preload("res://src/core/turn_manager.gd")


func _initialize() -> void:
	var manager: TurnManager = TurnManagerScript.new()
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
	print("RPG-016 initiative checks passed; complete ties retain input order.")
	quit(0)
