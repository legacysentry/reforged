extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var link=g.link
 var data=PackedByteArray([1,2,1,0,0,0,0,0,0,0,0,6,0,0,0,0,0,0,0,0])
 data.encode_u32(3,12000)
 data.encode_u32(7,15000)
 data.encode_u32(12,1900)
 data.encode_u32(16,1900)
 link.read_buffs(data)
 assert(link.buffs.size()==2 and link.buffs[6][1]==1900)
 data[11]=1
 link.read_buffs(data)
 assert(link.buffs.has(6))
 link.read_buffs(PackedByteArray([1,0]))
 assert(link.buffs.is_empty())
 for id in [22,28,15,14,18,19,30,8,27,3,16,17,26,1,10,11,20,4,29]:
  g.equip(id)
  assert(g.models[id]==g.gear)
  for part in g.gear.find_children("*","MeshInstance3D"):
   assert(part.get_instance_shader_parameter("first_person")==true)
  g.gear.show()
  for other in g.models:assert(g.models[other].visible==(other==id))
 g.equip(0)
 assert(not g.gear.visible)
 print("Inventory and buff timers OK")
 quit()
