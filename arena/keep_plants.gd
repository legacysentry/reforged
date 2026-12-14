extends RefCounted
## Only the shared BSP edge of a visible floor and a stone wall can grow
## plants. The wall normal points into the room, the floor fixes the height.
const UP := Vector3.UP
const STONE := 0
const PAVING := 1
const PATH := 9
const MAX_CLUMPS := 1800

var rng := RandomNumberGenerator.new()
var _walls := {}
var _floors := {}

func face(points: PackedVector3Array, normal: Vector3, _uv: PackedVector2Array, kind: int) -> void:
	var wall := kind == STONE and absf(normal.y) < .01
	var floor_face := kind in [PAVING, PATH] and normal.y >= .95
	if not wall and not floor_face:
		return
	var polygon := PackedVector2Array()
	if floor_face:
		for p in points:
			polygon.append(Vector2(p.x, p.z))
	for i in points.size():
		var a := points[i-1]
		var b := points[i]
		var span := b-a
		if span.length_squared() < .36 or absf(span.y) > .32*span.length():
			continue
		var edge := [a,b] if a < b else [b,a]
		if wall:
			_walls[edge] = normal
		else:
			_floors[edge] = [polygon,normal]

const PBR := "res://arena/ruins/pbr/"

# UV rectangles are in 256ths of the source atlas. Only the bottom rows
# contain full grass clumps. Fern fronds bend outwards in four segments.
func plant(strip:SurfaceTool, base:Vector3, dir:Vector3, height:float, fern:bool):
	var rect := Rect2(53,193,70,35) if rng.randf()<.5 else Rect2(149,194,61,24)
	if fern: rect = Rect2(77,4,43,194)
	var steps := 4 if fern else 1
	var width := height*(.14 if fern else .87)
	var across := UP.cross(dir)
	var tint := Color(.95,1.,.8)*rng.randf_range(.76,1.1)
	tint.a = 1.
	for j in steps:
		for corner in [0,1,2,2,1,3]:
			var t := float(j+int(corner/2))/steps
			var edge:int = corner%2
			var pos := base+UP*(height*t-.018)
			if fern: pos += height*(dir*t*t-UP*.48*t*t)
			var uv := rect.position+rect.size*Vector2(edge,1.-t)
			strip.set_uv(uv/256.)
			strip.set_color(tint)
			strip.set_normal((dir+UP*(.48+1.6*t if fern else .68)).normalized())
			strip.add_vertex(pos+across*width*(edge*2.-1.))

func finish(parent: Node3D, tufts: PackedVector3Array) -> void:
	var grass := SurfaceTool.new()
	var ferns := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	ferns.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed = 451
	var count := 0
	var fern_count := 0
	for edge in _walls:
		if count >= MAX_CLUMPS: break
		if not _floors.has(edge): continue
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var wall: Vector3 = _walls[edge]
		var polygon: PackedVector2Array = _floors[edge][0]
		var ground: Vector3 = _floors[edge][1]
		var length := a.distance_to(b)
		var d := rng.randf_range(.17,.48)
		while d < length-.16 and count < MAX_CLUMPS:
			var offset := wall * rng.randf_range(.095,.33)
			offset.y -= offset.dot(ground)/ground.y
			var base := a.lerp(b, d/length) + offset
			d += rng.randf_range(.14,.36)
			if rng.randf() < .15:
				d += rng.randf_range(.35,1.2)
			if not Geometry2D.is_point_in_polygon(Vector2(base.x,base.z), polygon):
				continue
			var height := rng.randf_range(.09,.24)
			var angle := rng.randf_range(0,TAU)
			for j in 2:
				plant(grass,base,Vector3.RIGHT.rotated(UP,angle+j*PI*.5),height,false)
			count += 1
			if rng.randf() < .17:
				for j in 7:
					var direction := wall.rotated(UP, rng.randf_range(-1.85,1.85))
					plant(ferns,base,direction,rng.randf_range(.19,.42),true)
				fern_count += 1
	# Small, sparse tufts on the sandy shoulders share the wall-grass batch.
	for base in tufts:
		if count >= MAX_CLUMPS: break
		var height := rng.randf_range(.085,.18)
		var heading := rng.randf_range(0,TAU)
		for j in 3:
			plant(grass,base,Vector3.RIGHT.rotated(UP,heading+j*PI/3.),height,false)
		count += 1
	if count > 0:
		batch(parent,grass,"grass_medium_01")
	if fern_count > 0:
		batch(parent,ferns,"fern_02")
	_walls.clear()
	_floors.clear()

func batch(parent: Node3D, strip: SurfaceTool, asset: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arena/ruins/foliage.gdshader")
	var base := PBR+asset+"_"
	const MAPS = {"diffuse":"diff","normal_gl":"nor_gl","arm":"arm","mask":"alpha"}
	for name in MAPS:
		var suffix: String = MAPS[name]
		mat.set_shader_parameter(name,load(base+suffix+"_1k.jpg"))
	strip.index()
	strip.generate_tangents()
	strip.set_material(mat)
	var plants := MeshInstance3D.new()
	plants.name = asset
	plants.mesh = strip.commit()
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plants)
