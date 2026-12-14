extends SceneTree

func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.mode=g.ONLINE
 g.team=1
 g.set_menu(false)
 for kind in 4:
  for valid in [0,1]:
   g.placement.sync([valid,kind,40,80,120,0,45,0,0,0,1])
   assert(g.placement.current==kind and g.placement.valid==bool(valid))
   var obj=g.placement.ghost.instances[1 if kind==3 else -1]
   assert(obj.root.position==Vector3(1,3,-2))
   var mesh=obj.root.find_children("*","MeshInstance3D",true,false)[0]
   assert(mesh.material_override==g.placement.tint)
   var click=InputEventMouseButton.new()
   click.button_index=MOUSE_BUTTON_LEFT if valid else MOUSE_BUTTON_RIGHT
   click.pressed=true
   g._unhandled_input(click)
   assert(g.link.actions.pop_front()==(20 if valid else 21))
   assert(g.placement.consuming_mouse())
   assert((g.get_buttons()&2049)==0)
 var esc=InputEventKey.new()
 esc.physical_keycode=KEY_ESCAPE
 esc.pressed=true
 g._unhandled_input(esc)
 assert(not g.menu and g.link.actions.pop_front()==21)
 g.placement.sync([])
 assert(g.placement.current==-1)
 g.disconnect_session()
 print("Placement previews, confirmation and cancellation OK")
 quit()
