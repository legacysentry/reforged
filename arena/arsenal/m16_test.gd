extends SceneTree
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.hud.hide()
 g.mode=g.ONLINE
 var s={"map":g.MAP,"eye":[1280,2800,196],"angles":[0,0,0],"aim":[0,0],
 "hp":100,"weapon":22,"clip":30,"ammo":30,"team":2,"id":1,"dead":false,
 "reloading":false,"fade":[0,0,0,0],"players":[]}
 g.receive(s.duplicate(),.016)
 g._process(.4)
 var gear=g.gear
 var hand=gear.get_node("Gauntlet")
 var cell=gear.get_node("Cell")
 var crest=gear.get_node("Crest")
 assert(hand.position.is_zero_approx() and cell.position.is_zero_approx())
 var palm=gear.get_node("Palm")
 var fingers=gear.get_node("Fingers")
 var spent=gear.get_node("Spent")
 var veil=gear.get_node("Veil")
 assert(not spent.visible and not veil.visible)
 for part in gear.find_children("*","MeshInstance3D",true,false):
  for surface in part.mesh.get_surface_count():
   assert(not part.mesh.surface_get_material(surface).resource_name.ends_with("E"))
 await shot(g,"idle")
 s.weapon_state=4
 g.receive(s.duplicate(),.016)
 var wrist=g.m16.WRIST
 for frame in 121:
  g._process(1./60.)
  assert((hand.transform*wrist).distance_to(palm.transform*wrist)<.0001)
  assert(veil.scale.is_equal_approx(Vector3.ONE))
  if frame==44:
   assert(veil.visible and veil.position.distance_to(g.m16.SOCKET)>.08)
  if frame==73:
   assert(not fingers.transform.is_equal_approx(palm.transform))
 assert(veil.visible and veil.position.is_equal_approx(g.m16.SOCKET))
 s.weapon_state=0
 g.receive(s.duplicate(),.016)
 g._process(2.)
 assert(not veil.visible and palm.position.is_zero_approx())
 s.clip=29
 g.receive(s.duplicate(),.016)
 g._process(.02)
 assert(crest.position.z>.02)
 s.reloading=true
 g.receive(s.duplicate(),.016)
 g._process(.71)
 assert(spent.visible and not cell.visible)
 await shot(g,"reach")
 g._process(.63)
 assert(hand.position.y<-.3 and cell.position.y<-.3)
 assert(cell.visible and spent.visible and spent.position.distance_to(cell.position)>.3)
 g._process(2.)
 assert(hand.position.is_zero_approx() and cell.position.is_zero_approx())
 assert(g.reload_time==0.)
 g.equip(28)
 assert(not g.gear.has_node("Crest"))
 assert(g.m16.elapsed==0.)
 print("M16 pose, reload and swap OK")
 g.close_game()

func shot(g,label):
 if "shot" not in OS.get_cmdline_user_args():return
 g.overview()
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
 g.save_frame("/tmp/m16-"+label+".png")
