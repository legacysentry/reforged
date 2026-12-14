extends Node3D
## Visual replicas only. Xash supplies parts, team and orientation.
const WATCHER=preload("res://arena/watcher.glb")
const COLORS=[Color("f7c468"),Color("ff3218"),Color("25baff")]
const PIVOT=[0.,.86,1.02,1.13,1.08]
const SCALE=[0.,.90,1.,1.07,1.03]
const DOCK=Vector3(0,.361,-.241)
var instances={}
var lenses={}
var enamel={}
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
 var slides={}
 var spin=0.
 var rotor:MeshInstance3D
 var flash:OmniLight3D
 var age=1.
 var impulse=0.
 var level=0
 var lift=1.
 var old_height=0.
 var old_size=0.
 var drone:MeshInstance3D
 var flying=false
 var flight=0.
 var orbit=0.

func make_watcher():
 var t=Watcher.new()
 t.root=WATCHER.instantiate()
 add_child(t.root)
 get_parent().finish_model(t.root)
 t.base=t.root.get_node("Plinth")
 t.eye=t.root.get_node("Iris")
 t.drone=t.root.get_node("Drone")
 t.halo=t.root.get_node("Halo")
 t.root.get_node("Armour").reparent(t.base,false)
 t.head=Node3D.new()
 for part in t.root.get_children():
  if part!=t.base:
   t.root.remove_child(part)
   t.head.add_child(part)
 t.root.add_child(t.head)
 t.rotor=t.head.get_node("Rotor")
 t.flash=OmniLight3D.new()
 t.flash.hide()
 t.flash.position.z=t.rotor.get_aabb().end.z+.015
 t.flash.light_color=Color("ffb76a")
 t.flash.omni_range=1.35
 t.rotor.add_child(t.flash)
 return t

func assign_team(t,team):
 t.team=team
 if not lenses.has(team):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=COLORS[team]
  mat.emission_enabled=true
  mat.emission=COLORS[team]
  mat.emission_energy_multiplier=1.65
  mat.roughness=.19
  lenses[team]=mat
  var paint=StandardMaterial3D.new()
  paint.albedo_color=[Color("996933"),Color("852022"),Color("254978")][team]
  paint.metallic=.32
  paint.roughness=.54
  enamel[team]=paint
 for part in t.root.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   match part.mesh.surface_get_material(i).resource_name.right(1):
    "E":part.set_surface_override_material(i,lenses[team])
    "T":part.set_surface_override_material(i,enamel[team])

func module(t,part,enabled:bool,offset:Vector3):
 if part.visible==enabled:return
 part.visible=enabled
 part.position=Vector3.ZERO
 t.slides.erase(part)
 # Only animate in-place upgrades; new snapshots and placement ghosts start assembled.
 if enabled and t.sequence>=0 and is_processing():
  part.position=offset
  t.slides[part]=[offset,0.]

func rise(t,dt):
 t.lift=minf(1.,t.lift+dt/.42)
 var k=smoothstep(0.,1.,t.lift)
 t.head.position.y=lerpf(t.old_height,PIVOT[t.level],k)
 t.head.scale=Vector3.ONE*lerpf(t.old_size,SCALE[t.level],k)
 t.base.scale.y=(t.head.position.y-.21)/.50

# Only the server body group is available, so approximate the client-side
# repair drone orbit and ease back onto the moving dock when that group clears.
func fly(t,id,dt):
 if not t.drone.visible:return
 if t.flying:t.orbit+=dt
 t.flight=move_toward(t.flight,1. if t.flying else 0.,dt/.7)
 if t.flight==0.:
  t.orbit=0.
  t.drone.position=DOCK
  t.drone.rotation=Vector3.ZERO
  return
 var k=smoothstep(0.,1.,t.flight)
 var a=(1.5*t.orbit+.7*sin(.9*t.orbit))*(1. if id%2 else -1.)
 var radius=1.+.27*sin(.53*t.orbit+id)+.1*sin(1.31*t.orbit)
 var height=1.1+.32*sin(.41*t.orbit+1.3)+.125*sin(1.07*t.orbit+id)
 var target=Vector3(0,height,-radius).rotated(Vector3.UP,a)
 var local=target.rotated(Vector3.RIGHT,-t.head.rotation.x)
 t.drone.position=DOCK.lerp(local,k)+Vector3.UP*(.24*sin(k*PI))
 t.drone.rotation=Vector3(.31-t.head.rotation.x,wrapf(a,-PI,PI),.105*sin(t.orbit*3.1+id))*k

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
  t.head.visible=bool(flags&2)
  if t.level!=level:
   t.old_height=t.head.position.y
   t.old_size=t.head.scale.x
   t.lift=0. if t.level and is_processing() else 1.
   t.level=level
   rise(t,0.)
  var body=int(r[12]) if r.size()>12 and level==4 else 0
  module(t,t.base.get_node("Armour"),r.size()>13 and int(r[13])==1,Vector3.DOWN*.06)
  module(t,t.head.get_node("Wings"),level>=2,Vector3.FORWARD*.11)
  module(t,t.head.get_node("Mantle"),level>=3,Vector3.DOWN*.15)
  module(t,t.head.get_node("Crown"),level>=4,Vector3.FORWARD*.065)
  module(t,t.head.get_node("Optics"),bool(body&1),Vector3.FORWARD*.09)
  module(t,t.head.get_node("Panniers"),bool(body&2),Vector3.BACK*.14)
  module(t,t.head.get_node("Dock"),bool(body&12),Vector3.DOWN*.075)
  t.drone.visible=bool(body&12)
  t.flying=bool(body&8)
  if not t.drone.visible:
   t.drone.rotation=Vector3.ZERO
   t.flight=0.
   t.orbit=0.
  elif t.flight==0.:t.drone.position=DOCK
  t.halo.visible=level>=3
  t.yaw=PI/2+deg_to_rad(r[5])
  t.tilt=deg_to_rad(r[7])
  t.health=clampf(r[9],0,1)
  if t.sequence<0 or not is_processing():t.head.rotation=Vector3(t.tilt,t.yaw,0)
  if t.sequence!=int(r[8]):
   t.time=0.
   t.sequence=int(r[8])
   if t.sequence==9:t.pulse=1.
  # Only an actual server TE_TRACER creates a shot. An animation can
  # continue to play after a burst, and preview rows contain no events.
  if t.head.visible and r.size()>=18 and int(r[14])!=t.last_shot:
   t.last_shot=int(r[14])
   t.age=0.
   t.spin=minf(15.,t.spin+7.)
   t.impulse=maxf(-3.8,t.impulse-3.1)
   t.flash.light_energy=3.5
   t.flash.show()
   t.pulse=1.
   t.head.rotation=Vector3(t.tilt,t.yaw,0)
   var fx=get_parent().get("tracers")
   if fx:
    var end=Vector3(r[15],r[17],-r[16])/40.
    fx.turret_shot(t.head.global_position,t.flash.global_position,end,COLORS[team])
 for id in instances.keys():
  if not seen.has(id):
   instances[id].root.queue_free()
   instances.erase(id)

func animate_shot(t,dt):
 # Closed-form critically damped motion keeps bursts continuous even at low FPS.
 if t.age<.5:
  t.age+=dt
  var offset=t.rotor.position.z
  var v=t.impulse+29.*offset
  var damping=exp(-29.*dt)
  t.rotor.position.z=(offset+v*dt)*damping
  t.impulse=(t.impulse-29.*v*dt)*damping
  if t.age>=.5:
   t.rotor.position.z=0.
   t.impulse=0.
  t.flash.light_energy=3.5*(1.-smoothstep(.012,.08,t.age))
  t.flash.visible=t.age<.08
 if t.spin>.01:
  var decay=exp(-dt*4.)
  t.rotor.rotate_z(t.spin*(1.-decay)/4.)
  t.spin*=decay
  t.halo.rotation.z=t.rotor.rotation.z

func _process(dt):
 var k=1.-exp(-dt*38)
 for id in instances:
  var t=instances[id]
  var angles=t.head.rotation
  angles.y=lerp_angle(angles.y,t.yaw,k)
  angles.x=lerp_angle(angles.x,t.tilt,k)
  if angles!=t.head.rotation:t.head.rotation=angles
  t.time+=dt
  if t.lift<1.:rise(t,dt)
  if t.flying or t.flight>0.:fly(t,id,dt)
  for part in t.slides.keys():
   var slide=t.slides[part]
   slide[1]=minf(1.,slide[1]+dt*3.)
   part.position=slide[0]*(1.-smoothstep(0.,1.,slide[1]))
   if slide[1]>=1.:t.slides.erase(part)
  animate_shot(t,dt)
  t.pulse=move_toward(t.pulse,0.,dt*12.)
  var glow=.91+.09*t.health+.22*t.pulse+.045*sin(t.time*3.)
  t.eye.scale=Vector3(glow,glow,1.)
  t.eye.position.y=.28*(1.-glow)

func clear():
 rockets.clear()
 for t in instances.values():t.root.queue_free()
 instances.clear()
