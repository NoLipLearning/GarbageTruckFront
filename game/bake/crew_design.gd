# NET: local-only
class_name CrewDesign
extends RefCounted
## The four crew members with junk for heads, all original (docs/CHARACTERS.md).
## They stand on y = 0, face -Z and are about as tall as a dumpster.
## Only the baker uses this: run bake/bake_cubes.gd after a change.

enum Who { LOU, MAE, DRE, GUS }

const PANTS: Array[Color] = [Color(0.20, 0.30, 0.62), Color(0.45, 0.24, 0.55), Color(0.24, 0.26, 0.32), Color(0.45, 0.36, 0.24)]
const VEST := Color(1.0, 0.50, 0.08)
const LIME := Color(0.86, 0.98, 0.32)
const WHITE := Color(0.99, 0.99, 0.97)
const INK := Color(0.10, 0.10, 0.13)
const HAIR := Color(0.55, 0.25, 0.12)
const KEPI := Color(0.18, 0.30, 0.62)
const GOLD := Color(1.0, 0.80, 0.25)


## Every box of one crew member: [node, size, middle, colour, turn].
static func parts(who: Who, seated := false) -> Array:
	var out: Array = []
	_junk(out, who, seated)
	return out


static func _b(parts: Array, size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> void:
	parts.append(["", size, at, color, turn])


## Two eyes that never agree on where to look.
static func _eyes(parts: Array, y: float, z: float, apart: float, big := 0.24, uneven := 0.8) -> void:
	for side: float in [-1.0, 1.0]:
		var size := big if side < 0 else big * uneven
		_b(parts, Vector3(size, size, 0.12), Vector3(side * apart, y, z), WHITE)
		_b(parts, Vector3(size * 0.42, size * 0.42, 0.06), Vector3(side * apart + size * 0.16 * -side, y + size * (0.14 if side < 0 else -0.16), z - 0.08), INK)


static func _kepi(parts: Array, y: float, wide: float, lean := 0.0) -> void:
	_b(parts, Vector3(wide, wide * 0.42, wide), Vector3(lean, y + wide * 0.2, 0), KEPI)
	_b(parts, Vector3(wide * 1.04, 0.07, wide * 1.04), Vector3(lean, y + 0.05, 0), GOLD)
	_b(parts, Vector3(wide * 0.86, wide * 0.3, wide * 0.8), Vector3(lean, y + wide * 0.5, -wide * 0.12), KEPI, Vector3(-0.25, 0, 0))
	_b(parts, Vector3(wide * 0.86, 0.06, wide * 0.42), Vector3(lean, y + 0.03, -wide * 0.62), INK, Vector3(-0.2, 0, 0))


## Vest, legs and arms. Returns the height of the neck.
static func _body(parts: Array, who: Who, seated: bool, wide: float, tall: float, leg: float, arm: float, skin: Color) -> float:
	var hip := 0.0 if seated else leg
	if not seated:
		for side: float in [-1.0, 1.0]:
			_b(parts, Vector3(wide * 0.34, leg, 0.24), Vector3(side * wide * 0.25, leg / 2, 0), PANTS[who])
			_b(parts, Vector3(wide * 0.4, 0.14, 0.42), Vector3(side * wide * 0.27, 0.07, -0.08), INK)
	_b(parts, Vector3(wide, tall, 0.4), Vector3(0, hip + tall / 2, 0), VEST)
	_b(parts, Vector3(wide * 1.03, 0.09, 0.42), Vector3(0, hip + tall * 0.35, 0), LIME)
	for side: float in [-1.0, 1.0]:
		_b(parts, Vector3(0.09, tall, 0.42), Vector3(side * wide * 0.3, hip + tall / 2, 0), LIME)
	var shoulder := hip + tall * 0.86
	for side: float in [-1.0, 1.0]:
		if seated:
			_b(parts, Vector3(0.14, 0.14, 0.7), Vector3(side * (wide / 2 + 0.03), shoulder - 0.12, -0.32), skin)
			_b(parts, Vector3(0.22, 0.2, 0.2), Vector3(side * (wide / 2), shoulder - 0.12, -0.7), WHITE)
		else:
			var up := side > 0 and who in [Who.LOU, Who.DRE]
			_b(parts, Vector3(0.17, arm, 0.2), Vector3(side * (wide / 2 + 0.1 + (0.16 if up else 0.03)), shoulder + (arm / 2 - 0.08 if up else -arm / 2 + 0.08), 0), skin, Vector3(0, 0, -side * 0.4 if up else side * 0.12))
			_b(parts, Vector3(0.24, 0.24, 0.24), Vector3(side * (wide / 2 + 0.1 + (0.36 if up else 0.08)), shoulder + (arm if up else -arm + 0.08), 0), WHITE)
	return hip + tall


static func _junk(parts: Array, who: Who, seated: bool) -> void:
	var glove := Color(0.35, 0.38, 0.46)
	var y := _body(parts, who, seated, [0.66, 0.5, 0.62, 0.8][who], [0.6, 0.6, 0.65, 0.6][who], [0.42, 0.6, 0.55, 0.32][who], 0.6, glove)
	match who:
		Who.LOU:  # a dumpster whose lid is his mouth
			var green := Color(0.20, 0.62, 0.36)
			_b(parts, Vector3(1.15, 0.5, 0.8), Vector3(0, y + 0.27, 0), green)
			_b(parts, Vector3(1.25, 0.1, 0.9), Vector3(0, y + 0.54, 0), green.lightened(0.2))
			_b(parts, Vector3(0.98, 0.1, 0.6), Vector3(0, y + 0.58, -0.05), Color(0.45, 0.08, 0.12))
			_b(parts, Vector3(0.36, 0.07, 0.42), Vector3(0.1, y + 0.62, -0.38), Color(0.98, 0.45, 0.55), Vector3(-0.25, 0, 0))
			_b(parts, Vector3(1.18, 0.16, 0.85), Vector3(0, y + 0.93, 0.08), Color(0.22, 0.24, 0.30), Vector3(0.42, 0, 0))
			for side: float in [-1.0, 1.0]:
				_b(parts, Vector3(0.2, 0.16, 0.6), Vector3(side * 0.66, y + 0.3, 0), VEST)
				_b(parts, Vector3(0.44, 0.15, 0.12), Vector3(side * 0.23, y + 0.42, -0.45), HAIR)
			_eyes(parts, y + 1.34, -0.34, 0.24, 0.38, 0.8)
			_kepi(parts, y + 1.52, 0.56, 0.1)
		Who.MAE:  # a traffic cone
			var cone := Color(1.0, 0.45, 0.10)
			_b(parts, Vector3(1.0, 0.12, 1.0), Vector3(0, y + 0.06, 0), cone)
			for k in 6:
				var size := 0.74 - k * 0.11
				_b(parts, Vector3(size, 0.24, size), Vector3(0, y + 0.24 + k * 0.23, 0), WHITE if k in [2, 4] else cone)
			_eyes(parts, y + 0.56, -0.38, 0.17, 0.28, 1.0)
			for side: float in [-1.0, 1.0]:
				_b(parts, Vector3(0.3, 0.07, 0.14), Vector3(side * 0.18, y + 0.74, -0.4), INK, Vector3(0, 0, side * 0.35))
			_b(parts, Vector3(0.3, 0.12, 0.1), Vector3(0, y + 0.27, -0.4), Color(0.85, 0.14, 0.24))
		Who.DRE:  # a boom box
			_b(parts, Vector3(1.5, 0.8, 0.42), Vector3(0, y + 0.42, 0), Color(0.28, 0.30, 0.38))
			for side: float in [-1.0, 1.0]:
				_b(parts, Vector3(0.5, 0.5, 0.08), Vector3(side * 0.46, y + 0.44, -0.23), Color(0.78, 0.82, 0.88))
				_b(parts, Vector3(0.12, 0.3, 0.12), Vector3(side * 0.6, y + 0.95, 0), Color(0.78, 0.82, 0.88))
			_eyes(parts, y + 0.44, -0.29, 0.46, 0.38, 1.0)
			_b(parts, Vector3(0.36, 0.26, 0.08), Vector3(0, y + 0.3, -0.23), Color(0.9, 0.25, 0.35))
			for k in 4:
				_b(parts, Vector3(0.07, 0.12, 0.05), Vector3(-0.12 + k * 0.08, y + 0.3, -0.28), WHITE)
			_b(parts, Vector3(1.3, 0.12, 0.12), Vector3(0, y + 1.12, 0), Color(0.78, 0.82, 0.88))
			_b(parts, Vector3(0.06, 0.8, 0.06), Vector3(0.66, y + 1.2, 0.12), Color(0.9, 0.9, 0.95), Vector3(0, 0, -0.35))
		Who.GUS:  # an old toilet
			_b(parts, Vector3(0.6, 0.3, 0.6), Vector3(0, y + 0.15, 0), WHITE.darkened(0.06))
			_b(parts, Vector3(0.9, 0.34, 1.0), Vector3(0, y + 0.44, -0.12), WHITE)
			_b(parts, Vector3(0.96, 0.1, 1.06), Vector3(0, y + 0.65, -0.12), Color(0.55, 0.80, 0.95))
			_b(parts, Vector3(0.96, 0.95, 0.12), Vector3(0, y + 1.1, 0.24), Color(0.55, 0.80, 0.95))
			_b(parts, Vector3(1.0, 0.8, 0.36), Vector3(0, y + 1.05, 0.5), WHITE)
			_b(parts, Vector3(1.1, 0.12, 0.44), Vector3(0, y + 1.5, 0.5), WHITE)
			_eyes(parts, y + 1.2, 0.12, 0.24, 0.32, 0.8)
			_b(parts, Vector3(0.7, 0.14, 0.12), Vector3(0, y + 1.44, 0.14), Color(0.6, 0.6, 0.62), Vector3(0, 0, 0.1))
			_b(parts, Vector3(0.5, 0.12, 0.08), Vector3(0, y + 0.46, -0.65), Color(0.35, 0.12, 0.16))
