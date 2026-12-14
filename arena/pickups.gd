extends Node3D
## Presentation of server-owned item entities. Never predicts pickup, respawn or bonuses.
const ART=preload("res://arena/pickups.glb")
const NAMES=["Remedy","Cell","Mantle","Ember","Pierce","Vampire","Haste","Renewal","Veil","Phoenix","Bounty"]
const GLOW=["ff301b","af40ff","29c4ff","33ff66","dae8ff","ff9516","ffc020"]
var templates=[]
var instances={}
var lights=[]
var clock=0.

func _ready():
 var art=ART.instantiate()
 get_parent().finish_model(art)
 for name_key in NAMES:
  var part=art.get_node(name_key)
  templates.append(part)
  part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  part.visibility_range_end=55
 art.visible=false
 add_child(art)
 for i in 5:
  var light=OmniLight3D.new()
  light.omni_range=1.16
  light.light_volumetric_fog_energy=.12
  light.shadow_enabled=false
  light.visible=false
  add_child(light)
  lights.append(light)

func sync(rows:Array):
 var seen={}
 for r in rows:
  if not r is Array or r.size()<6:continue
  var id=int(r[0])
  var kind=int(r[1])
  if id<=0 or kind<0 or kind>=NAMES.size():continue
  seen[id]=true
  var item=instances.get(id)
  if item==null or item.kind!=kind:
   if item!=null:item.mesh.queue_free()
   var ob=templates[kind].duplicate()
   add_child(ob)
   item={"kind":kind,"mesh":ob,"phase":id*2.39,"base":Vector3.ZERO}
   instances[id]=item
  item.base=Vector3(r[2],r[4],-r[3])/40.
  item.mesh.position=item.base
  if kind<4 or kind>8:item.mesh.rotation.y=PI/2+deg_to_rad(r[5])
 for id in instances.keys():
  if not seen.has(id):
   instances[id].mesh.queue_free()
   instances.erase(id)

func _process(dt):
 clock+=dt
 var camera=get_viewport().get_camera_3d()
 var nearby=[]
 for item in instances.values():
  var k=item.kind
  if k<4:continue
  var ob=item.mesh
  if k<=8:
   ob.rotation.y=item.phase-clock*1.74533
   ob.position.y=item.base.y+.035*sin(clock*2.4+item.phase)
  if not camera:continue
  item.d2=camera.global_position.distance_squared_to(ob.global_position)
  if item.d2<100 and camera.is_position_in_frustum(ob.global_position):nearby.append(item)
 nearby.sort_custom(func(a,b):return a.d2<b.d2)
 var count=0
 # Keep the light on the same side of walls as the camera. The pickup meshes
 # themselves use the normal depth buffer, including those behind cover.
 for item in nearby:
  if count>=lights.size():break
  var ray=PhysicsRayQueryParameters3D.create(camera.global_position,item.mesh.global_position+Vector3.UP*.26,1)
  if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  var glow=lights[count]
  count+=1
  glow.visible=true
  glow.light_color=Color(GLOW[item.kind-4])
  glow.position=item.mesh.position+Vector3.UP*.26
  glow.light_energy=(.79+.14*sin(clock*3.+item.phase))*(1.-smoothstep(49.,100.,item.d2))

 for i in range(count,lights.size()):lights[i].visible=false

func clear():
 for item in instances.values():item.mesh.queue_free()
 instances.clear()
 for light in lights:light.visible=false
