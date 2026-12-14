extends Node3D
## Receives the native client's ghost. It alone tests placement and submits the spot.
var current=-1
var valid=false
var blocked=false
var ghost
var tint=StandardMaterial3D.new()

func _ready():
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
 tint.emission_enabled=true
 tint.emission_energy_multiplier=.55
 tint.roughness=.45

func finish_model(model):
 get_parent().finish_model(model)

func clear():
 if ghost:
  ghost.hide()
  ghost.queue_free()
  ghost=null
 current=-1

func sync(row:Array):
 if row.size()!=11 or int(row[1]) not in [0,1,2,3]:
  clear()
  return
 var kind=int(row[1])
 var changed=current!=kind
 if changed:
  clear()
  current=kind
  ghost=preload("res://arena/turrets.gd").new() if kind==3 else preload("res://arena/buildings.gd").new()
  add_child(ghost)
  ghost.set_process(false)
 valid=bool(row[0])
 if kind==3:
  ghost.sync([[1,0,row[2],row[3],row[4],row[6],1,0,0,1,row[6],3]])
 else:
  var r=row.duplicate()
  r[0]=-1
  ghost.sync([r])
 var color=Color("4bffb7") if valid else Color("ff4331")
 tint.albedo_color=Color(color,.58)
 tint.emission=color
 if changed:
  for mesh in ghost.find_children("*","MeshInstance3D",true,false):
   mesh.material_override=tint
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for light in ghost.find_children("*","Light3D",true,false):light.hide()

func consuming_mouse():
 if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
  blocked=false
 elif current>=0:
  blocked=true
 return current>=0 or blocked
