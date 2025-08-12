extends AnimatedSprite2D

class_name Weapon

var character : PhysicsBody

#var team : int :
	#get:
		#return get_parent().team

## The necessary data for a combo.
@export var action_combo : Array[Combo] = []


## A list of animations that have transition animations. To create a transtion animation, name it 'current_animation'-'next_animation'. i.e, the "run-idle" transition animation will play when you are changing to the 'idle' animation, and are currently in the 'run' animation. Read it like "run to idle".
var anims_w_transition : Array[String] = []
## Shares indexes with 'anims_w_transition'. Each holds an array of Strings that are the names of which animations that they have specific transitions for.
var anim_transitions : Array[Array] = []


func _ready() -> void:
	## Process Animations
	var anim_list := sprite_frames.get_animation_names()
	for anim in anim_list:
		var split_anim := anim.split("-")
		if split_anim.size() < 2:
			continue
		if anim_list.has(split_anim[1]):
			var check_existing : int = anims_w_transition.find(split_anim[0])
			if check_existing == -1:
				# We can reconstruct the full animation name by joining these together with a '-'
				anims_w_transition.append(split_anim[0])
				anim_transitions.append([split_anim[1]])
				continue
			anim_transitions[check_existing].append(split_anim[1])
	### Setup Actions
	#for child in get_children():
		#if not child is Action:
			#continue
		#child.action_triggered.connect(actor_triggered)

func set_anim(anim:String) -> bool:
	if animation == anim:
		return false
	## Check if we aren't already playing a transition, and that if that transition is becoming 'anim'.
	var is_current_transition := animation.split("-")
	if is_current_transition.size() > 1 and is_current_transition[1] != "loop":
		if is_current_transition[1] == anim:
			return false
	
	var new_animation : String = anim
	## Check if there's a transition animation for the new one.
	var check_transition : int = anims_w_transition.find(animation.trim_suffix("-loop"))
	if check_transition != -1:
		#print("Transition possible, checking...")
		var has_transition := anim_transitions[check_transition].has(anim)
		if has_transition:
			#print("Transition exists! Setting.")
			new_animation = animation.trim_suffix("-loop") + "-" + anim
	animation = new_animation
	#print("Set animation to: ", animator.animation)
	return true

func advance_animation() -> void:
	var previous_frame : int = frame
	frame += 1
	## Once we've reached the last frame in the animation.
	if previous_frame == frame:
		var anim_components := animation.split("-", false)
		## The animation is over, and there is nothing else we need to do.
		if anim_components.size() < 2:
			return
		if anim_components[1] == "loop":
			frame = 0
			return
		# If it's a transition animation, the ending suffix will be the new animation.
		set_animation(anim_components[1])

func validate_action(action:String) -> Combo:
	for combo in action_combo:
		if combo.identifier == action:
			return combo
	return null

func execute_action(action:Combo) -> void:
	animation = action.identifier
	## This code is repeated here to account for the 0 frame case.
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		push_error("Tried to execute action: ", animation, ", but action doesn't exist!")
		return
	actor.reset()
	actor.update_frame(frame)
	## Apply Self Forces Here

func load_action(action_name:String, start_frame:int) -> void:
	animation = action_name
	frame = start_frame
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		return
	actor.update_frame(frame)

func advance_action() -> void:
	var previous_frame : int = frame
	frame += 1
	if previous_frame == frame:
		end_action()
		return
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		return
	actor.update_frame(frame)

signal action_finished
func end_action() -> void:
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		return
	actor.disable()
	action_finished.emit()

func get_triggers() -> Array[bool]:
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		return []
	return actor.get_triggers()

func load_triggers(triggered:Array[bool]) -> void:
	var actor : Action = get_node_or_null(NodePath(animation))
	if actor == null:
		return
	actor.load_triggers(triggered)

## We can only modify the body, so we're going to send the data up the Engine (this signal connected at start_game)
signal body_modified(body:Character, modifiers:Dictionary)
func actor_triggered(body:Character, data:Collider) -> void:
	if body.team == character.team:
		return
	data.triggered = true
	## Reminder: Add '+', '-', '*', or '/' the end of the key name to perform that operator in the modification
	var body_modifier : Dictionary = {}
	body_modifier["body"] = body
	body_modifier["health-"] = data.attack_data.damage
	var push : Vector2 = data.attack_data.push_direction * data.attack_data.push_force
	push.x *= character.facing
	body_modifier["velocity+"] = push
	body_modified.emit(body_modifier)
	return
