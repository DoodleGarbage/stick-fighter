extends VBoxContainer

func _ready() -> void:
	$Wp1.add_icon_item(load("res://icon.svg"), "Basic Weapon", 0)

## TODO: Implement this, alongside a scalable system for adding weapons
func get_weapons() -> Array[String]:
	return ["basic_weapon"]
