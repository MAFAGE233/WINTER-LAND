extends RefCounted

const WORLD_SPAN := 500.
const ARENA_SPAN := 36.
const HOUSES := [Vector2(-10,-8),Vector2(-4,-13),Vector2(4,-14),Vector2(11,-9),Vector2(14,-2),Vector2(-15,0),Vector2(-12,8),Vector2(12,9),Vector2(-10,19),Vector2(9,20),Vector2(0,24)]
const BLOCKS := [Vector2(-6,0),Vector2(6,0),Vector2(0,5),Vector2(0,-5),Vector2(10,9),Vector2(-10,-9)]
const LAMPS := [Vector2(-5,9),Vector2(5,9),Vector2(-6,17),Vector2(6,17),Vector2(-6,-4),Vector2(6,-4)]
const LAKE := Vector2(70,-38)
const STANDS := [Vector2(-4,10),Vector2(4,10)]
const CENTRES := [Vector2(-85,-90),Vector2(90,85),Vector2(95,-130),Vector2(-100,95),Vector2(-185,-10),Vector2(175,-7),Vector2(0,175),Vector2(-15,-186)]

static func cabins() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for v: Vector2 in CENTRES:
		for side in [-1,1]:
			for j in range(-2,3):
				result.append(v+Vector2(j*10,side*13))
	return result

static func forest() -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 448
	var result: Array[Vector2] = []
	for i in 740:
		var v := Vector2(rng.randf_range(-246,246),rng.randf_range(-246,246))
		if v.length()<29 or absf(v.x)<6 or absf(v.y)<6 or v.distance_to(LAKE)<31: continue
		var ok := true
		for center: Vector2 in CENTRES:
			if v.distance_to(center)<33: ok = false
		if ok: result.append(v)
	return result

static func fits(p: Vector3, vehicle: int, obstacles: Array[Rect2]) -> bool:
	for r in obstacles:
		if r.grow(clearance(vehicle)).has_point(Vector2(p.x,p.z)): return false
	return true

static func clearance(vehicle: int) -> float:
	return [0.36,1.42,.77][vehicle]


static func walls(arena: bool) -> Array[Rect2]:
	var r: Array[Rect2] = []
	if arena:
		for p: Vector2 in BLOCKS:
			r.append(Rect2(p-Vector2(2,0.65),Vector2(4,1.3)))
	else:
		r.append(Rect2(-2.6,-2.6,5.2,5.2))
		for p: Vector2 in HOUSES:
			r.append(Rect2(p-Vector2(2.85,2.65),Vector2(5.7,5.3)))
		for p in cabins(): r.append(Rect2(p-Vector2(2.85,2.65),Vector2(5.7,5.3)))
		for p in forest(): r.append(Rect2(p-Vector2(.35,.35),Vector2(.7,.7)))
		for p: Vector2 in LAMPS:
			r.append(Rect2(p-Vector2(.16,.16),Vector2(.32,.32)))
	return r
