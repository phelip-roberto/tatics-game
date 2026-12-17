extends SceneTree

const BoardOccupancyScript = preload("res://src/core/board_occupancy.gd")

var _failures: int = 0


func _initialize() -> void:
	var occupancy: BoardOccupancy = BoardOccupancyScript.new()
	_check(occupancy.register(1, Vector2i(2, 3)), "register occupant")
	_check(not occupancy.register(2, Vector2i(2, 3)), "reject occupied cell")
	_check(not occupancy.register(1, Vector2i(3, 3)), "reject duplicate occupant")
	_check(occupancy.move(1, Vector2i(3, 3)), "move occupant")
	_check(occupancy.get_occupant(Vector2i(2, 3)) == null, "move frees origin")
	_check(occupancy.get_occupant(Vector2i(3, 3)) == 1, "move fills destination")
	_check(occupancy.register(2, Vector2i(2, 3)), "released origin can be occupied")
	_check(not occupancy.move(2, Vector2i(3, 3)), "blocked move is atomic")
	_check(occupancy.get_cell(2) == Vector2i(2, 3), "failed move preserves origin")
	_check(occupancy.release(1), "release occupant")
	_check(not occupancy.release(1), "reject repeated release")
	_check(_failures == 0, "all occupancy checks pass")
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
