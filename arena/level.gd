extends Node3D
## Runtime reader for a locally installed, trusted BSP30. Only geometry and entity
## positions are used. No WADs, baked artwork, scripts or embedded assets are loaded.
const SCALE := 40.0
const STONE := 0
const PAVING := 1
const CHEST := 2
const CORNICE := 3
const DOOR := 4
const WINDOW := 5
const TAPESTRY := 6
const IRON := 7
const FLAME := 8
const PATH := 9
const STRAP := 11
const STRAP_EDGE := 12
const HIDDEN := -1

var spawns_ct := PackedVector3Array()
var spawns_t := PackedVector3Array()
var torches := PackedVector3Array()
var _loaded := false
var _lumps: Array[PackedByteArray] = []
var _kinds := PackedInt32Array()
var _sizes := PackedVector2Array()
var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _tags := PackedVector2Array()
var _indices := PackedInt32Array()
var _collision := PackedVector3Array()
var _candidates: Array[Vector3] = []
var _lights: Array[OmniLight3D] = []
var _clock := 0.0
var _crowns := {}
var _details := preload("res://arena/keep_details.gd").new()
var shelter := preload("res://arena/shelter.gd").new()
var _ground := preload("res://arena/keep_ground.gd").new()
var _plants := preload("res://arena/keep_plants.gd").new()

func _point(b: PackedByteArray, o: int) -> Vector3:
	return Vector3(b.decode_float(o),b.decode_float(o+8),-b.decode_float(o+4))

func _kind(s: String) -> int:
	if s in ["sky","clip","null","origin","aaatrigger","hint","skip"]: return HIDDEN
	if "crt" in s: return CHEST
	if "trim" in s: return CORNICE
	if "door" in s: return DOOR
	if "wndw" in s: return WINDOW
	if "logo" in s: return TAPESTRY
	if "road" in s: return PATH
	if s.ends_with("sand"): return PAVING
	return STONE

func _read(b: PackedByteArray) -> bool:
	if b.size()<124 or b.decode_u32(0)!=30: return false
	var strides := [1,20,1,12,1,24,40,20,1,8,28,2,4,4,64]
	for i in 15:
		var offset := b.decode_u32(4+8*i)
		var count := b.decode_u32(8+8*i)
		if offset+count>b.size() or count%strides[i]!=0: return false
		_lumps.append(b.slice(offset,offset+count))
	var tex := _lumps[2]
	if tex.size()<4 or tex.decode_u32(0)*4+4>tex.size(): return false
	for i in tex.decode_u32(0):
		var pos := tex.decode_s32(4+4*i)
		if pos<0 or pos+40>tex.size(): return false
		var label := tex.slice(pos,pos+16).get_string_from_ascii().to_lower()
		_kinds.append(_kind(label))
		_sizes.append(Vector2(maxi(1,tex.decode_u32(pos+16)),maxi(1,tex.decode_u32(pos+20))))
	var re := RegEx.create_from_string('"([^"]+)"\\s+"([^"]*)"')
	for raw in _lumps[0].get_string_from_ascii().split("}"):
		var entity := {}
		for hit in re.search_all(raw):
			entity[hit.get_string(1)] = hit.get_string(2)
		if not entity.has("origin"): continue
		var xyz: PackedFloat64Array = entity.origin.split_floats(" ",false)
		if xyz.size()!=3: continue
		var p := Vector3(xyz[0],xyz[2],-xyz[1])/SCALE
		match entity.get("classname"):
			"info_player_start": spawns_ct.append(p)
			"info_player_deathmatch": spawns_t.append(p)
			"light": _torch(p,Vector3.ZERO)
	return true

func _vertex(pos: Vector3,n: Vector3,tex: Vector2,kind: int) -> void:
	_indices.append(_positions.size())
	_positions.append(pos)
	_normals.append(n)
	_uv.append(tex)
	_tags.append(Vector2(kind,0))

func _face(i: int) -> bool:
	var b := _lumps[7]
	var pl := b.decode_u16(i)*20
	var t := b.decode_u16(i+10)*40
	var first := b.decode_s32(i+4)
	var count := b.decode_u16(i+8)
	if pl+20>_lumps[1].size() or t+40>_lumps[6].size() or first<0 or (first+count)*4>_lumps[13].size() or count<3: return false
	var n := _point(_lumps[1],pl)
	if b.decode_u16(i+2): n = -n
	var info := _lumps[6]
	var tex := info.decode_u32(t+32)
	if tex>=_kinds.size(): return false
	var kind := _kinds[tex]
	var u := _point(info,t)
	var v := _point(info,t+16)
	var shift := Vector2(info.decode_float(t+12),info.decode_float(t+28))
	var pts := PackedVector3Array()
	var coords := PackedVector2Array()
	var center := Vector3.ZERO
	for j in range(first,first+count):
		var edge := _lumps[13].decode_s32(j*4)
		var eo := absi(edge)*4+(2 if edge<0 else 0)
		if eo+2>_lumps[12].size(): return false
		var vo := _lumps[12].decode_u16(eo)*12
		if vo+12>_lumps[3].size(): return false
		var p := _point(_lumps[3],vo)
		pts.append(p/SCALE)
		coords.append((Vector2(u.dot(p),v.dot(p))+shift)/_sizes[tex])
		center+=p/SCALE
	center/=count
	var extent := AABB(pts[0],Vector3.ZERO)
	for p in pts: extent=extent.expand(p)
	var width := Vector2(extent.size.x,extent.size.z).length()
	if kind==CORNICE and absf(n.y)<.55 and extent.end.y>=8.79 and width>1.0:
		_battlement(center,Vector3(n.x,0,n.z).normalized(),extent.end.y,width)
	if kind==STONE and absf(n.y)<.01 and extent.size.y>=3.9 and width>=2.6:
		_candidates.append_array([center,n])
	if absf(n.y)>.65 and kind==WINDOW: kind=STONE
	if n.y>.65 and kind==STONE: kind=PAVING
	elif n.y<=.65 and kind in [PAVING,PATH]: kind=STONE
	if n.y < -.25 and kind not in [HIDDEN,CHEST,DOOR]: shelter.ceiling(pts,n)
	if kind==CHEST: _crate(pts,n,coords,u*SCALE/_sizes[tex].x,v*SCALE/_sizes[tex].y)
	if kind==PATH: _ground.face(pts,n)
	if kind==PAVING: _ground.scatter(pts)
	# Decoration receives only the visible surface. Collision stays BSP-only.
	if kind != HIDDEN:
		_details.face(pts,n,coords,kind)
		_plants.face(pts,n,coords,kind)
	for j in range(1,count-1):
		var cross := (pts[j]-pts[0]).cross(pts[j+1]-pts[0]).dot(n)
		if absf(cross)<.000001: continue
		for k in [0,j,j+1] if cross<0.0 else [0,j+1,j]:
			_collision.append(pts[k])
			if kind!=HIDDEN: _vertex(pts[k],n,coords[k],kind)
	return true

# The BSP can split one crate face into multiple polygons or repeat its UVs.
# Clip the ironwork to each piece and lift it along the face normal in metres.
func _crate(points: PackedVector3Array, normal: Vector3, uv: PackedVector2Array, u: Vector3, v: Vector3) -> void:
	var basis := Basis(u,v,normal).transposed()
	if absf(basis.determinant())<.00001: return
	var axes := basis.inverse()
	var origin := points[0]-axes.x*uv[0].x-axes.y*uv[0].y
	var bounds := Rect2(uv[0],Vector2.ZERO)
	for p in uv: bounds=bounds.expand(p)
	for x in range(floori(bounds.position.x),ceili(bounds.end.x)):
		for y in range(floori(bounds.position.y),ceili(bounds.end.y)):
			var center := Vector2(x+.5,y+.5)
			var frame := Transform3D(axes,origin+axes.x*center.x+axes.y*center.y)
			var clip := PackedVector2Array()
			for p in uv: clip.append(p-center)
			for sign_x in [-1.,1.]:
				var side := Vector2(.4565*sign_x,0)
				_bar(frame,clip,side,Vector2(0,.5),.0435,.068)
				_bar(frame,clip,Vector2(0,side.x),Vector2(.413,0),.0435,.068)
				_bar(frame,clip,Vector2(0,.295*sign_x),Vector2(.413,0),.026,.055)
				_bar(frame,clip,Vector2.ZERO,Vector2(.413,.413*sign_x),.029,.038+.005*sign_x)

func _bar(frame: Transform3D, clip: PackedVector2Array, center: Vector2, axis: Vector2, width: float, depth: float) -> void:
	var across := axis.orthogonal().normalized()*width
	var outline := PackedVector2Array([center-axis-across,center+axis-across,center+axis+across,center-axis+across])
	var n := frame.basis.z.normalized()
	for poly in Geometry2D.intersect_polygons(clip,outline):
		if poly.size()<3: continue
		if Geometry2D.is_polygon_clockwise(poly): poly.reverse()
		if frame.basis.determinant()<0: poly.reverse()
		var base := PackedVector3Array()
		for p in poly: base.append(frame*Vector3(p.x,p.y,0))
		var lift := n*depth
		# Faces and bars are convex. Godot uses clockwise front triangles.
		for i in range(2,poly.size()):
			for k in [0,i,i-1]: _vertex(base[k]+lift,n,poly[k]+Vector2(.5,.5),STRAP)
		for i in poly.size():
			var a := base[i-1]
			var b := base[i]
			var side := (b-a).cross(n).normalized()
			for p in [a,a+lift,b+lift,a,b+lift,b]: _vertex(p,side,Vector2.ZERO,STRAP_EDGE)

# Turned metal fittings and ribbed stone pinnacles. The last ring tapers to a point.
func _profile(base: Vector3, profile: PackedVector2Array, sides: int, kind: int) -> void:
	for j in range(profile.size()-1):
		var lo := profile[j]
		var hi := profile[j+1]
		for k in sides:
			var a := Vector3(cos(TAU*k/sides),0,sin(TAU*k/sides))
			var b := Vector3(cos(TAU*(k+1)/sides),0,sin(TAU*(k+1)/sides))
			var p := base+a*lo.x+Vector3.UP*lo.y
			var q := base+b*lo.x+Vector3.UP*lo.y
			var r := base+b*hi.x+Vector3.UP*hi.y
			var s := base+a*hi.x+Vector3.UP*hi.y
			var normal := (s-p).cross(b-a).normalized()
			# Reuse both diagonal vertices across the depth, shadow and colour passes.
			# At a pointed end, one of the triangles has zero area.
			var first := _positions.size()
			for pt in ([p,r,s] if lo.x==0. else [p,q,r]):
				_vertex(pt,normal,Vector2(pt.distance_to(base),pt.y-base.y),kind)
			if lo.x!=0. and hi.x!=0.:
				_indices.append(first)
				_indices.append(first+2)
				_vertex(s,normal,Vector2(s.distance_to(base),s.y-base.y),kind)

func _battlement(center: Vector3,n: Vector3,y: float,width: float) -> void:
	var right := n.cross(Vector3.UP)
	var count := maxi(1,roundi(width/1.45))
	for j in count:
		var p := center-n*.27+right*width*((j+.5)/count-.5)
		p.y=y-.05
		if _crowns.has(p.snapped(Vector3.ONE*.65)): continue
		_crowns[p.snapped(Vector3.ONE*.65)]=true
		var h := 1.65 if _crowns.size()%5==0 else .7
		_profile(p,[Vector2(.44,0),Vector2(.38,.12),Vector2(.33,h),Vector2(.39,h+.06),Vector2(.39,h+.13),Vector2(.22,h+.26),Vector2(0,h*1.72)],8,STONE)

# Distant cathedral spires frame the playable courtyard beyond the world bounds.
func _skyline(bounds: AABB) -> void:
	var center := bounds.get_center()
	var radius := bounds.size.length()*.54
	for i in 18:
		var az := i*TAU/18.0
		var h := 12.0+9.0*sin(i*3.47)
		var base := center+Vector3(cos(az),0,sin(az))*radius
		_profile(base,[Vector2(5,-16),Vector2(4.5,h),Vector2(5,h+.7),Vector2(5,h+2),Vector2(4,h+2),Vector2(1.4,h+9),Vector2(.6,h+10),Vector2(0,h+15)],12,STONE)
		for j in 6:
			var p := base+Vector3(cos(j*TAU/6)*4.7,h,sin(j*TAU/6)*4.7)
			_profile(p,[Vector2(1.15,-7),Vector2(1.32,2),Vector2(1.5,2.4),Vector2(1.5,3),Vector2(0,8)],8,STONE)

func _torch(p: Vector3,wall: Vector3) -> void:
	torches.append(p)
	_profile(p,[Vector2(0,-.8),Vector2(.07,-.63),Vector2(.048,-.36),Vector2(.19,-.18),Vector2(.16,-.16),Vector2(.21,-.03),Vector2(.21,0),Vector2(0,.01)],10,IRON)
	_profile(p,[Vector2(.13,0),Vector2(.16,.12),Vector2(.1,.32),Vector2(.06,.45),Vector2(0,.68)],10,FLAME)
	for side in [-1,1]:
		var offset := Vector3(side*.1, .02, side*.05)
		_profile(p+offset,[Vector2(.065,0),Vector2(.082,.13),Vector2(.032,.24),Vector2(0,.37+.09*side)],6,FLAME)
	if wall==Vector3.ZERO:
		_profile(p,[Vector2(.025,.55),Vector2(.025,3.4)],6,IRON)
	else:
		_profile(p-wall*.24,[Vector2(0,-.9),Vector2(.3,-.54),Vector2(.3,-.45),Vector2(.13,-.41),Vector2(0,-.13)],8,IRON)
	var lamp := OmniLight3D.new()
	lamp.position=p+wall*.29+Vector3.UP*.26
	lamp.light_color=Color("ff9a4c")
	lamp.omni_range=7.6
	lamp.omni_attenuation=1.28
	lamp.light_energy=3.0
	add_child(lamp)
	_lights.append(lamp)

func _process(delta: float) -> void:
	_clock+=delta
	for i in _lights.size():
		_lights[i].light_energy=3.1+.26*sin(_clock*13+i)+.22*sin(_clock*18+i*19)

func load_map(path: String) -> bool:
	if _loaded or not FileAccess.file_exists(path) or not _lumps.is_empty(): return false
	if not _read(FileAccess.get_file_as_bytes(path)): return false
	var models := _lumps[14]
	var bounds := AABB(_point(models,0)/SCALE,(_point(models,12)-_point(models,0))/SCALE).abs()
	shelter.setup(bounds)
	for m in range(0,models.size(),64):
		# The wire lamps are replaced with hanging braziers at the light entities.
		if m!=0 and (m<=12*64 or m==15*64): continue
		var f := models.decode_u32(m+56)
		var end := f+models.decode_u32(m+60)
		if end*20>_lumps[7].size(): return false
		for j in range(f,end):
			if not _face(j*20): return false
	if _collision.is_empty(): return false
	shelter.bake()
	_skyline(bounds)
	for i in range(0,_candidates.size(),2):
		var p := _candidates[i]
		var n := _candidates[i+1]
		var nearby := false
		for other in torches:
			if p.distance_to(other)<9.0: nearby=true;break
		if not nearby and torches.size()<48: _torch(p+n*.31,n)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_INDEX]=_indices
	a[Mesh.ARRAY_VERTEX]=_positions
	a[Mesh.ARRAY_NORMAL]=_normals
	a[Mesh.ARRAY_TEX_UV]=_uv
	a[Mesh.ARRAY_TEX_UV2]=_tags
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://arena/keep.gdshader")
	preload("res://arena/keep_materials.gd").configure(mat)
	shelter.bind_material(mat)
	mesh.surface_set_material(0,mat)
	var keep := MeshInstance3D.new()
	keep.mesh=mesh
	keep.name="Citadel"
	# BSP walls can have only the interior face. Block sunlight from either side.
	keep.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(keep)
	_details.finish(self,mat)
	_plants.finish(self,_ground.tufts)
	_ground.tufts.clear()
	_ground.finish(self)
	var solid := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_collision)
	var collider := CollisionShape3D.new()
	collider.shape=shape
	solid.add_child(collider)
	add_child(solid)
	_lumps.clear()
	_indices.clear()
	_positions.clear()
	_normals.clear()
	_uv.clear()
	_tags.clear()
	_collision.clear()
	_loaded=true
	return true
