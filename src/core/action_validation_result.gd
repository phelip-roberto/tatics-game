extends RefCounted
class_name ActionValidationResult

var is_valid: bool
var reason: StringName


func _init(valid: bool, failure_reason: StringName = &"") -> void:
	is_valid = valid
	reason = failure_reason
