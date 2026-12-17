extends SceneTree

const UnitStateScript = preload("res://src/core/unit_state.gd")

var failures: int = 0


func _initialize() -> void:
	var state: UnitState = UnitStateScript.new()
	_check(state.can_act(), "active unit can act")
	_check(state.occupies_cell(), "active unit occupies its cell")
	_check(not state.can_be_revived(), "active unit is not a revive target")
	_check(state.incapacitate(), "active unit can be incapacitated")
	_check(not state.can_act(), "incapacitated unit cannot act")
	_check(not state.occupies_cell(), "incapacitated unit releases its cell")
	_check(state.can_be_revived(), "incapacitated unit can be revived")
	_check(state.revive(), "incapacitated unit can return to active")
	_check(state.defeat(), "active unit can be defeated")
	_check(not state.can_act(), "defeated unit cannot act")
	_check(not state.occupies_cell(), "defeated unit does not occupy a cell")
	_check(not state.can_be_revived(), "defeated unit is not a revive target")
	_check(not state.revive(), "defeated unit cannot be revived")
	state = null
	if failures == 0:
		print("All unit state checks passed.")
		quit(0)
	else:
		push_error("Unit state checks failed: %d" % failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
