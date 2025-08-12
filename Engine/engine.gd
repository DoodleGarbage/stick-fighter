extends Node


@export_group("Nodes")
## The camera used to view the map.
@export var CAMERA : Camera2D
## The actively controlled player.
var PLAYER : PhysicsBody
var ENEMY : PhysicsBody


const GRAVITY_VECTOR : Vector2 = Vector2(0, 1)


## The physics bodies currently in the tree.
var active_bodies : Array[PhysicsBody] = []

func _ready() -> void:
	## Network setup
	multiplayer.connected_to_server.connect(join_connected)
	multiplayer.peer_connected.connect(peer_connected)
	multiplayer.server_disconnected.connect(_quit)
	multiplayer.peer_disconnected.connect(_quit)

func _quit() -> void:
	get_tree().quit()

## A collection of every input before the next physics frame.
var frame_inputs : Array[String] = []

func _process(_delta: float) -> void:
	if not in_game:
		return
	CAMERA.position = PLAYER.position

func _input(event: InputEvent) -> void:
	if not in_game:
		return
	if event.is_action_pressed("jump"):
		jump_flag = true
	
	
	var action : String = ""
	if event.is_action_pressed("attack_light"):
		action = "light"
	if event.is_action_pressed("attack_heavy"):
		action = "heavy"
	if action == "":
		return
	#After each input you have 0.25 seconds to input again
	$InputTimer.start(0.25)
	var axis = int(Input.get_axis("move_left", "move_right") * PLAYER.facing)
	match(axis):
		-1:
			axis = "back_"
		_:
			axis = ""
	frame_inputs.append(axis + action)

## Called when the InputTimer finishes, triggering/reseting the inputs.
func reset_inputs() -> void:
	if frame_inputs != []:
		print(frame_inputs)
		check_combo(PLAYER, frame_inputs)
	frame_inputs = []

func check_combo(character, inputs) -> void:
	var combo_list : Array[Combo] = character.get_combo_list()
	for combo in combo_list:
		if combo.execution == inputs:
			queue_action(combo.identifier)
			#character.execute_action(combo.identifier)
			return

func _physics_process(_delta: float) -> void:
	
	# TODO: Implement rollback speedup
	
	if not in_game:
		return
	
	for modification in queued_modifications:
		## We're going to force the dictionary keys to be string, as they are variable names
		var list_of_keys : Array[String]
		list_of_keys.assign(modification.keys())
		var body : Character = modification["body"]
		for key in list_of_keys:
			if key == "body":
				continue
			if key.ends_with("+"):
				body.set(key.trim_suffix("+"), body.get(key.trim_suffix("+")) + modification[key])
				continue
			if key.ends_with("-"):
				body.set(key.trim_suffix("-"), body.get(key.trim_suffix("-")) - modification[key])
				continue
			if key.ends_with("*"):
				body.set(key.trim_suffix("/"), body.get(key.trim_suffix("*")) * modification[key])
				continue
			if key.ends_with("/"):
				body.set(key.trim_suffix("/"), body.get(key.trim_suffix("/")) / modification[key])
				continue
			body.set(key, modification[key])
	queued_modifications = []
	
	## Rollback Netcode
	get_tree().physics_interpolation = true
	snapshots.append(create_snapshot())
	
	
	
	
	
	## future_inputs should be in order, so the first will always be the oldest frame (and since its from the future..)
	if future_inputs.size() > 0:
		print("Future input frame: ", future_inputs[0].frame, " our frame: ", last_input_recieved)
		if future_inputs[0].frame == last_input_recieved:
			if future_inputs[0].input_one != []:
				snapshots[-1].input_one = future_inputs[0].input_one
			if future_inputs[0].input_two != []:
				snapshots[-1].input_two = future_inputs[0].input_two
		while future_inputs.size() > 0 and future_inputs[0].frame <= last_input_recieved:
			future_inputs.pop_front()
	
	if rollback_needed:
		#get_tree().physics_interpolation = false
		## rollback_frame is the saved Snapshot we're rolling back to.
		load_snapshot(rollback_frame)
		print("Loaded Snapshot!") 
		print("Input 2 Values: ", rollback_frame.input_two)
		rollback_needed = false
		## Save inputs will record and save the inputs only and cut the state data. The input data can then be re-used later in replays.
		## save_inputs will need to happen in the input_sent code where the snapshots are emptied, not here.
		#save_inputs()
	
	
		#send_inputs.rpc(get_player_inputs(), last_input_recieved)
	
	if multiplayer.is_server() and re_sync_requested:
		## We cannot send snapshots wholesale, so we need to break down the snapshot into simpler components
		var paths : Array = snapshots[-1].bodies_list
		var get_paths = func(obj:Node): return obj.get_path()
		full_resync.rpc(paths.map(get_paths), snapshots[-1].bodies_states, snapshots[-1].input_one)
		re_sync_requested = false
		#await resync_successful
	
	
	
	if (snapshots.size() > 1 and snapshots[-1].input_one != snapshots[-2].input_one):
		last_sent_input = snapshots[-1].input_one
		send_inputs.rpc(snapshots[-1].input_one, last_input_recieved)
	#else: ## Don't check sync if we sent input
		#if last_input_recieved % 5 == 0:
			#check_sync.rpc(snapshots[-1].input_one, last_input_recieved)
	
	#if future_inputs.sidadada#
	## Check if we need to send any inputs to the other peer.
	#if snapshots.size() > 1 and (snapshots[-1].input_one[0] != "" or snapshots[-1].input_one[1] != snapshots[-2].input_one[1] or snapshots[-1].input_one[2]):
		#send_inputs.rpc(snapshots[-1].input_one, last_input_recieved)
	
	
	## Inputs are collected and stored in snapshots
	if not PLAYER.is_locked():
		if ENEMY.position.x < PLAYER.position.x:
			PLAYER.facing = -1
		else:
			PLAYER.facing = 1
		if snapshots[-1].input_one[0] != "":
			PLAYER.execute_action(snapshots[-1].input_one[0])
		if PLAYER.is_on_floor():
			if not PLAYER.velocity.length() > PLAYER.movement_speed_max:
				PLAYER.velocity.x = PLAYER.movement_speed * snapshots[-1].input_one[1]
			if snapshots[-1].input_one[2]:
				PLAYER.velocity.y -= PLAYER.jump_speed + PLAYER.GRAVITY
	if not ENEMY.is_locked():
		if PLAYER.position.x < ENEMY.position.x:
			ENEMY.facing = -1
		else:
			ENEMY.facing = 1
		if snapshots[-1].input_two[0] != "":
			ENEMY.execute_action(snapshots[-1].input_two[0])
		if ENEMY.is_on_floor():
			if not ENEMY.velocity.length() > ENEMY.movement_speed_max:
				ENEMY.velocity.x = ENEMY.movement_speed * snapshots[-1].input_two[1]
			if snapshots[-1].input_two[2]:
				ENEMY.velocity.y -= ENEMY.jump_speed + ENEMY.GRAVITY
	
	
	
	for body in active_bodies:
		### Add any other conditions that would prevent movement (and thus, let you slide)
		#if body.is_on_floor() and not body.executing_action:
			#body.velocity.x = (abs(body.velocity.x) - 100) * sign(body.velocity.x)
		body.velocity += body.GRAVITY * GRAVITY_VECTOR
		
		body.update_visuals()
		body.move_and_slide()
	
	
	
	last_input_recieved += 1
	
	

## Whether or not a jump request was placed during this physics frame.
var jump_flag : bool = false



func _update_bodies() -> void:
	var physics_array : Array[PhysicsBody] = []
	for node in get_children():
		if node is PhysicsBody:
			physics_array.append(node)
	active_bodies = physics_array


## Rollback Netcode

## ROLLBACK TODO:
## Implement actual network, lol
## Track the delay in frames between the other client and ours.
## Important assumptions we can make of networking:
## If we aren't recieving packets, nothings happening (we assume no inputs)
## When we do recieve a packet, it gives the inputs & frame those inputs were put in.
## We can check the frame of that packet and compare it to our current frame to determine the latency. Once we recieve that, we can wipe out any snapshots before the input (our # of rollback frames) then we simulate back up to our current frame. 
## For predicting, we should assume that movement keys are being held until notified of release.



## A list of the snapshots for each frame. Delete starting from the front of the array when input is confirmed. (First is the oldest frame, and last is the newest frame)
## Each snapshot holds the state of the bodies. When re-simulating, we do not re-use the state of the bodies, and instead use the recorded inputs of each frame (and preceeding snapshot frames), and re-save the snapshots when we do.
## TODO: Possibly replace Snapshots stack with a cycling loop that pop_fronts' and adds from back, similar to the current futures input code.
var snapshots : Array[Snapshot] = []
## Inputs that will happen on a future frame (happens when one player is ahead of the other. They'll have to go back once their opponent does something, then run back.)
var future_inputs : Array[Snapshot] = []

func create_snapshot() -> Snapshot:
	var snap : Snapshot = Snapshot.new()
	snap.frame = last_input_recieved
	for body in active_bodies:
		snap.bodies_list.append(body)
		snap.bodies_states.append(body.get_state())
	## Collect Inputs
	snap.input_one = get_player_inputs()
	queued_action = ""
	jump_flag = false
	## Player 2 dummy values until we recieve the inputs.
	snap.input_two.append("")
	snap.input_two.append(0)
	snap.input_two.append(false)
	if snapshots.size() > 0:
		# Reuse whatever movement input was used last frame.
		snap.input_two[1] = snapshots[-1].input_two[1]
	#snap.queued_body_modifiers = queued_modifications
	#queued_modifications = []
	return snap

func get_player_inputs() -> Array:
	var inputs : Array = []
	var side_movement := Input.get_axis("move_left", "move_right")
	inputs.append(queued_action)
	inputs.append(side_movement)
	inputs.append(jump_flag)
	return inputs

var queued_action : String = ""
func queue_action(identifier:String) -> void:
	queued_action = identifier

## Note: ["body"] is the dictionary key with the character to be affected
var queued_modifications : Array[Dictionary] = []
func queue_body_modification(mod:Dictionary) -> void:
	queued_modifications.append(mod)

func load_snapshot(snap:Snapshot) -> void:
	print("Loading Snapshot!")
	for body in snap.bodies_list.size():
		snap.bodies_list[body].load_state(snap.bodies_states[body])


## This is the # of frames since the last input was recieved. We set it to 0 after recieving an input, each frame that follows that input is our latest frame, making it relative to the last time inputs were sent, instead of a global number. The same is happening on the other end; when they send an input, they send it in terms of # of frames since we last sent an input.
var last_input_recieved : int = 0
var last_sent_input : Array = []

## This is the frame tracked by the Server used to do a total re-sync with the other side occasionally.
#var re_sync_frame : int = 0
#var re_sync_enabled : bool :
	#get:
		#return $GUI/Data/RESYNC.button_pressed

## This frame is the frame that we need to rollback to after recieving the other side's input
var rollback_frame : Snapshot
var rollback_needed : bool = false

## Networking (not Rollback)

var in_game : bool = false
## The cosmetic name of the player.
var player_name : String = ""
var other_player_name : String = ""

var player_1_ready : bool = false
var player_2_ready : bool = false

var player_1_weapons : Array[String] = ["basic_weapon"]
var player_2_weapons : Array[String] = ["basic_weapon"]

## Host a lobby
func create_game() -> void:
	player_name = $GUI/Join/Lobby/SetName.text
	var peer = ENetMultiplayerPeer.new()
	var port : int = int($GUI/Join/Lobby/Port.text)
	if port < 1024 or port > 65535: # Checks the validity of the port. Below 1024 is privleged (not doable) stuff
		port = 7777
	peer.create_server(port,1)
	multiplayer.multiplayer_peer = peer
	$GUI/Join/Lobby.hide()
	$GUI/Join/Game.show()
	$GUI/Join/Game.made_lobby(player_name)
	## TODO: Use upnp to auto-port forward
	var upnp = UPNP.new()
	upnp.discover()
	upnp.add_port_mapping(port)
	$GUI/Data/IP.text = "IP: " + str(upnp.query_external_address()) + ":" + str(port)

## Un-ready ourselves when a client joins our lobby.
func peer_connected(_id:int=0) -> void:
	player_1_ready = false
	$GUI/Join/Game.unready(1)

## Join a lobby
func join_game() -> void:
	player_name = $GUI/Join/Lobby/SetName.text
	var IP_address : String = $GUI/Join/Lobby/IP.text
	if IP_address == "":
		IP_address = "127.0.0.1:4444"
	var peer = ENetMultiplayerPeer.new()
	var seperate := IP_address.split(":")
	if seperate.size() != 2:
		push_error("Tried to join a game, but the IP address was formatted incorrectly!")
		return
	var ip : String = seperate[0]
	var port : int = int(seperate[1])
	peer.create_client(ip, port)
	multiplayer.multiplayer_peer = peer

func join_connected(_id:int=0) -> void:
	$GUI/Join/Lobby.hide()
	$GUI/Join/Game.show()
	## Going to Server
	$GUI/Join/Game.lobby_joined.rpc(player_name)
	

## Called from Server to Client from gui_manager.gd to sync the lobbies
func join_lob(joiner:String) -> void:
	## Going to Server from Client
	$GUI/Join/Game.join_lobby.rpc(joiner, player_name)

func ready_up() -> void:
	is_ready.rpc()
	if multiplayer.is_server():
		$GUI/Join/Game.is_ready(1)
		player_1_ready = true
	else:
		$GUI/Join/Game.is_ready(2)
		player_2_ready = true
	if player_1_ready and player_2_ready and multiplayer.is_server():
		start_game.rpc()

## This calls on the other client, so we always know it was the other person that readied when this code runs.
@rpc("any_peer", "call_remote", "reliable", 0)
func is_ready() -> void:
	if multiplayer.is_server():
		$GUI/Join/Game.is_ready(2)
		player_2_ready = true
	else:
		$GUI/Join/Game.is_ready(1)
		player_1_ready = true
	if player_1_ready and player_2_ready and multiplayer.is_server():
		start_game.rpc()


## TODO: Implement a scalable system of implementing weapons that is NOT hard coded in.
const chara := preload("res://Weapons/BasePlayer/character.tscn")
const basic_weapon := preload("res://Weapons/BasicWeapon/weapon.tscn")

@rpc("authority", "call_local", "reliable", 0)
func start_game() -> void:
	$GUI/Join.hide()
	# Initialize Characters
	get_weapons.rpc()
	var character1 := chara.instantiate()
	character1.health = character1.max_health
	character1.team = 1
	for weapon in player_1_weapons:
		var wp := basic_weapon.instantiate()
		wp.character = character1
		print(wp.character)
		character1.add_child(wp)
		wp.action_finished.connect(character1.action_ended)
		wp.body_modified.connect(queue_body_modification)
	## Puts them at an arbitrary place on the battlefield
	character1.position = Vector2(-328, 626)
	add_child(character1)
	var character2 := chara.instantiate()
	character2.health = character2.max_health
	character2.team = 2
	for weapon in player_2_weapons:
		var wp := basic_weapon.instantiate()
		wp.character = character2
		print(wp.character)
		character2.add_child(wp)
		wp.action_finished.connect(character2.action_ended)
		wp.body_modified.connect(queue_body_modification)
	character2.position = Vector2(535, 626)
	add_child(character2)
	if multiplayer.is_server():
		PLAYER = character1
		ENEMY = character2
	else:
		PLAYER = character2
		ENEMY = character1
	_update_bodies()
	$Viewer.enabled = true
	# Start Game Countdown Here
	last_input_recieved = 0
	in_game = true

@rpc("any_peer", "call_remote", "reliable", 0)
func get_weapons() -> void:
	if multiplayer.is_server():
		send_weapons.rpc($GUI/Join/Game/Player1/WeaponSelection.get_weapons())
		return
	send_weapons.rpc($GUI/Join/Game/Player2/WeaponSelection.get_weapons())

@rpc("any_peer", "call_remote", "reliable", 0)
func send_weapons(weapons:Array[String]) -> void:
	# Get character weapons, then set them
	if multiplayer.is_server():
		player_2_weapons = weapons
		return
	player_1_weapons = weapons

### Sends a frame-sync that is basically a confirmation that "hey! we're still here, just not sending input!"
#@rpc("any_peer", "call_remote", "reliable", 1)
#func sync_inputs(frame:int) -> void:
	##print("Syncing Frames! ", frame, " Us: ", last_input_recieved)
	#$GUI/Data/FRAMES.text = "Frame Discrepancy: " + str(last_input_recieved - frame) + " (We're ahead if +)"
	### Essentially, by recieving this, we know they aren't doing anything up to this frame.
	#if frame > last_input_recieved:
		#snapshots = []
	#for future in future_inputs:
		#future.frame -= last_input_recieved
	#last_input_recieved = 0
	#
	#return

## Used to check if a resync has been requested.
var re_sync_requested : bool = false
signal resync_successful

func request_full_resync() -> void:
	if multiplayer.is_server():
		re_sync_requested = true
		return
	resync_request.rpc()

@rpc("any_peer","call_remote","reliable", 1)
func resync_request() -> void:
	if not multiplayer.is_server():
		re_sync_requested = true

@rpc("authority", "call_remote", "reliable", 1)
func full_resync(body_list:Array, body_states:Array, input_one:Array) -> void:
	last_input_recieved = 0
	send_inputs.rpc(get_player_inputs(), last_input_recieved)
	print("Performing a total resync!")
	snapshots = []
	future_inputs = []
	var new_state : Snapshot = Snapshot.new()
	new_state.bodies_list.assign(body_list.map(get_node))
	new_state.bodies_states.assign(body_states)
	new_state.input_one.assign(input_one)
	rollback_frame = new_state
	rollback_needed = true
	resync_success.rpc()
	return

@rpc("any_peer", "call_remote", "reliable", 1)
func resync_success() -> void:
	snapshots = []
	future_inputs = []
	last_input_recieved = 0
	resync_successful.emit()

@rpc("any_peer", "call_remote", "reliable", 1)
func check_sync(last_seen_input:Array, frame:int) -> void:
	if last_seen_input != last_sent_input:
		request_full_resync()

## 'frame' is the number of frames they've simulated since we recieved their last input
## at this point, last_input_recieved is our # of frames we've simulated since we recieved their last input

@rpc("any_peer", "call_remote", "reliable", 1)
func send_inputs(inputs:Array, frame:int) -> void:
	$GUI/Data/FRAMES.text = "Frame Discrepancy: " + str(last_input_recieved - frame) + " (We're ahead if +)"
	var current_frame : int = last_input_recieved
	last_input_recieved = 0
	## If frame is smaller, then they are in the past.
	if (frame < last_input_recieved):
		print("Rollback will be needed!")
		rollback_needed = true
		for snap in snapshots.size():
			if snapshots[snap].frame == frame:
				snapshots[snap].input_two = inputs
				snapshots[snap].input_two_recieved = true
				rollback_frame = snapshots[snap]
			future_inputs = []
			if snapshots[snap].frame > frame:
				@warning_ignore("confusable_local_declaration")
				var future_event : Snapshot = Snapshot.new()
				## Shift the frame by # of frames already past. We use our own recordings of the past and save them as "future" events, so as we resimulating back into our present, we repeat any inputs we already pressed.
				future_event.frame = snapshots[snap].frame - frame
				future_event.input_one = snapshots[snap].input_one
				future_inputs.append(future_event)
		# As we've recieved input and converted all snapshots that are in the future, we can empty the saved snapshots.
		snapshots = []
		return
	## If frame is bigger/equal, they are in the future/present
	var future_event : Snapshot = Snapshot.new()
	future_event.frame = frame
	future_event.input_two = inputs
	future_event.input_two_recieved = true
	print("They're in the future! # of Frames until: ", frame - current_frame)
	# We delete all snapshots, as our opponent is ahead of us, so there's no need to roll back before this point.
	snapshots = []
	future_inputs.append(future_event)
	## Update all the future_inputs by the # of frames we moved forward
	for future in future_inputs:
		future.frame -= current_frame

## Information that needs to be sent (and back)
## Initalization (game start-ish)
## Sync frames, so that both sides are running on the same frame counters.
## We should keep notifying the other what our current frame is, which lets us know how far back we need to track the rollback frames.

## Each Frame;
## If input[1] is same as previous, and action = "" and jump = false, then skip. Do not send a packet.
## When the above conditions are not true however, we must send:
## Input data: the action "", the change in movement, or the jump.
## Frame data: The frame that this action was pressed/executed.

## When we recieve this data, we rollback to the frame that we recieved the data, then re-execute it with the new inputs.
## ^ The rollback code.

## Assuming that each client is calculating everything identically, that should be all the data needed.
