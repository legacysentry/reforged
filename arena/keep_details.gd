extends RefCounted
## Render-only masonry. All coordinates stay local to the same BSP mesh as keep.gdshader.
const STONE := 0
const CORNICE := 3
const WINDOW := 5
const BRONZE := 7
const IVY := 10
var _rng := RandomNumberGenerator.new()
const UP := Vector3.UP
const SPRING := 5.53 + .025 * 4.3
const SILL := 5.53 - .215 * 4.3

var _windows := {}
var _edges := {}
var _chips := RandomNumberGenerator.new()
var _mesh := SurfaceTool.new()
var _frame := Transform3D.IDENTITY
var _empty := true

func _init() -> void:
	_rng.seed = 589
	_chips.seed = 2901
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func face(points: PackedVector3Array, normal: Vector3, uv: PackedVector2Array, kind: int) -> void:
	if kind in [STONE,WINDOW] and absf(normal.y) < .001:
		_edge(points,normal)
	if kind not in [CORNICE, WINDOW] or absf(normal.y) > .001:
		return
	var right := UP.cross(normal)
	var left := 0
	var end := 0
	var bottom := points[0].y
	var top := bottom
	for i in points.size():
		if right.dot(points[i]) < right.dot(points[left]): left = i
		if right.dot(points[i]) > right.dot(points[end]): end = i
		top = maxf(top, points[i].y)
		bottom = minf(bottom, points[i].y)
	var width := right.dot(points[end] - points[left])
	if width < .001:
		return
	var origin := points[left] - UP * points[left].y
	_frame = Transform3D(Basis(right, UP, normal), origin)
	if kind == CORNICE:
		# Only dress high parapets. Leave ledges in the playable area unchanged.
		if bottom >= 7.99 and top - bottom > .45 and width > .12:
			_rect(0., bottom, width, bottom+.105, .092)
			_rect(0., top-.14, width, top, .13)
			if width > .7 and _rng.randf() < .62:
				_ivy(width,bottom)
		return

	# A BSP face can contain several repeats or only part of one. Rejoin
	# vertical splits using the center of the glass, including negative U.
	var u0 := uv[left].x
	var u1 := uv[end].x
	if is_equal_approx(u0, u1): return
	var scale := width / (u1 - u0)
	if absf(scale) < 1. or absf(scale) > 6.: return
	for tile in range(floori(minf(u0,u1)), ceili(maxf(u0,u1))):
		var x := (tile+.5-u0)*scale
		if x < -.001 or x > width+.001: continue
		var center := (origin + right*x).snapped(Vector3.ONE*.001)
		var key := Transform3D(_frame.basis, center)
		var span: Vector3 = _windows.get(key, Vector3(bottom,top,absf(scale)))
		_windows[key] = Vector3(minf(bottom,span.x),maxf(top,span.y),span.z)

# Join only paired vertical stone edges. The sign of the adjacent face's
# normal against the first wall's interior distinguishes a return from a recess.
func _edge(points: PackedVector3Array, normal: Vector3) -> void:
	var center := Vector3.ZERO
	for p in points: center += p
	center /= points.size()
	for i in points.size():
		var a := points[i-1]
		var b := points[i]
		if a.x!=b.x or a.z!=b.z or absf(a.y-b.y)<.22: continue
		# BSP splits the two sides at different heights. Intersect their spans.
		var key := Vector2(a.x,a.z).snapped(Vector2.ONE*.001)
		var lower := minf(a.y,b.y)
		var upper := maxf(a.y,b.y)
		if not _edges.has(key): _edges[key] = []
		for edge: Array in _edges[key]:
			var other: Vector3 = edge[0]
			if absf(other.dot(normal))>.01: continue
			var bottom := maxf(lower,edge[2])
			var top := minf(upper,edge[3])
			if top-bottom < .15: continue
			var along: Vector3 = edge[1]
			var width := minf(absf(normal.dot(along)),absf(other.dot(center-a)))
			if width < .12: continue
			var inward := normal.dot(along)>0.
			var axes := Basis(normal,UP,other)
			if axes.determinant()<0.: axes = Basis(other,UP,normal)
			_frame = Transform3D(axes,Vector3(a.x,0,a.z))
			_corner(bottom,top,width,inward)
		_edges[key].append([normal,center-a,lower,upper])

func _corner(bottom: float, top: float, width: float, inward: bool) -> void:
	_empty = false
	_mesh.set_uv2(Vector2(STONE,1))
	# Follow the courses in keep.gdshader, alternating long and short returns.
	for j in range(floori(bottom/.53),ceili(top/.53)):
		var low := maxf(bottom,j*.53)+.012
		var high := minf(top,(j+1)*.53)-.012
		if high-low<.09: continue
		var depth := _chips.randf_range(.032,.077)
		var long := minf(width,_chips.randf_range(.32,.54))
		var short := long*_chips.randf_range(.45,.72)
		var x := short if j%2 else long
		var z := long if j%2 else short
		var chip := depth*_chips.randf_range(.48,1.3)
		var rim: PackedVector2Array
		if inward:
			rim = [Vector2(-.006,-.006),Vector2(x,-.006),Vector2(x-chip,depth),
				Vector2(depth*1.5,depth*1.5),Vector2(depth,z-chip),Vector2(-.006,z)]
		else:
			rim = [Vector2(-x,-z),Vector2(depth-chip,-z),Vector2(depth,-z+chip),
				Vector2(depth,depth-chip),Vector2(depth-chip,depth),Vector2(-x+chip,depth),Vector2(-x,depth-chip)]
		var base := PackedVector3Array()
		var cap := PackedVector3Array()
		for q in rim:
			base.append(Vector3(q.x,low,q.y))
			cap.append(Vector3(q.x,high-_chips.randf_range(0.,.026),q.y))
		for k in rim.size():
			_quad(base[k-1],cap[k-1],cap[k],base[k])
		for k in range(2,rim.size()):
			_mesh.set_normal(UP)
			for p in [cap[0],cap[k-1],cap[k]]: _mesh.add_vertex(_frame*p)
			_mesh.set_normal(-UP)
			for p in [base[0],base[k],base[k-1]]: _mesh.add_vertex(_frame*p)

# Drape small clusters down the wall from the projecting upper ledge.
func _ivy(width: float, y: float):
	_mesh.set_uv2(Vector2(IVY,0))
	var center := _rng.randf_range(.32,width-.32)
	for i in 9:
		var x := center + (i-4)*.105
		if x < .09 or x > width-.09: continue
		var p := Vector3(x,y+.07,.11)
		var count := _rng.randi_range(8,24) - absi(i-4)
		for j in count:
			var next := p + Vector3(_rng.randf_range(-.034,.034),-.085,0.)
			var stem := Vector3.RIGHT*.012
			_quad(next,next+stem,p+stem,p)
			var dx := _rng.randf_range(.075,.17)*(-1 if j%2 else 1)
			var d := Vector3(dx,-.15,_rng.randf_range(.018,.1))
			var w := Vector3(-d.y,d.x,0)*_rng.randf_range(.28,.62)
			_quad(p,p+d*.39-w,p+d,p+d*.39+w)
			p = next

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_mesh.set_normal(_frame.basis * (b-a).cross(c-a).normalized())
	for p in [a,c,b,a,d,c]:
		_mesh.set_uv(Vector2(p.x,p.y))
		_mesh.add_vertex(_frame*p)

# CCW outlines in facade space, extruded from just inside the original wall.
func _stone(outline: PackedVector2Array, depth: float, kind := STONE) -> void:
	_empty = false
	_mesh.set_uv2(Vector2(kind,0))
	var bevel := minf(.023,depth*.24)
	var base := PackedVector3Array()
	var edge := PackedVector3Array()
	var front := PackedVector3Array()
	for i in 4:
		var a := outline[i]
		var inset := a + bevel*((outline[i-1]-a).normalized()+(outline[(i+1)%4]-a).normalized())
		base.append(Vector3(a.x,a.y,-.006))
		edge.append(Vector3(a.x,a.y,depth-bevel))
		front.append(Vector3(inset.x,inset.y,depth))
	for i in 4:
		_quad(base[i-1], base[i], edge[i], edge[i-1])
		_quad(edge[i-1], edge[i], front[i], front[i-1])
	_quad(front[0],front[1],front[2],front[3])

func _rect(left:float,bottom:float,right:float,top:float,depth:float,kind:=STONE) -> void:
	_stone([Vector2(left,bottom),Vector2(right,bottom),Vector2(right,top),Vector2(left,top)],depth,kind)

# The pointed arch in keep.gdshader is the intersection of two offset ellipses.
func _arc(scale:float, t:float, outer:bool) -> Vector2:
	var radius := .375 if outer else .18 + .135
	var angle := t*acos(.135/radius)
	return Vector2((radius*cos(angle)-.135)*scale,SPRING + sin(angle)*radius*4.3/1.6)

func _window(span:Vector3) -> void:
	if span.x > SILL or span.y < SPRING+.75: return
	var w := .18*span.z
	var outer := .24*span.z
	_rect(-outer-.08,SILL-.16,outer+.08,SILL,.21)
	_rect(-outer,SILL-.24,outer,SILL-.16,.12)
	for side in [-1,1]:
		var lo := w if side==1 else -outer
		for i in 4:
			var y := lerpf(SILL,SPRING,i*.25)
			_rect(lo,y+.004,lo+outer-w,y+(SPRING-SILL)*.25-.004,.145+.012*(i%2))
		for i in 5:
			var t0 := i*.2+.004
			var t1 := (i+1)*.2-.004
			var stone := PackedVector2Array([_arc(span.z,t0,false),_arc(span.z,t0,true),
				_arc(span.z,t1,true),_arc(span.z,t1,false)])
			if side < 0:
				for k in 4: stone[k].x *= -1.
				stone.reverse()
			_stone(stone,.15+.018*(i%2))
	_rect(-.034,SILL,.034,SPRING+.69,.042,BRONZE)
	var bar := 5.53-.056*4.3
	_rect(-w,bar-.035,w,bar+.035,.052,BRONZE)

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
	for key: Transform3D in _windows:
		_frame = key
		_window(_windows[key])
	_windows.clear()
	_edges.clear()
	if _empty: return
	_mesh.index()
	_mesh.set_material(mat)
	var details := MeshInstance3D.new()
	details.name = "Masonry"
	details.layers|=preload("res://arena/wall_marks.gd").WALL_LAYER
	details.mesh = _mesh.commit()
	parent.add_child(details)
	_mesh.clear()
