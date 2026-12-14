extends RefCounted
## Dress the BSP's road polygons with render-only stones. The collision
## surface and the sandy bed underneath remain the original floor.
const ROW := .32
const PITCH := .5
const CELL := 2.
const CHUNK := 12.
var _patches := {}
var _chunks := {}
var _rng := RandomNumberGenerator.new()
var _gravel := RandomNumberGenerator.new()
var tufts := PackedVector3Array()

func _init():
	_gravel.seed = 198

# Area-weight the scatter so lightmap subdivision does not change density.
func scatter(points: PackedVector3Array):
	var a := points[0]
	for i in range(2,points.size()):
		var ab := points[i-1]-a
		var ac := points[i]-a
		var count := floori(ab.cross(ac).length()*.86 + _gravel.randf())
		for j in count:
			var u := sqrt(_gravel.randf())
			var base := a + ab.lerp(ac,_gravel.randf())*u
			var size := .014+.112*pow(_gravel.randf(),4.)
			if size>.08 and sin(base.x*1.1+base.z*.63)+cos(base.z*2.7-base.x*.71)>.48:
				tufts.append(base)
			var basis := Basis(Vector3.UP,_gravel.randf()*TAU)
			basis = basis.scaled_local(Vector3(size/PITCH,size*.42/.025,size*.78/ROW))
			var chunk := Vector2i((Vector2(base.x,base.z)/CHUNK).floor())
			_chunks.get_or_add(chunk,[]).append(Transform3D(basis,base))


# BSP lightmap cuts must not create artificial gaps across the road.
# Group coplanar pieces and index them by horizontal position.
func face(points: PackedVector3Array, normal: Vector3):
	var plane := Plane(normal,points[0])
	var key := Vector4(normal.x,normal.y,normal.z,plane.d).snapped(Vector4(.0001,.0001,.0001,.001))
	if not _patches.has(key):
		_patches[key] = {"plane":plane,"cells":{}}
	var cells: Dictionary = _patches[key].cells
	var poly := PackedVector2Array()
	var rect := Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
	for p in points:
		poly.append(Vector2(p.x,p.z))
		rect = rect.expand(poly[-1])
	for x in range(floori(rect.position.x/CELL),floori(rect.end.x/CELL)+1):
		for z in range(floori(rect.position.y/CELL),floori(rect.end.y/CELL)+1):
			cells.get_or_add(Vector2i(x,z),[]).append(poly)

func _inside(cells: Dictionary, p: Vector2) -> bool:
	for poly in cells.get(Vector2i((p/CELL).floor()),[]):
		if Geometry2D.is_point_in_polygon(p,poly): return true
	return false

func _lay(patch: Dictionary):
	var plane: Plane = patch.plane
	var cells: Dictionary = patch.cells
	var n := plane.normal
	# Lift both horizontal axes onto the actual slope, preserving the grid in XZ.
	var along := Vector3(1,-n.x/n.y,0)
	var across := Vector3(0,-n.z/n.y,1)
	for cell: Vector2i in cells:
		var start := Vector2(cell)*CELL
		for row in range(ceili(start.y/ROW),ceili((start.y+CELL)/ROW)):
			var z := row*ROW
			var shift := .25*(row%2) + .09*sin(row*2.7)
			for i in range(floori(start.x/PITCH)-1,ceili((start.x+CELL)/PITCH)+1):
				var left := i*PITCH+shift+.082*sin(i*7.9+row*1.7)
				var right := (i+1)*PITCH+shift+.082*sin((i+1)*7.9+row*1.7)
				var x := (left+right)*.5
				if x<start.x or x>=start.x+CELL: continue
				var center := Vector2(x,z)
				if not _inside(cells,center): continue
				var extent := Vector2((right-left)*.5,ROW*.5)
				var supported := true
				for sign2 in [Vector2.ONE,-Vector2.ONE,Vector2(1,-1),Vector2(-1,1)]:
					if not _inside(cells,center+extent*sign2):
						supported = false
						break
				if not supported: continue
				var edge := false
				for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					if not _inside(cells,center+dir*_rng.randf_range(.45,1.05)):
						edge = true
						break
				if edge and _rng.randf()<.23: continue
				var height := _rng.randf_range(.006,.016) if edge else _rng.randf_range(.016,.032)
				var base := along*x + across*z + Vector3.UP*(plane.d/n.y)
				var basis := Basis(along*((right-left-.006)/PITCH),Vector3.UP*(height/.025),across*((ROW-.006)/ROW))
				var xf := Transform3D(basis,base)
				var chunk := Vector2i((center/CHUNK).floor())
				_chunks.get_or_add(chunk,[]).append(xf)

# Octagonal rim with chipped corners, sinking just below the sand.
func _stone() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	mesh.set_uv(Vector2(1,0))
	var rim := [Vector2(-.43,-.5),Vector2(.44,-.5),Vector2(.5,-.4),Vector2(.5,.36),
		Vector2(.42,.5),Vector2(-.45,.5),Vector2(-.5,.42),Vector2(-.5,-.39)]
	for i in rim.size():
		var a: Vector2 = rim[i-1]
		var b: Vector2 = rim[i]
		var p := Vector3(a.x*.89,1.,a.y*.83)
		var q := Vector3(b.x*.89,1.,b.y*.83)
		var r := Vector3(a.x,-.14,a.y)
		var s := Vector3(b.x,-.14,b.y)
		for point in [Vector3.UP,p,q,p,r,q,q,r,s]:
			mesh.add_vertex(point*Vector3(PITCH,.025,ROW))
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()

func finish(parent: Node3D):
	_rng.seed = 451
	for patch in _patches.values(): _lay(patch)
	_patches.clear()
	var stone := _stone()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arena/ruins/masonry.gdshader")
	preload("res://arena/keep_materials.gd").configure(mat)
	mat.set_shader_parameter("embedded",true)
	parent.shelter.bind_material(mat)
	stone.surface_set_material(0,mat)
	var root := Node3D.new()
	root.name = "Cobbles"
	parent.add_child(root)
	for transforms: Array in _chunks.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = stone
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i,transforms[i])
			batch.set_instance_color(i,Color("a49b8f").darkened(_rng.randf_range(.0,.35)).srgb_to_linear())
		var section := MultiMeshInstance3D.new()
		section.multimesh = batch
		section.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(section)
	_chunks.clear()
