# NET: server-auth
class_name TrashPiece
extends RigidBody3D
## One bag, box, tire or sofa. Rides frozen inside its dumpster until it is thrown out.

enum State { IN_DUMPSTER, FLYING, IN_HOPPER, PACKED, LITTER, TIPPED }

const LB_TO_KG := 0.4536

var kind := ""
var pounds := 0.0
var state := State.IN_DUMPSTER
var stuck := false
## Fork tilt (radians) at which this piece slides out.
var release_tilt := 0.0
## Extra seconds it clings on after that, so a load pours instead of vanishing at once.
var pour_delay := 0.0
var hopper_time := 0.0
var ground_time := 0.0
var air_time := 0.0
var _shape: CollisionShape3D


static func create(piece_kind: String, data: Dictionary) -> TrashPiece:
	var piece := TrashPiece.new()
	piece.kind = piece_kind
	piece.pounds = data["lb"]
	piece.mass = maxf(4.0, piece.pounds * LB_TO_KG)
	piece.collision_layer = 0
	piece.collision_mask = 0
	piece.freeze = true
	piece.angular_damp = 1.2
	piece.linear_damp = 0.05
	var visual := BlockKit.model(data["model"])
	visual.position.y = -float(data["center_y"])
	piece.add_child(visual)
	var box := BoxShape3D.new()
	box.size = GameData.vec3(data["size"]) * 0.85
	piece._shape = CollisionShape3D.new()
	piece._shape.shape = box
	piece.add_child(piece._shape)
	var surface := PhysicsMaterial.new()
	surface.friction = 0.7
	surface.bounce = 0.08
	piece.physics_material_override = surface
	piece.contact_monitor = true
	piece.max_contacts_reported = 1
	return piece


func throw_into(world: Node3D, velocity: Vector3, spin: Vector3) -> void:
	reparent(world, true)
	state = State.FLYING
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	freeze = false
	linear_velocity = velocity
	angular_velocity = spin
