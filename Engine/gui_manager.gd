extends HBoxContainer

func made_lobby(player_name:String) -> void:
	reset_lobby()
	$Player1/PlayerData.text = player_name
	$Player1/Select.show()
	$Player1/WeaponSelection.show()
	$Player1/Confirm.show()
	

@rpc("any_peer", "call_remote", "reliable", 0)
func join_lobby(player_name:String, host_player_name : String) -> void:
	reset_lobby()
	$Player1/PlayerData.text = host_player_name
	$Player2/PlayerData.text = player_name
	$Player2/Select.show()
	$Player2/WeaponSelection.show()
	$Player2/Confirm.show()

## Called from Client to Server
signal join_lob(joiner:String)
@rpc("any_peer", "call_remote", "reliable", 0)
func lobby_joined(player_joined:String) -> void:
	## Going from Server to Client
	join_lob.emit(player_joined)
	#join_lobby(player_joined, get_parent().player_name)
	$Player2/PlayerData.text = player_joined

func reset_lobby() -> void:
	$Player1/PlayerData.text = "Waiting For Player"
	$Player1/Select.hide()
	$Player1/WeaponSelection.hide()
	$Player1/Confirm.hide()
	$Player1/Wait.show()
	$Player1/Ready.hide()
	$Player2/PlayerData.text = "Waiting For Player"
	$Player2/Select.hide()
	$Player2/WeaponSelection.hide()
	$Player2/Confirm.hide()
	$Player2/Wait.show()
	$Player2/Ready.hide()

func is_ready(who:int) -> void:
	match(who):
		1:
			$Player1/Wait.hide()
			$Player1/Ready.show()
		2:
			$Player2/Wait.hide()
			$Player2/Ready.show()

func unready(who:int) -> void:
	match(who):
		1:
			$Player1/Wait.show()
			$Player1/Ready.hide()
		2:
			$Player2/Wait.show()
			$Player2/Ready.hide()
