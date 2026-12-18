extends RefCounted
class_name UnitDeployment

enum Side { ALLY, ENEMY }

var unit_id: int
var side: Side
var cell: Vector2i


func _init(deployment_id: int, deployment_side: Side, deployment_cell: Vector2i) -> void:
	unit_id = deployment_id
	side = deployment_side
	cell = deployment_cell
