extends RefCounted
## Local artwork keyed by the server's inventory ID.
const NAMES={
 22:"M16 / Страж",28:"AK47",15:"Famas",14:"Galil",18:"AWP",
 19:"MP5 Navy",30:"P90",8:"AUG",27:"SG552",3:"Scout",
 16:"USP",17:"Glock",26:"Deagle",1:"P228",10:"Elite",11:"Five Seven",
 20:"M249",4:"Сфера",29:"Клинок"
}
var cache:Dictionary={}

func supports(id:int)->bool:
 return NAMES.has(id)

func title(id:int)->String:
 return NAMES.get(id,"")

func create(id:int)->Node3D:
 if not supports(id):return Node3D.new()
 if not cache.has(id):
  cache[id]=load("res://arena/arsenal/%d.glb"%id)
 var model=cache[id].instantiate()
 if id==22:
  var cap=model.get_node("Veil")
  cap.position.z=-.94
  cap.hide()
 if id==28:
  # Share the Sentinel gloves without copying the meshes into another GLB.
  var sentinel=create(22)
  for part in ["Gauntlet","Palm","Fingers","Grip"]:
   var hand=sentinel.get_node(part)
   hand.owner=null
   hand.reparent(model,false)
   hand.owner=model
  sentinel.free()
 if id==16:
  var veil=preload("res://arena/arsenal/veil.glb").instantiate()
  veil.name="Veil"
  veil.position.z=-.61
  veil.hide()
  model.add_child(veil)
  veil.owner=model
  for mesh in veil.find_children("*","MeshInstance3D"):mesh.owner=model
 return model
