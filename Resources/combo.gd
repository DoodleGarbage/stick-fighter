extends Resource

class_name Combo

## The name of the combo action. i.e., "light" would be the name of the related animation and collider area.
@export var identifier : String = ""
## The inputs necessary to trigger this combo.
## For example: ["light", "back_light", "down_heavy", "air_kick"]
@export var execution : Array[String] = []
