extends SceneTree
# Offline gameplay regression. No native process or network.
func _initialize():
 call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 assert(g.valid)
 assert(g.level.spawns_ct.size()==20)
 g.begin(g.TRAIN)
 var p=g.practice
 for i in 70:await physics_frame
 assert(p.body.is_on_floor())
 assert(p.nav.navigation_mesh.get_polygon_count()>100)
 assert(not g.fighters.actors.is_empty())
 var start=p.body.position
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_SPACE
 ev.pressed=true
 Input.parse_input_event(ev)
 for i in 15:await physics_frame
 assert(p.body.position.y>start.y+.5)
 ev=ev.duplicate()
 ev.pressed=false
 Input.parse_input_event(ev)
 for i in 40:await physics_frame
 assert(p.body.is_on_floor())
 for bot in p.bots:
  bot.hp=0
  bot.delay=20.
 var target=p.bots[0]
 target.hp=100
 target.p=g.cam.position-g.cam.basis.z*1.5-Vector3.UP*1.4
 for i in 3:p.shoot()
 assert(p.kills==1 and p.clip==27)
 p.step(.01,8192)
 assert(p.reload_time>0)
 for i in 100:await physics_frame
 assert(p.clip==30)
 g.disconnect_session()
 assert(g.mode==0 and g.menu)
 await process_frame
 print("Arena offline OK")
 quit()
