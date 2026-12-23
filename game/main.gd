# NET: local-only
## Entry scene. Opens straight into the playable alley until the lobby exists (M0.5).
extends Node3D


func _ready() -> void:
	print("Curb Works booted. Physics tick: %d Hz" % Engine.physics_ticks_per_second)
	add_child(AlleySlice.new())
