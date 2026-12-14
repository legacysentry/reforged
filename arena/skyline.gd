extends RefCounted
## Low-detail silhouettes outside the playable BSP, batched into one draw.
const UP := Vector3.UP
const ROCK := 0
const STONE := 1
const SLATE := 2
const LANTERN := 3
var _mesh := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()

func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))

func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, kind: int) -> void:
	var normal := (d-a).cross(b-a).normalized()
	_mesh.set_normal(normal)
	_mesh.set_uv2(Vector2(kind, 0))
	var width := a.distance_to(b)
	var points := [a,b,c,d]
	for i in [0,1,2,0,2,3]:
		var p: Vector3 = points[i]
		_mesh.set_uv(Vector2(width if i==1 or i==2 else 0., p.y))
		_mesh.add_vertex(p)

# Ring profiles are pairs of radius and elevation. Keep irregular ridges
# aligned vertically so the stone never cracks between successive tiers.
func _profile(base: Vector3, rings: PackedVector2Array, sides: int, kind: int) -> void:
	var directions := PackedVector3Array()
	for i in sides:
		var ray := _radial(i*TAU/sides)
		if kind == ROCK:
			ray *= _rng.randf_range(.59,1.33)
			ray.y = _rng.randf_range(-.32,.22)
		directions.append(ray)
	for j in range(1,rings.size()):
		var low := rings[j-1]
		var high := rings[j]
		for i in sides:
			var a := directions[i-1]
			var b := directions[i]
			_panel(base+a*low.x+UP*low.y, base+b*low.x+UP*low.y,
				base+b*high.x+UP*high.y, base+a*high.x+UP*high.y, kind)

func _tower(base: Vector3, r: float, h: float, ruined: bool) -> void:
	var p := base+UP*h
	_profile(p,[Vector2(r*1.17,-h),Vector2(r,-.45*r),Vector2(1.13*r,-.31*r),Vector2(1.13*r,0)],10,STONE)
	if ruined:
		for i in 10:
			if _rng.randf() < .32: continue
			var height := r*_rng.randf_range(.18,.85)
			_profile(p+_radial(i*TAU/10)*r,[Vector2(.32*r,-.2*r),Vector2(.25*r,height),Vector2(.01,height)],4,STONE)
		return
	var peak := r*_rng.randf_range(1.7,3.8)
	_profile(p,[Vector2(1.21*r,-.1),Vector2(.55*r,peak*.38),Vector2(.23*r,peak*.78),Vector2(.01,peak)],10,SLATE)
	if r<3.: return
	_profile(p,[Vector2(.35*r,peak*.65),Vector2(.35*r,peak*.70)],8,LANTERN)
	for i in 5:
		var q := p+_radial(i*TAU/5)*r
		_profile(q,[Vector2(.09*r,-h*.8),Vector2(.26*r,.23*r),Vector2(.33*r,.39*r)],6,STONE)
		_profile(q,[Vector2(.36*r,.39*r),Vector2(.01,1.44*r)],6,SLATE)

# A broken elevated aqueduct. Each half arch can survive independently.
func _arcade(a: Vector3, b: Vector3, h: float) -> void:
	var axis := (b-a).normalized()
	var count := maxi(3,roundi(a.distance_to(b)/9.))
	var span := a.distance_to(b)/count
	var gap := _rng.randi_range(1,count-2)
	for i in count+1:
		var p := a+axis*span*i+UP*h
		_profile(p,[Vector2(1.96,-h),Vector2(1.22,-5),Vector2(1.72,-4.5),Vector2(1.72,.45),Vector2(.01,.45)],6,STONE)
		for side: int in [-1,1]:
			var index := i if side>0 else i-1
			if index < 0 or index >= count: continue
			var prev := p-UP*5
			var top := p
			for step in range(1,2 if index==gap else 6):
				var t := step*PI/10.
				var next := p+axis*(side*span*.5*(1.-cos(t)))+UP*(3.74*sin(t)-5.)
				var end := Vector3(next.x,h+a.y,next.z)
				_panel(prev,next,end,top,STONE)
				prev = next
				top = end

func build(parent: Node3D, bounds: AABB) -> void:
	_rng.seed = 9077
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := bounds.get_center()
	center.y = bounds.position.y
	var radius := bounds.size.length()*.58
	var anchors := PackedVector3Array()
	for i in 16:
		var ray := _radial(i*TAU/16.)
		var p := center+ray*radius
		anchors.append(p)
		_tower(p,_rng.randf_range(3.4,6.1),_rng.randf_range(23.,43.),i%3==1)
		if i%2: continue
		# High keeps in a second, paler layer beyond the arches.
		var q := center+_radial((i+.6)*TAU/16.)*(radius+39.)
		var bluff := _rng.randf_range(26.,44.)
		_profile(q,[Vector2(35.,-5.),Vector2(21.,bluff*.73),Vector2(15.,bluff)],17,ROCK)
		_tower(q+UP*(bluff-6.),6.,_rng.randf_range(18.,36.),false)
		for j in 9:
			var foot := q+_radial(j*TAU/9.)*_rng.randf_range(7.,13.)+UP*(bluff-13.)
			_tower(foot,_rng.randf_range(2.,4.7),_rng.randf_range(14.,29.),j%4==0)
	for i in anchors.size():
		if i%4!=0:
			_arcade(anchors[i-1],anchors[i],_rng.randf_range(22.,31.))
	# Remnants of levitating watch posts and loose fragments underneath.
	for i in 5:
		var p := center+_radial((i+.31)*TAU/5.)*(radius+14.)+UP*_rng.randf_range(50.,67.)
		_profile(p,[Vector2(.15,-10),Vector2(2.6,-7),Vector2(3.2,-4),Vector2(5,-3),Vector2(6,0),Vector2(.05,.4)],9,ROCK)
		_tower(p-UP,2.4,6.,i%2==0)
		for j in 6:
			var q := p+_radial(j*2.4)*_rng.randf_range(4.,10.)-UP*_rng.randf_range(2.,13.)
			var r := _rng.randf_range(.28,1.4)
			_profile(q,[Vector2(.03,-r*2.),Vector2(r,0),Vector2(.02,r*.5)],5,ROCK)
	var material := ShaderMaterial.new()
	material.shader = preload("res://arena/skyline.gdshader")
	material.set_shader_parameter("wear",preload("res://arena/ruins/lighting.gd").noise_texture())
	_mesh.set_material(material)
	var city := MeshInstance3D.new()
	city.name = "Skyline"
	city.mesh = _mesh.commit()
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(city)
