extends RefCounted
## Per-instance lights. Only the metal finish is shared between teams.
static var metal:ShaderMaterial
var bezel:MeshInstance3D
var lens:=StandardMaterial3D.new()
var lamps:Array[StandardMaterial3D]=[]
var glow:=OmniLight3D.new()
var mode:=-1
var age:=0.
var start_angle:=0.
var target_angle:=0.

func _init(model:Node3D):
 bezel=model.get_node("Bezel")
 if not metal:
  metal=ShaderMaterial.new()
  metal.shader=preload("res://arena/building_metal.gdshader")
  metal.set_shader_parameter("wear",preload("res://wear.png"))
 model.get_node("Socket").material_override=metal
 bezel.material_override=metal
 lens.emission_enabled=true
 lens.albedo_color=Color("28181c")
 lens.roughness=.18
 model.get_node("Iris").material_override=lens
 for i in 3:
  var lamp=lens.duplicate()
  model.get_node("Lamp"+str(i)).material_override=lamp
  lamps.append(lamp)
 model.add_child(glow)
 glow.position.y=.117
 glow.omni_range=.12
 glow.distance_fade_enabled=true
 glow.distance_fade_begin=5.
 glow.distance_fade_length=3.
 glow.hide()

func sync(state:int,color:Color,dark:bool,period:float):
 var next=0 if dark else (2 if state==0 else state)
 if next!=mode:
  mode=next
  age=0.
  start_angle=bezel.rotation.y
  target_angle=[0.,.32,PI/3.,-.52][clampi(mode,0,3)]
 glow.light_color=color
 lens.emission=color
 for lamp in lamps:lamp.emission=color
 animate(0.,period)

func animate(dt:float,period:float):
 age+=dt
 var t=minf(age/.48,1.)
 var settle=1.+2.4*pow(t-1.,3.)+1.4*pow(t-1.,2.)
 bezel.rotation.y=lerpf(start_angle,target_angle,settle)
 bezel.position.y=.009*sin(PI*t) if start_angle!=target_angle else 0.
 var pulse=0.
 match mode:
  1:pulse=.5+.5*cos(age*TAU/.24)
  2:pulse=.88+.12*sin(age*3.6)
  3:pulse=1.-smoothstep(.0,minf(.18,period*.8),fmod(age,period))
 lens.emission_energy_multiplier=5.*pulse
 glow.visible=pulse>.01
 glow.light_energy=.035*pulse
 for i in 3:
  var intensity=pulse
  if mode==1:intensity=.5+.5*cos(age*TAU/.48-i*TAU/3.)
  if mode==2:intensity=smoothstep(.08*i,.08*i+.12,age)*(.78+.22*cos(age*4.-i))
  lamps[i].emission_energy_multiplier=3.6*intensity
