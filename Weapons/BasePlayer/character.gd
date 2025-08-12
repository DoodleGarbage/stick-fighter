extends PhysicsBody

class_name Character

## Status Variables
var executing_action : bool = false
var stun : bool = false

func is_locked() -> bool:
	return executing_action or stun

@export var team : int = 0

@export var max_health : int = 100
var health : int = -1


## All weapons that this character has.
var weapons : Array[Weapon] = []
## Index of which weapon in weapons is the active one. Retrieving active_weapon will retrieve the reference to the weapon, instead of the actual indexed number. This should always be set to an int.
var active_weapon : int = 0
func get_active_weapon() -> Weapon:
	return weapons[active_weapon]

#func get_action_list() -> Array[String]:
	#return active_weapon.action_list
func get_combo_list() -> Array[Combo]:
	return get_active_weapon().action_combo

func execute_action(action:String) -> void:
	var combo : Combo = get_active_weapon().validate_action(action)
	if combo == null:
		return
	executing_action = true
	## Reset our momentum when using an action. (Option in Combo Data?)
	velocity = Vector2(0,0)
	get_active_weapon().execute_action(combo)

func action_ended() -> void:
	executing_action = false

func _ready() -> void:
	## Process Actions
	for child in get_children():
		if child is Weapon:
			weapons.append(child)

func update_visuals() -> void:
	super()
	if executing_action:
		get_active_weapon().advance_action()
		return
	
	if is_on_floor() and abs(velocity.x) > 0:
		if not get_active_weapon().set_anim("run-loop"):
			get_active_weapon().advance_animation()
	if velocity.x == 0:
		if not get_active_weapon().set_anim("idle"):
			get_active_weapon().advance_animation()



## Rollback Netcode

## Retrieves the current state of the character.
## Variables that are not saved, only initialized at the beginning of the fight:
## team, weapons(list)
func get_state() -> Dictionary:
	var state : Dictionary = {}
	state["executingaction"] = executing_action
	state["currentaction"] = get_active_weapon().animation
	state["currentframe"] = get_active_weapon().frame
	state["currenttriggers"] = get_active_weapon().get_triggers()
	state["activeweapon"] = active_weapon
	state["velocity"] = velocity
	state["position"] = position
	state["facing"] = facing
	return state
## Updates the character's data using a previously saved state. The order of some variables matters (animation, states)
func load_state(state:Dictionary) -> void:
	executing_action = state["executingaction"]
	active_weapon = state["activeweapon"]
	get_active_weapon().load_action(state["currentaction"], state["currentframe"])
	get_active_weapon().load_triggers(state["currenttriggers"])
	velocity = state["velocity"]
	position = state["position"]
	facing = state["facing"]
	return
