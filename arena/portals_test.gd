extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var p=g.portals
 var rows=[[73,0,-903,-816.6,129,0,0,0],[74,1,640.5,-383,5.4,90,90,0],[75,2,0,0,40,-90,0,0]]
 p.sync(JSON.parse_string(JSON.stringify(rows)))
 assert(p.instances.size()==3)
 var first=p.instances[73].root
 assert(first.position.is_equal_approx(Vector3(-903,129,816.6)/40.))
 assert(first.basis.z.is_equal_approx(Vector3.RIGHT))
 assert(p.instances[74].root.basis.z.is_equal_approx(Vector3.UP))
 assert(p.instances[74].root.basis.y.is_equal_approx(Vector3.BACK))
 assert(p.instances[75].root.basis.z.is_equal_approx(Vector3.DOWN))
 if "shot" in OS.get_cmdline_user_args():
  g.hud.hide()
  g.cam.position=first.position+Vector3(3.2,1.36,.71)
  g.cam.look_at(p.instances[73].mid)
  g.cam.fov=52
  for i in 30:await process_frame
  root.get_texture().get_image().save_png("/tmp/portals.png")
 var exit_eye=p.instances[74].mid+Vector3.UP*1.25
 p.sync(rows.slice(0,1))
 p.passage(p.instances[73].mid,exit_eye)
 assert(p.instances[73].pulse>0. and p.exit_time>0.)
 p.sync(rows)
 assert(p.instances[74].pulse>0. and p.exit_time==0.)
 p.sync([])
 assert(p.instances.is_empty())
 p.sync([[74,1,-247,2127.5,-120.8,0,0,0]])
 var bridge_light=p.instances[74].light
 assert(is_equal_approx(bridge_light.omni_range,4.8))
 p.sync([rows[1]])
 assert(is_equal_approx(bridge_light.omni_range,2.75))
 p.clear()
 print("Portal transforms and passage OK")
 g.close_game()
