extends RefCounted
## Rasterize visible BSP ceilings once. Each horizontal slice stores the
## fraction of sky blocked above it, so a walkable roof stays sunlit.
const CELL := .4
const STEP := .2
var origin: Vector3
var size: Vector3i
var texture := ImageTexture3D.new()
var _heights := PackedFloat32Array()

func setup(bounds: AABB) -> void:
	origin = bounds.position - Vector3.ONE * 2.
	size = Vector3i(((bounds.size + Vector3.ONE * 4.) / Vector3(CELL,STEP,CELL)).ceil())
	size.x = (size.x+3) & ~3
	size.z = (size.z+3) & ~3
	_heights.resize(size.x * size.z)
	_heights.fill(-INF)

func ceiling(points: PackedVector3Array, normal: Vector3) -> void:
	var polygon := PackedVector2Array()
	var rect := Rect2()
	for p in points:
		var uv := Vector2(p.x-origin.x,p.z-origin.z)/CELL
		rect = Rect2(uv,Vector2.ZERO) if polygon.is_empty() else rect.expand(uv)
		polygon.append(uv)
	for z in range(maxi(0,floori(rect.position.y)),mini(size.z,ceili(rect.end.y))):
		for x in range(maxi(0,floori(rect.position.x)),mini(size.x,ceili(rect.end.x))):
			var uv := Vector2(x+.5,z+.5)
			if not Geometry2D.is_point_in_polygon(uv,polygon): continue
			var p := origin + Vector3(uv.x,0,uv.y)*CELL
			var height := p.y + normal.dot(points[0]-p)/normal.y
			var i := z*size.x+x
			_heights[i] = maxf(_heights[i],height)

func covered(p: Vector3) -> bool:
	var x := floori((p.x-origin.x)/CELL)
	var z := floori((p.z-origin.z)/CELL)
	return x>=0 and x<size.x and z>=0 and z<size.z and _heights[z*size.x+x]>=p.y

func bake() -> void:
	# Sweep down from the sky, accumulating occupied columns.
	var rows: Array[PackedInt32Array] = []
	for y in size.y: rows.append(PackedInt32Array())
	for i in _heights.size():
		if _heights[i]==-INF: continue
		var layer := clampi(roundi((_heights[i]-origin.y)/STEP),0,size.y-1)
		rows[layer].append(i)
	var mask := PackedByteArray()
	mask.resize(_heights.size())
	var slices: Array[Image] = []
	for y in range(size.y-1,-1,-1):
		for i in rows[y]: mask[i]=255
		var img := Image.create_from_data(size.x,size.z,false,Image.FORMAT_R8,mask)
		# Average 4x4 cells before hardware interpolation at doorways.
		img.shrink_x2()
		img.shrink_x2()
		slices.push_front(img)
	texture.create(Image.FORMAT_R8,size.x>>2,size.z>>2,size.y,false,slices)

func bind_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("shelter_map",texture)
	mat.set_shader_parameter("shelter_origin",origin)
	mat.set_shader_parameter("shelter_size",Vector3(size)*Vector3(CELL,STEP,CELL))
