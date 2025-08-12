extends Resource

class_name AttackData

## The first frame that the collider is active. The minimum frame is 0, the starting frame. These frames will match perfectly with the frames of the AnimatedSprite.
@export var start_frame : int = 0
## The frame the collider is disabled. This should never be less than or equal to the start frame. All colliders are automatically disabled once the entire action has played.
@export var end_frame : int = 1
## How much damage is dealt when this collider hits.
@export var damage : int = 0
## The direction the target is pushed when the collider hits. This will be normalized. Positive X is to the front of the character, and negative x is to the back of the character. Up/down is +/- y. The force will be flipped if the character is flipped.
@export var push_direction : Vector2 = Vector2(0,0)
## How strong this collider pushes its targets
@export var push_force : float = 0.0
