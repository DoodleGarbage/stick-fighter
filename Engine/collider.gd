extends Area2D

class_name Collider



## AttackData must not overlap; the earliest active one is used to determine damage and push forces.
@export var attack_data : AttackData
## Whether or not this collider has already hit.
var triggered : bool = false
