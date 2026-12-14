extends MeshInstance3D
## Watcher projectiles move in straight lines. Keep their visible positions
## for a short ribbon, without predicting contacts or looking up the owner.
const LIFE := .25
const LIMIT := 48
const FIRE := Color("ff882b")
const SMOKE := Color("b4d2ff")
var flights := {}
var _time := 0.
var _material := ShaderMaterial.new()

class Flight:
 var pos: Vector3
 var dir: Vector3
 var last: float
 var visible := true
 var history: Array[Vector4] = []

func _init():
 mesh = ImmediateMesh.new()
 _material.shader = preload("res://arena/tracer.gdshader")
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func clear():
 flights.clear()
 mesh.clear_surfaces()

func sync(rows: Array):
 var seen := {}
 for row in rows:
  if not row is Array or row.size()!=6: continue
  var id := int(row[0])
  var pos := Vector3(row[1],row[3],-row[2])/40.
  var pitch := deg_to_rad(row[4])
  var yaw := deg_to_rad(row[5])
  if id<=0 or not pos.is_finite() or not is_finite(yaw) or not is_finite(pitch): continue
  var f: Flight = flights.get(id)
  if not f:
   if flights.size()>=LIMIT:
    for old in flights.keys():
     if not flights[old].visible:
      flights.erase(old)
      break
    if flights.size()>=LIMIT: continue
   f = Flight.new()
   flights[id] = f
  # The same edict number may reappear elsewhere after a gap.
  if not f.visible or f.pos.distance_squared_to(pos)>16.: f.history.clear()
  f.visible = true
  f.last = _time
  f.pos = pos
  f.dir = Vector3(cos(yaw)*cos(pitch),-sin(pitch),-sin(yaw)*cos(pitch))
  f.history.append(Vector4(pos.x,pos.y,pos.z,_time))
  if f.history.size()>40: f.history.pop_front()
  seen[id] = true
 for id in flights:
  if not seen.has(id): flights[id].visible = false

func _quad(a: Vector3,b: Vector3,side: Vector3,color: Color,kind: float,energy: float):
 mesh.surface_set_color(color)
 mesh.surface_set_uv2(Vector2(kind,energy))
 for i in [0,1,2,2,1,3]:
  mesh.surface_set_uv(Vector2(i>>1,i&1))
  mesh.surface_add_vertex((a if i<2 else b)+(side if i&1 else -side))

func _process(dt: float):
 _time += dt
 if mesh.get_surface_count(): mesh.clear_surfaces()
 var cam := get_viewport().get_camera_3d()
 var drawing := false
 for id in flights.keys():
  var f: Flight = flights[id]
  if _time-f.last>LIFE:
   flights.erase(id)
   continue
  while f.history.size()>1 and _time-f.history[0].w>LIFE: f.history.pop_front()
  if not cam: continue
  var fade := 1. if f.visible else 1.-(_time-f.last)/LIFE
  var point := f.history[0]
  var tail := Vector3(point.x,point.y,point.z)
  var has_tail := tail.distance_squared_to(f.pos)>.01
  if not f.visible and not has_tail: continue
  var side := f.dir.cross(cam.global_position-f.pos).normalized()
  if side.is_zero_approx(): side = cam.global_basis.x
  if not drawing:
   mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_material)
   drawing = true
  if has_tail:
   _quad(tail,f.pos,side*.17,SMOKE,1.,1.15*fade)
  if f.visible:
   # The billboard stays visible when the projectile is coming head-on.
   var up := cam.global_basis.y*.24
   _quad(f.pos-up,f.pos+up,cam.global_basis.x*.24,FIRE,2.,4.5)
   _quad(f.pos-f.dir*.32,f.pos+f.dir*.13,side*.11,FIRE,0.,5.)
 if drawing: mesh.surface_end()
