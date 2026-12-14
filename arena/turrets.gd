extends Node3D
## Visual replicas only. Xash supplies parts, team and orientation.
const WATCHER=preload("res://arena/watcher.glb")
const COLORS=[Color("f7c468"),Color("ff3218"),Color("25baff")]
const PIVOT=[0.,.86,1.02,1.13,1.08]
const SCALE=[0.,.90,1.,1.07,1.03]
var instances={}
var lenses={}
var rockets=preload("res://arena/rocket_fx.gd").new()

func _init():
 add_child(rockets)

class Watcher:
 var snapshot:Array=[]
 var root:Node3D
 var base:MeshInstance3D
 var head:Node3D
 var eye:MeshInstance3D
 var halo:MeshInstance3D
 var yaw=0.
 var tilt=0.
 var time=0.
 var sequence=-1
 var team=-1
 var health=1.
 var pulse=0.
 var last_shot=-1

func make_watcher():
 var t=Watcher.new()
 t.root=WATCHER.instantiate()
 add_child(t.root)
 get_parent().finish_model(t.root)
 t.base=t.root.get_node("Plinth")
 t.eye=t.root.get_node("Iris")
 t.halo=t.root.get_node("Halo")
 t.head=Node3D.new()
 for part in t.root.get_children():
  if part!=t.base:
   t.root.remove_child(part)
   t.head.add_child(part)
 t.root.add_child(t.head)
 return t

func assign_team(t,team):
 t.team=team
 if not lenses.has(team):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=COLORS[team]
  mat.emission_enabled=true
  mat.emission=COLORS[team]
  mat.emission_energy_multiplier=2.3
  mat.roughness=.19
  lenses[team]=mat
 for part in t.root.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   if part.mesh.surface_get_material(i).resource_name.ends_with("E"):
    part.set_surface_override_material(i,lenses[team])

func sync(rows:Array,projectiles:Array=[]):
 rockets.sync(projectiles)
 var seen={}
 for r in rows:
  if not r is Array or r.size()<12:continue
  var id=int(r[0])
  var flags=int(r[11])
  if id<=0 or (flags&3)==0:continue
  seen[id]=true
  if not instances.has(id):instances[id]=make_watcher()
  var t=instances[id]
  if t.snapshot==r:continue
  t.snapshot=r.duplicate()
  var team=clampi(int(r[1]),0,2)
  if t.team!=team:assign_team(t,team)
  var level=clampi(int(r[6]),1,4)
  t.root.position=Vector3(r[2],r[4],-r[3])/40.
  t.base.visible=bool(flags&1)
  t.base.rotation.y=PI/2+deg_to_rad(r[10])
  t.base.scale=Vector3(1.,(PIVOT[level]-.21)/.50,1.)
  t.head.visible=bool(flags&2)
  t.head.scale=Vector3.ONE*SCALE[level]
  t.head.position.y=PIVOT[level]
  t.head.get_node("Wings").visible=level>=2
  t.halo.visible=level>=3
  t.head.get_node("Crown").visible=level>=4
  t.yaw=PI/2+deg_to_rad(r[5])
  t.tilt=deg_to_rad(r[7])
  t.health=clampf(r[9],0,1)
  if t.sequence<0:t.head.rotation=Vector3(t.tilt,t.yaw,0)
  if t.sequence!=int(r[8]):
   t.time=0.
   t.sequence=int(r[8])
   if t.sequence==9:t.pulse=1.
  # Only an actual server TE_TRACER creates a shot. An animation can
  # continue to play after a burst, and preview rows contain no events.
  if t.head.visible and r.size()>=18 and int(r[14])!=t.last_shot:
   t.last_shot=int(r[14])
   t.pulse=1.
   t.head.rotation=Vector3(t.tilt,t.yaw,0)
   var fx=get_parent().get("tracers")
   if fx:
    var end=Vector3(r[15],r[17],-r[16])/40.
    fx.turret_shot(t.head.global_position,t.head.to_global(Vector3(0,0,.39)),end,COLORS[team])
 for id in instances.keys():
  if not seen.has(id):
   instances[id].root.queue_free()
   instances.erase(id)

func _process(dt):
 var k=1.-exp(-dt*38)
 for id in instances:
  var t=instances[id]
  var angles=t.head.rotation
  angles.y=lerp_angle(angles.y,t.yaw,k)
  angles.x=lerp_angle(angles.x,t.tilt,k)
  if angles!=t.head.rotation:t.head.rotation=angles
  t.time+=dt
  t.halo.rotate_z(dt*(1.9 if t.sequence==1 else .34))
  t.pulse=move_toward(t.pulse,0.,dt*12.)
  t.eye.scale=Vector3.ONE*(.93+.07*t.health+.16*t.pulse+.025*sin(t.time*4.))

func clear():
 rockets.clear()
 for t in instances.values():t.root.queue_free()
 instances.clear()
