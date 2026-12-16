extends RefCounted
const Layout = preload("res://scripts/gameplay/layout.gd")
const Snow = preload("res://scripts/gameplay/snowfield.gd")
const STEP := 1.0/30
var p := Vector3.ZERO
var v := Vector3.ZERO
var move := Vector2.ZERO
var flags := 0
var yaw := 0.
var seq := 0
var arena := false
var ride := 0
var spirit := false
static var city_cells := {}
static var city_walls: Array[Rect2] = []
var walls: Array[Rect2]

func reset(location: Vector3, battle: bool) -> void:
	p = location
	arena = battle
	v = Vector3.ZERO
	move = Vector2.ZERO
	flags = 0
	ride = 0
	spirit = false
	p.y = maxf(p.y,ground())
	if battle:
		walls = Layout.walls(true)
		return
	if city_walls.is_empty():
		city_walls = Layout.walls(false)
		for obstacle in city_walls:
			var key := Vector2i((obstacle.get_center()/16.).floor())
			for dx in range(-1,2):
				for dz in range(-1,2):
					var cell := key+Vector2i(dx,dz)
					if not city_cells.has(cell): city_cells[cell] = []
					city_cells[cell].append(obstacle)
	walls = city_walls

func ground() -> float:
	if arena: return 0.
	var h := Snow.height(p)
	return h-Snow.depth(h,ride)

func grounded() -> bool:
	return p.y<=ground()+.015 and v.y<=0.

func change_ride(kind: int) -> bool:
	if arena or kind<0 or kind>2 or not grounded(): return false
	if not Layout.fits(p,kind,walls): return false
	ride = kind
	p.y = ground()
	v = Vector3.ZERO
	return true

func input(n: int, dir: Vector2, keys: int, angle: float) -> void:
	seq = n
	move = dir
	flags = keys
	yaw = angle

func step() -> void:
	var speed := 2.2 if flags&4 else (8. if flags&1 else 4.7)
	if ride!=0: speed = 23. if ride==1 else 13.
	elif spirit: speed *= 1.18
	var planted := grounded()
	if not arena and planted:
		speed *= 1.-.86*Snow.depth(Snow.height(p),ride)
	var target := Vector3(move.x,0,move.y)*speed
	if flags&8: target = Vector3.ZERO
	var slide := not arena and Vector2(p.x,p.z).distance_to(Layout.LAKE)<27
	var accel := 5. if slide else (16. if ride==1 else 32.)
	v.x = move_toward(v.x,target.x,STEP*accel)
	v.z = move_toward(v.z,target.z,STEP*accel)
	if flags&2 and planted and ride!=1:
		v.y = 7.
		planted = false
	flags &= ~2
	v.y -= 19.*STEP
	var limit := 16. if arena else 248.
	var nearby: Array = walls if arena else city_cells.get(Vector2i((Vector2(p.x,p.z)/16.).floor()),[])
	for axis in [0,2]:
		var before: float = p[axis]
		p[axis] = clampf(before+v[axis]*STEP,-limit,limit)
		for wall: Rect2 in nearby:
			if wall.grow(Layout.clearance(ride)).has_point(Vector2(p.x,p.z)):
				p[axis] = before
				v[axis] = 0.
				break
	var floor_y := ground()
	p.y += v.y*STEP
	if planted or p.y<=floor_y:
		p.y = floor_y
		v.y = 0.
