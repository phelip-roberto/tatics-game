extends SceneTree

const DeploymentScript = preload("res://src/core/battle_deployment.gd")
const UnitDeploymentScript = preload("res://src/core/unit_deployment.gd")
const Side = UnitDeploymentScript.Side


func _initialize() -> void:
	var deployment: Variant = DeploymentScript.new()
	assert(deployment.add_unit(1, Side.ALLY, Vector2i(1, 1)))
	assert(not deployment.add_unit(1, Side.ENEMY, Vector2i(2, 2)))
	assert(not deployment.add_unit(2, Side.ENEMY, Vector2i(1, 1)))
	assert(not deployment.add_unit(2, Side.ENEMY, Vector2i(-1, 1)))
	assert(not deployment.is_valid())
	assert(deployment.add_unit(2, Side.ENEMY, Vector2i(8, 8)))
	assert(deployment.is_valid())
	print("RPG-026 deployment checks passed.")
	quit(0)
