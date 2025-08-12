extends Node2D

class_name Action

var frame : int = 0

## Returns the colliders under this Action.
var colliders : Array[Collider] :
	get:
		var col_arr : Array[Collider]
		for child in get_children():
			if child is Collider:
				col_arr.append(child)
		return col_arr

## Returns the currently active data. Reminder: The Colliders under this Action must *not* have overlapping frames. If they do, only the first active one detected is used.
func get_attack_data(current_frame:int=-1) -> AttackData:
	var collider : Collider = get_collider(current_frame)
	if collider == null:
		return null
	return collider.attack_data

func get_collider(current_frame:int=-1) -> Collider:
	var frame_d : int = frame
	if current_frame > -1:
		frame_d = current_frame
	for collider in colliders:
		if collider.attack_data.start_frame <= frame_d and collider.attack_data.end_frame >= frame_d:
			return collider
	## If none are active
	return null

func update_frame(current_frame:int) -> void:
	#print("Frame update! Frame: ", current_frame)
	frame = current_frame
	for collider in colliders:
		if collider.attack_data.start_frame <= frame and collider.attack_data.end_frame >= frame and not collider.triggered:
			collider.monitoring = true
			continue
		collider.monitoring = false
	return

func get_triggers() -> Array[bool]:
	var triggered : Array[bool] = []
	for collider in colliders:
		triggered.append(collider.triggered)
	return triggered

func load_triggers(triggered:Array[bool]) -> void:
	if triggered.size() != colliders.size():
		push_error("Tried to load triggers for action: ", name, ", but an incorrect number of triggers were provided.")
		return
	for i in colliders.size():
		colliders[i].triggered = triggered[i]
	return

func disable() -> void:
	for collider in colliders:
		collider.monitoring = false
		collider.triggered = false

func reset() -> void:
	for collider in colliders:
		collider.triggered = false

## The Weapon will toggle triggered, as the hit-code is handled there.
signal action_triggered(who:Character, data:Collider)
func _body_detected(body:Node2D) -> void:
	var collider : Collider = get_collider()
	if collider == null:
		return
	if body is Character and not collider.triggered:
		#collider.triggered = true
		action_triggered.emit(body, get_collider())
