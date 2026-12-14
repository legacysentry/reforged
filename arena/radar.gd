extends RefCounted

# Matches the clip numbers in server/core/radar/radar.go.
enum { IDLE, ALERT, DEPLOY, DAMAGED, OFF, DESTROY }
var yoke:Node3D
var dish:Node3D
var pennant:Node3D
var modules=[]
var insertion=[1.,1.,1.]
static var metal:ShaderMaterial
var lens=StandardMaterial3D.new()
var glow=OmniLight3D.new()
var display=MeshInstance3D.new()
var sweep=ShaderMaterial.new()
var mask=-1
var stage=0
var sequence=-1
var active=false
var preview=false
var speed=0.
var phase=0.
var elapsed=0.
var tilt=-.56
var upgrade=1.

func _init(root):
 yoke=root.get_node("Yoke")
 dish=root.get_node("Orrery")
 pennant=root.get_node("Pennant")
 for i in 3:modules.append(root.get_node("Rune%d"%i))
 lens.emission_enabled=true
 lens.roughness=.17
 if not metal:
  metal=ShaderMaterial.new()
  metal.shader=preload("res://arena/building_metal.gdshader")
  metal.set_shader_parameter("wear",preload("res://wear.png"))
 for part in root.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   match part.mesh.surface_get_material(i).resource_name.right(1):
    "M":part.set_surface_override_material(i,metal)
    "E":part.set_surface_override_material(i,lens)
 glow.position.z=.29
 glow.omni_range=.58
 glow.omni_attenuation=1.3
 glow.distance_fade_enabled=true
 glow.distance_fade_begin=7.
 glow.distance_fade_length=5.
 dish.add_child(glow)
 display.mesh=QuadMesh.new()
 display.mesh.size=Vector2(.59,.59)
 display.position.z=.29
 display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sweep.shader=preload("res://arena/radar.gdshader")
 display.material_override=sweep
 dish.add_child(display)

func sync(body,seq,ghost):
 # The three bits are independent. The visual tier counts installed modules.
 var next=(int(body/3)&7) if not ghost else 0
 if mask!=next:
  stage=0
  for i in 3:
   var bit=1<<i
   modules[i].visible=bool(next&bit)
   if next&bit:
    stage+=1
    if mask>=0 and not (mask&bit):
     insertion[i]=0.
     upgrade=0.
  pennant.visible=stage>0
  mask=next
 preview=ghost
 if sequence!=seq:
  sequence=seq
  elapsed=0.
 active=not preview and seq not in [OFF,DESTROY] and body%3!=2
 var tint=Color("ff3219") if seq==ALERT else (Color("ff8c17") if seq==DAMAGED else Color("50e5ff"))
 lens.albedo_color=tint if active else Color("1e2833")
 lens.emission=tint
 glow.light_color=tint
 sweep.set_shader_parameter("mode",(2 if mask&4 else 1) if seq==ALERT else 0)
 animate(0.)

func animate(dt):
 elapsed+=dt
 upgrade=minf(1.,upgrade+dt/.74)
 var pulse=sin(PI*upgrade)
 var tier=float(stage)
 for i in 3:
  if not modules[i].visible:continue
  insertion[i]=minf(1.,insertion[i]+dt/.56)
  var k=insertion[i]
  var lift=1.-smoothstep(0.,.87,k)+sin(k*PI*2.)*.065
  modules[i].position.y=.22*lift
  modules[i].rotation.y=.38*lift
  tier-=1.-k
 var deploy=sequence==DEPLOY and not preview
 var opening=smoothstep(.24,1.52,elapsed) if deploy else 1.
 var collapse=smoothstep(.08,1.2,elapsed) if sequence==DESTROY and not preview else 0.
 var lift=smoothstep(0.,.91,elapsed) if deploy else 1.
 var target_speed=1.16+(.41 if mask&1 else 0.)
 if sequence==ALERT:target_speed=2.75
 if sequence==DAMAGED:target_speed=.66+.65*sin(phase*2.)
 if not active:target_speed=0.
 speed=lerpf(speed,target_speed*opening,1.-exp(-dt*5.))
 phase+=dt*(2.45 if mask&1 else 1.86)
 yoke.rotation.y=wrapf(yoke.rotation.y+speed*dt,-PI,PI)
 yoke.position.y=-.245*(1.-lift)-.31*collapse+.015*pulse
 var target=-.52+.079*sin(phase*.81)-.13*pulse
 if sequence==OFF:target=-.14
 if sequence==DAMAGED:target+=.11*sin(phase*3.7)
 tilt=lerpf(tilt,target,1.-exp(-dt*4.2))
 var pitch=lerpf(-1.48,tilt,opening)+.86*collapse
 var roll=.48*collapse+(.065*sin(phase*4.) if sequence==DAMAGED else 0.)
 dish.rotation=Vector3(pitch,yoke.rotation.y,roll)
 # Keep the trunnion at the gearbox as the head nods and changes diameter.
 dish.scale=Vector3.ONE*(.842+.065*tier)
 var hinge=Vector3(0.,1.204+yoke.position.y,-.19)
 dish.position=yoke.basis*hinge+dish.basis.z*.177
 if collapse>0.:dish.position+=yoke.basis*Vector3(.34,-.354,.54)*collapse
 var gain=opening*(.83+.14*sin(phase*2.)+.5*pulse) if active else 0.
 if sequence==DAMAGED:gain*=.23 if sin(phase*8.)>.4 else .72
 if sequence==ALERT:gain*=1.1+.36*sin(phase*4.)
 lens.emission_energy_multiplier=gain*1.21
 glow.visible=gain>.05
 glow.light_energy=gain*.78
 display.visible=gain>.05
 if display.visible:
  display.scale=Vector3.ONE*(.46+.15*tier+.11*pulse if sequence!=ALERT else .98)
  sweep.set_shader_parameter("phase",phase)
  sweep.set_shader_parameter("gain",gain)
