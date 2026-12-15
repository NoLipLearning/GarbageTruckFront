# NET: local-only
## Placeholder entry scene. Replaced by the lobby/menu in M0.5.
extends Node3D


func _ready() -> void:
	print("Curb Works booted. Physics tick: %d Hz" % Engine.physics_ticks_per_second)
