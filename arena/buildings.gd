extends Node3D
## LsBuild supplies changes, while visible entity rows control lifetime.
const ART=[preload("res://arena/building_iris.glb"),preload("res://arena/building_well.glb"),preload("res://arena/building_oracle.glb")]
const COLORS=[Color("ff341e"),Color("22bdff"),Color("62ffce"),Color("ff8c17"),Color("352a37")]
var instances={}
var lenses=[]
var rays=ImmediateMesh.new()
var beam_material=ShaderMaterial.new()
var drawing=false

class Device:
 var snapshot:Array=[]
 var root:Node3D
 var kind:int
 var moving:Node3D
 var color=-1
 var sequence=-1
 var elapsed=0.
 var state=0
 var period=.9
 var reach=0.
 var direction=Vector3.ZERO
 var end=Vector3.ZERO
 var dirty=false
 var slots=0

func _ready():
 for c in COLORS:
  var lens=StandardMaterial3D.new()
  lens.albedo_color=c
  lens.emission_enabled=true
  lens.emission=c
  lens.emission_energy_multiplier=2.1 if lenses.size()<4 else .06
  lens.roughness=.21
  lenses.append(lens)
 beam_material.shader=preload("res://arena/building_beam.gdshader")
 var batch=MeshInstance3D.new()
 batch.mesh=rays
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(batch)

func _create(kind):
 var b=Device.new()
 b.kind=kind
 b.root=ART[kind].instantiate()
 add_child(b.root)
 get_parent().finish_model(b.root)
 b.moving=b.root.get_node(["Iris","Drop","Orrery"][kind])
 return b

func _tint(b,color):
 if color==b.color:return
 b.color=color
 for part in b.root.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   if part.mesh.surface_get_material(i).resource_name.ends_with("E"):
    part.set_surface_override_material(i,lenses[color])

# Row: id,kind,x,y,z,pitch,yaw,skin,body,sequence,level,
#      mine state,period (deciseconds),stop,dir x/y/z,dispenser slot mask.
func sync(rows:Array):
 var seen={}
 for r in rows:
  if not r is Array or r.size()<11:continue
  var id=int(r[0])
  var kind=int(r[1])
  if id==0 or kind<0 or kind>=ART.size():continue
  seen[id]=true
  var b=instances.get(id)
  if b and b.kind!=kind:
   b.root.queue_free()
   b=null
  if not b:
   b=_create(kind)
   instances[id]=b
  # Keep local animations running, but avoid reapplying unchanged server state.
  if b.snapshot==r:continue
  b.snapshot=r.duplicate()
  var old=b.root.position
  b.root.position=Vector3(r[2],r[4],-r[3])/40.
  b.root.rotation.y=PI/2+deg_to_rad(r[6])
  var skin=int(r[7])
  var body=int(r[8])
  var seq=int(r[9])
  if b.sequence!=seq:
   b.sequence=seq
   b.elapsed=0.
  var color=skin&1
  match kind:
   0:
    var d=Vector3.ZERO
    b.state=int(r[11]) if r.size()>=17 else 0
    var reach=0.
    if b.state:
     b.period=maxf(.1,r[12]*.1)
     d=Vector3(r[14],r[16],-r[15]).normalized()
     if b.state==2:reach=(minf(8192.,r[13]) if r[13]>0 else 8192.)/40.
    else:
     # Stock model skin 0/1 is lit, 2/3 dark. Never light a placement preview.
     if id>0 and skin<2:reach=8192./40.
    var pitch=deg_to_rad(r[5])
    if not d.is_zero_approx():
     pitch=asin(clampf(d.y,-1.,1.))
     if absf(d.y)<.999999:b.root.rotation.y=atan2(d.x,d.z)
    b.root.rotation.x=PI/2-pitch
    if d.is_zero_approx():d=b.root.basis.y
    if id<0:reach=0.
    if reach!=b.reach or d!=b.direction or old!=b.root.position:
     b.direction=d
     b.reach=reach
     b.dirty=reach>0
     b.end=b.root.position
    if b.state==0 and skin>=2:color=4
   1:
    var level=int(r[10])
    b.root.get_node("Ampoules").visible=level>=2
    b.root.get_node("Chalice").visible=level>=3
    b.root.get_node("Pinions").visible=level>=4
    b.moving.scale=Vector3.ONE*(1.12 if level>=3 else .85)
    b.slots=int(r[17]) if r.size()>17 else 0
   2:
    # Radar skin encodes health, never team ownership.
    color=4 if seq in [4,5] or body%3==2 else (3 if seq in [1,3] else 2)
    for i in 3:b.root.get_node("Rune"+str(i)).visible=bool(int(body/3)&(1<<i))
  _tint(b,color)
 for id in instances.keys():
  if not seen.has(id):
   instances[id].root.queue_free()
   instances.erase(id)

func _physics_process(_dt):
 for b in instances.values():
  if not b.dirty:continue
  b.dirty=false
  var p=b.root.position
  b.end=p+b.direction*b.reach
  if b.reach>.2:
   var ray=PhysicsRayQueryParameters3D.create(p+b.direction*.2,b.end,1)
   var hit=get_world_3d().direct_space_state.intersect_ray(ray)
   b.end=hit.get("position",b.end)

func _ribbon(p,q,c,feed,cam):
 var axis=q-p
 if axis.length_squared()<.001:return
 var side=axis.cross(cam.global_position-p).normalized()*(.072 if feed else .054)
 if not drawing:
  rays.surface_begin(Mesh.PRIMITIVE_TRIANGLES,beam_material)
  drawing=true
 rays.surface_set_color(c.srgb_to_linear())
 rays.surface_set_uv2(Vector2(float(feed),0.))
 var length=axis.length()
 for i in [0,1,2,2,1,3]:
  rays.surface_set_uv(Vector2(length if i>=2 else 0.,float(i%2)))
  rays.surface_add_vertex((q if i>=2 else p)+(side if i%2 else -side))

func _supply(b,cam):
 var game=get_parent()
 var me=int(game.last_frame.get("id",0))
 var p=b.root.position+Vector3.UP*.75
 for id in range(1,33):
  if not (b.slots&(1<<(id-1))):continue
  if id==me:
   _ribbon(p,cam.global_position-Vector3.UP*.60,COLORS[b.color],true,cam)
  else:
   var f=game.fighters.actors.get(id)
   if f and f.model.visible and f.opacity>=1. and not f.dying:
    _ribbon(p,f.model.global_position+Vector3.UP*(.90-.45*f.duck),COLORS[b.color],true,cam)

func _process(dt):
 if drawing:
  rays.clear_surfaces()
  drawing=false
 var cam=get_viewport().get_camera_3d()
 for b in instances.values():
  b.elapsed+=dt
  var t=b.elapsed
  match b.kind:
   0:
    b.moving.visible=(b.state!=1 or fmod(t,.24)<.12) and (b.state!=3 or fmod(t,b.period)<.14)
    if cam and b.reach>0 and not b.dirty:_ribbon(b.root.position,b.end,COLORS[b.color],false,cam)
   1:
    b.moving.position.y=.019*sin(3.*t)+(.17 if b.moving.scale.x>1 else .131)
    b.moving.rotation.y+=dt*1.9
    if cam and b.slots:_supply(b,cam)
   2:
    var seq=b.sequence
    var opened=1.
    if seq==2:opened=.12+.88*smoothstep(0.,1.6,t)
    if seq==5:opened=1.-.98*smoothstep(0.,1.2,t)
    b.moving.scale=Vector3(opened,opened,opened)
    if seq<4:
     var speed=4.5 if seq==1 else (1.1+sin(t*8.) if seq==3 else 1.65)
     b.moving.rotation.y+=dt*speed
    b.moving.rotation.z=.084*sin(t*8.) if seq==3 else 0.

 if drawing:rays.surface_end()

func clear():
 sync([])
 rays.clear_surfaces()
 drawing=false
