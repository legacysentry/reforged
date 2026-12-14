extends Node3D
## Render only the portal ends in the current client snapshot. Pairing and
## traversal are determined entirely by the server, including occupied exits.
const ART=preload("res://arena/portal.glb")
const VEIL=preload("res://arena/portal.gdshader")
const COLORS=[Color("ffa523"),Color("82ff90"),Color("24d963")]
const MID=37.5/40.
var instances={}
var lenses=[]
var glass=[]
var clock=0.
var last_exit=Vector3.ZERO
var exit_time=0.

func _ready():
 for c in COLORS:
  var rim=StandardMaterial3D.new()
  rim.albedo_color=c
  rim.emission_enabled=true
  rim.emission=c
  rim.emission_energy_multiplier=3.1
  lenses.append(rim)
  var lens=ShaderMaterial.new()
  lens.shader=VEIL
  lens.set_shader_parameter("tint",c)
  lens.set_shader_parameter("grain",preload("res://wear.png"))
  glass.append(lens)

func _create(id,kind):
 var art=ART.instantiate()
 add_child(art)
 get_parent().finish_model(art)
 var rim=art.get_node("Arch")
 for i in rim.mesh.get_surface_count():
  if rim.mesh.surface_get_material(i).resource_name.ends_with("E"):
   rim.set_surface_override_material(i,lenses[kind])
 var veil=art.get_node("Veil")
 veil.material_override=glass[kind]
 veil.set_instance_shader_parameter("phase",float(id%71)*.4)
 for part in [rim,veil]:
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 var light=OmniLight3D.new()
 art.add_child(light)
 light.light_color=COLORS[kind]
 light.position=Vector3(0,MID,.28)
 light.light_volumetric_fog_energy=.3
 light.distance_fade_enabled=true
 light.distance_fade_begin=28.
 light.distance_fade_length=11.
 return {"root":art,"veil":veil,"light":light,"kind":kind,"pulse":0.,"mid":Vector3.ZERO}

func sync(rows:Array):
 var seen={}
 for r in rows:
  if not r is Array or r.size()<8:continue
  var id=int(r[0])
  var kind=int(r[1])
  if id<=0 or kind<0 or kind>=COLORS.size():continue
  var end=instances.get(id)
  if not end or end.kind!=kind:
   if end:end.root.queue_free()
   end=_create(id,kind)
   instances[id]=end
  seen[id]=true
  # Local +Z points away from the surface. GoldSrc studio pitch is positive up.
  var axes=Basis.from_euler(Vector3(-deg_to_rad(r[5]),PI/2+deg_to_rad(r[6]),deg_to_rad(r[7])))
  var base=Vector3(r[2],r[4],-r[3])/40.
  end.root.transform=Transform3D(axes,base)
  end.mid=base+axes.y*MID
  end.light.omni_range=4.8 if get_parent().level.shelter.covered(end.mid+axes.z*.55) else 2.75
 for id in instances.keys():
  if not seen.has(id):
   instances[id].root.queue_free()
   instances.erase(id)
 if exit_time>0. and _flare(last_exit):exit_time=0.

func _flare(eye):
 var nearest=null
 var best=2.55*2.55
 for end in instances.values():
  var distance=end.mid.distance_squared_to(eye)
  if distance<best:
   best=distance
   nearest=end
 if not nearest:return false
 nearest.pulse=1.
 get_parent().sparks(nearest.mid+nearest.root.basis.z*.12,COLORS[nearest.kind],22,.35)
 return true

func passage(old_eye:Vector3,new_eye:Vector3):
 if old_eye.distance_squared_to(new_eye)<.25:return
 _flare(old_eye)
 # A distant exit may enter the visible set a few frames after the transfer.
 last_exit=new_eye
 exit_time=0. if _flare(new_eye) else .25

func _process(dt):
 clock+=dt
 exit_time=maxf(0.,exit_time-dt)
 for id in instances:
  var end=instances[id]
  end.light.light_energy=2.15+.22*sin(clock*2.5+id)+end.pulse*4.
  if end.pulse>0.:
   end.pulse=maxf(0.,end.pulse-dt*3.4)
   end.veil.set_instance_shader_parameter("pulse",end.pulse)

func clear():
 exit_time=0.
 for end in instances.values():end.root.queue_free()
 instances.clear()
