extends Resource

class_name Snapshot

## This is the frame that this snapshot was created for. We can't reasonably track every single frame, so we keep the counter here.
var frame : int = 0
## The list of bodies and their associated state, stored as dictionary.
var bodies_list : Array[PhysicsBody] = []
var bodies_states : Array[Dictionary] = []
## The inputs of both players on this frame. Input 2 will be empty until recieving the other player's 
var input_one : Array = []
var input_two_recieved : bool = false
var input_two : Array = []

### The modifications that were made to bodies in this frame from collisions (such as actions)
#var queued_body_modifiers : Array[Dictionary] = []
