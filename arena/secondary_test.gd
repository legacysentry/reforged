extends SceneTree
func _initialize():call_deferred("run")
func right(g,pressed):
 var ev=InputEventMouseButton.new()
 ev.button_index=MOUSE_BUTTON_RIGHT
 ev.pressed=pressed
 g._unhandled_input(ev)

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.settings.binds=g.settings.KEYS.duplicate()
 g.settings.values.fov=69
 g.mode=g.ONLINE
 g.set_menu(false)
 var s={"map":g.MAP,"eye":[1280,2800,196],"angles":[2,-1,0],"aim":[2,-1],
 "hp":100,"weapon":22,"clip":30,"ammo":30,"team":2,"id":1,"dead":false,
 "reloading":false,"fade":[0,0,0,0],"players":[]}
 for id in [16,17,15,22,18,3,8,27,28,29]:
  s.weapon=id
  s.clip=10 if id==18 else (12 if id==16 else 30)
  s.fov=40 if id in [18,3] else (55 if id in [8,27] else 90)
  s.weapon_state=23
  g.receive(s.duplicate(),.016)
  right(g,true)
  right(g,false)
  assert(g.read_move()&2048)
  assert(not g.read_move()&2048)
  right(g,true)
  assert(g.read_move()&2048 and g.read_move()&2048)
  right(g,false)
  assert(not g.read_move()&2048)
  g._process(.4)
  assert(g.secondary.enabled==(id in [16,17,15,22]))
  assert(g.secondary.scoped==(id in [18,3]))
  assert((g.cam.fov<60.)==(id in [18,3,8,27]))
  assert(g.gear.visible!=g.secondary.scoped)
  if id in [16,22]:assert(g.gear.get_node("Veil").visible)
  if "shot" in OS.get_cmdline_user_args() and id in [16,18,8]:
   for i in 12:await process_frame
   root.get_texture().get_image().save_png("/tmp/secondary-%d.png"%id)
  s.weapon_state=0
  s.fov=90
  g.receive(s.duplicate(),.016)
  if id==22:
   g._process(.72)
   assert(g.gear.get_node("Veil").visible and g.gear.get_node("Veil").scale.is_equal_approx(Vector3.ONE))
   assert(g.secondary.transition>0.)
   g._process(1.3)
  else:g._process(1.)
  assert(is_equal_approx(g.cam.fov,69.) and not g.secondary.enabled)
  if id in [16,22]:assert(not g.gear.get_node("Veil").visible)
 g.set_menu(true)
 right(g,true)
 assert(g.read_move()==0)
 g.set_menu(false)
 assert(not g.read_move()&2048)
 print("Secondary input, item modes, scope and server veil OK")
 g.close_game()
