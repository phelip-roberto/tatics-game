extends RefCounted
class_name UnitCombatState

var attributes: UnitAttributes
var current_hp: int
var current_mana: int


func _init(unit_attributes: UnitAttributes, hp: int = -1, mana: int = -1) -> void:
	attributes = unit_attributes
	current_hp = clampi(attributes.max_hp if hp < 0 else hp, 0, attributes.max_hp)
	current_mana = clampi(attributes.max_mana if mana < 0 else mana, 0, attributes.max_mana)


func set_hp(value: int) -> void:
	current_hp = clampi(value, 0, attributes.max_hp)


func set_mana(value: int) -> void:
	current_mana = clampi(value, 0, attributes.max_mana)
