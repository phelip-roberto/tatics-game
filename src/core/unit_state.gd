extends RefCounted
class_name UnitState

## Lifecycle states shared by allies and enemies.
enum Lifecycle { ACTIVE, INCAPACITATED, DEFEATED }

var lifecycle: Lifecycle = Lifecycle.ACTIVE


func can_act() -> bool:
	return lifecycle == Lifecycle.ACTIVE


func occupies_cell() -> bool:
	return lifecycle == Lifecycle.ACTIVE


func can_be_revived() -> bool:
	return lifecycle == Lifecycle.INCAPACITATED


func incapacitate() -> bool:
	if lifecycle != Lifecycle.ACTIVE:
		return false
	lifecycle = Lifecycle.INCAPACITATED
	return true


func defeat() -> bool:
	if lifecycle == Lifecycle.DEFEATED:
		return false
	lifecycle = Lifecycle.DEFEATED
	return true


func revive() -> bool:
	if lifecycle != Lifecycle.INCAPACITATED:
		return false
	lifecycle = Lifecycle.ACTIVE
	return true
