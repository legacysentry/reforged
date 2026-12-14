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
 g.begin(g.TRAIN)
 g.captured=false
 g.practice.bots.clear()
 g.set_physics_process(false)
 g.cam.position=Vector3(32,4.9,-70)
 g.yaw=-1.
 g.pitch=2.
 g.equip_time=0.
 right(g,true)
 right(g,false)
 g.read_move()
 g._process(1.)
 assert(g.secondary.enabled and g.gear.get_node("Veil").visible)
 assert(is_equal_approx(g.cam.fov,69.))
 if "shot" in OS.get_cmdline_user_args():
  for i in 18:await process_frame
  root.get_texture().get_image().save_png("/tmp/veil.png")
 g.mode=g.ONLINE
 g.set_process(false)
 g.last_frame={"team_menu":false}
 for id in [16,17,15,22,18,3,8,27,28,29]:
  g.weapon=id
  g.clip=10 if id==18 else (12 if id==16 else 30)
  g.reserve=30
  g.equip(id)
  var fov=40 if id in [18,3] else (55 if id in [8,27] else 90)
  g.secondary.sync(id,23,fov)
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
  g.secondary.sync(id,0,90)
  g._process(1.)
  assert(is_equal_approx(g.cam.fov,69.) and not g.secondary.enabled)
  if id in [16,22]:assert(not g.gear.get_node("Veil").visible)
 g.set_menu(true)
 right(g,true)
 assert(g.read_move()==0)
 g.set_menu(false)
 assert(not g.read_move()&2048)
 print("Secondary input, item modes, scope and training veil OK")
 g.close_game()
