extends RefCounted

const Layout = preload("res://scripts/gameplay/layout.gd")
# Town drifts: centre XZ, radii XZ and peak in metres.
const BANKS := [
	[4.9,14.4,3.8,2.7,1.24],[3.3,15.7,2.7,1.8,.53],
	[-5.7,13.8,4.8,2.8,1.6],[-3.4,12.7,2.8,1.8,.62],
	[-7.8,5.,3.8,4.6,1.17],[7.,5.6,4.6,3.8,1.52],
	[4.,3.3,2.9,1.7,.58],[-4.,4.,2.8,2.2,.65],
	[1.,-7.3,6.,3.,1.4],[-6.,-15.,4.,6.,2.45],
	[17.,14.,8.,5.,2.9],[-18.,-8.,6.,7.,3.1],
	[-17.,13.,6.,8.,2.5],[18.,-14.,7.,8.,3.4],
	[0.,19.5,5.,2.,.65],[8.,-20.,6.,4.,1.8]]
static var grids: Dictionary = {}

static func raw(x: float,z: float) -> float:
	var edge := maxf(absf(x),absf(z))
	if edge<=26.:
		var h := 0.
		for bank: Array in BANKS:
			var a: float = (x-bank[0])/bank[2]
			var b: float = (z-bank[1])/bank[3]
			var t := maxf(0.,1.-a*a-b*b)
			h += t*t*float(bank[4])
		return h*(1.+.055*sin(x*2.+z)*cos(z*2.))*(1.-smoothstep(24.,26.,edge))
	var p := Vector2(x,z)
	var mask := smoothstep(26.,44.,edge)*smoothstep(4.,15.,minf(absf(x),absf(z)))
	mask *= smoothstep(29.,42.,p.distance_to(Layout.LAKE))
	for v: Vector2 in Layout.CENTRES:
		var d := (v-p).abs()
		mask *= smoothstep(0.,14.,maxf(d.x-25.,d.y-18.))
	var rolling := .5+.26*sin(.095*x+.7*cos(.14*z))+.24*cos(.123*z-.038*x)
	return mask*(6.4*rolling*rolling+.32*(1.+sin(.47*x)*cos(.44*z)))

static func grid(town: bool) -> PackedFloat32Array:
	if not grids.has(town):
		var values := PackedFloat32Array()
		var n := 104 if town else 130
		var cell := .25 if town else 2.
		for j in range(-n,n+1):
			for i in range(-n,n+1):
				values.append(raw(i*cell,j*cell))
		grids[town] = values
	return grids[town]

# Sample the same diagonal used by the rendered triangles.
static func height(p: Vector3) -> float:
	var town := maxf(absf(p.x),absf(p.z))<26.
	var n := 104 if town else 130
	var stride := n*2+1
	var data := grid(town)
	var uv := (Vector2(p.x,p.z)/(.25 if town else 2.)+Vector2.ONE*n).clampf(0.,2.*n-.001)
	var k := floori(uv.x)+floori(uv.y)*stride
	var f := uv-uv.floor()
	if f.x+f.y<=1.:
		return data[k]*(1.-f.x-f.y)+data[k+1]*f.x+data[k+stride]*f.y
	return data[k+stride+1]*(f.x+f.y-1.)+data[k+1]*(1.-f.y)+data[k+stride]*(1.-f.x)

static func depth(h: float,ride: int) -> float:
	return smoothstep(0.,1.25,h)*(.06 if ride==1 else (.2 if ride==2 else .43))
