extends Node3D
## The hand follows Xash view animations. Flight and explosions are independent
## server effects, so losing sight of a projectile never causes a detonation.
var stage=0
var age=0.
var flights={}
var template
var radius:float
signal exploded(point:Vector3,strength:float)

func _ready():
 var art=preload("res://arena/arsenal/4.glb").instantiate()
 get_parent().finish_model(art)
 template=art.get_node("Spark")
 var size=template.get_aabb().size
 radius=size[size.max_axis_index()]*.5
 art.remove_child(template)
 art.free()
 add_child(template)
 template.hide()

func play(sequence):
 stage=sequence
 age=0.

func pose(gear,dt):
 age+=dt
 var pull=smoothstep(0.,.39,age) if stage==1 else 0.
 var push=0.
 var drop=0.
 if stage==2:
  push=smoothstep(0.,.145,age)
  pull=1.-push
  drop=smoothstep(.15,.43,age)
 gear.get_node("Spark").visible=stage!=2 or age<.082
 gear.position+=Vector3(.048*pull-.063*push,.032*pull+.058*push-.24*drop,.036*pull-.10*push)
 gear.rotation+=Vector3(.19*pull-.16*push-.5*drop,-.19*pull+.13*push,.55*pull-.34*push)

# The server point can rest directly on the BSP. Allow for the orb and
# the render-only cobbles above that surface, including on ramps.
func _display_position(p:Vector3)->Vector3:
 var reach=Vector3.UP*radius*2.
 var ray=PhysicsRayQueryParameters3D.create(p+reach,p-reach,1)
 var hit=get_world_3d().direct_space_state.intersect_ray(ray)
 if hit and hit.normal.y>.5:
  p.y=maxf(p.y,hit.position.y+(radius+.016)/hit.normal.y)
 return p

func sync(rows,blasts):
 var seen={}
 for r in rows:
  if not r is Array or r.size()!=4:continue
  var id=int(r[0])
  var p=Vector3(r[1],r[3],-r[2])/40.
  if id<=0 or not p.is_finite():continue
  p=_display_position(p)
  seen[id]=true
  if not flights.has(id):
   var pivot=Node3D.new()
   add_child(pivot)
   var orb=template.duplicate()
   pivot.add_child(orb)
   orb.position=-orb.get_aabb().get_center()
   orb.show()
   pivot.position=p
   var trail=get_parent().sparks(p,"69edff",12,.21,true)
   trail.gravity=Vector3.ZERO
   trail.initial_velocity_min=.03
   trail.initial_velocity_max=.18
   trail.scale_amount_max=.45
   trail.scale_amount_min=.15
   trail.local_coords=false
   flights[id]=[pivot,trail]
  var pair=flights[id]
  var delta=p-pair[0].position
  pair[0].rotate_x(delta.length()*3.)
  pair[0].position=p
  pair[1].position=p
 for id in flights.keys():
  if not seen.has(id):
   for node in flights[id]:node.queue_free()
   flights.erase(id)
 for r in blasts:
  if not r is Array or r.size()!=4:continue
  var p=Vector3(r[0],r[2],-r[1])/40.
  if p.is_finite() and r[3]>0:_blast(p,clampf(r[3]/2.5,.25,2.))

func _blast(p,strength):
 exploded.emit(p,strength)
 var game=get_parent()
 var flame=game.sparks(p,"ff852e",36,.37)
 flame.scale_amount_max=3.4*strength
 flame.initial_velocity_max=4.8*strength
 var embers=game.sparks(p,"ffcf70",42,.63)
 embers.initial_velocity_max=9.*strength
 embers.gravity=Vector3.DOWN*10.
 embers.scale_amount_max=.56
 var ash=game.sparks(p,"665462",20,1.15,false,true)
 ash.initial_velocity_max=1.6*strength
 ash.scale_amount_max=2.6
 var light=OmniLight3D.new()
 add_child(light)
 light.position=p
 light.light_color=Color("ff973b")
 light.omni_range=5.*strength
 light.light_energy=6.
 light.shadow_enabled=true
 var fade=light.create_tween()
 fade.tween_property(light,"light_energy",0.,.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 fade.tween_callback(light.queue_free)

func clear():
 sync([],[])
 play(0)
 for child in get_children():
  if child!=template:child.queue_free()
