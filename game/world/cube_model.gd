# NET: local-only
class_name CubeModel
extends Resource
## A model made of little cubes, saved by bake/bake_cubes.gd.

## Metres per cube.
@export var cell := 0.0625
## {name, parent, at} for every node, parents first, plus {points, normals, tints, order}
## where there is something to draw. A tint's alpha says which paint it is (BlockKit.TAGS).
@export var parts: Array[Dictionary] = []
