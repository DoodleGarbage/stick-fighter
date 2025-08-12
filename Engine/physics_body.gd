@abstract extends CharacterBody2D

## This class implements basic physics data.
class_name PhysicsBody

## The acceleration of the character downwards gained each second.
var GRAVITY : float = 540
## The velocity the body gains each frame.
var movement_speed : float = 300.0
## The maxmimum speed the body can accelerate up to from movement.
var movement_speed_max : float = 1200.0
## The velocity of jumps
var jump_speed : float = 2000
## An Axis, like Input.get_axis. 1 is facing right, -1 is facing left, and 0 defaults (typically right)
var facing : int = 1 :
	set(value):
		scale.x = scale.y * sign(value)
		facing = value

func update_visuals() -> void:
	pass
	#if sign(velocity.x) != 0:
		#scale.x = scale.y * sign(velocity.x)
		#facing *= -1
