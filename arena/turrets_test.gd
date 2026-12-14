extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var t=g.turrets
 var rows=[]
 for i in 4:
  rows.append([40+i,1+i%2,0,(i-1.5)*64,0,180,i+1,0,0,.8,0,3,0,0])
 t.sync(JSON.parse_string(JSON.stringify(rows)))
 assert(t.instances.size()==4)
 for i in 4:
  var ob=t.instances[40+i]
  assert(ob.root.position.is_equal_approx(Vector3(0,0,(1.5-i)*1.6)))
  assert(ob.head.basis.z.normalized().is_equal_approx(Vector3.LEFT))
  assert(ob.halo.visible==(i>=2))
  assert(ob.head.get_node("Crown").visible==(i==3))
 if "shot" in OS.get_cmdline_user_args():
  g.hud.hide()
  g.cam.position=Vector3(32,4.9,-70)
  g.cam.look_at(Vector3(32,3.2,-65))
  for ob in t.instances.values():
   ob.root.rotation.y=-PI/2
   var p=ob.root.position.rotated(Vector3.UP,PI/2)+Vector3(32,3,-65)
   var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*5,1)
   await physics_frame
   var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
   ob.root.position=hit.get("position",p)
  for i in 40:await process_frame
  root.get_texture().get_image().save_png("/tmp/watchers.png")
 assert(g.tracers._pending.is_empty())
 # Two watchers in the courtyard. A firing animation alone must not emit anything.
 var demo=[[60,1,1180,2600,124,-20,3,0,1,1,0,3,0,0],
           [61,2,1380,2560,124,-155,4,0,1,1,0,3,0,0]]
 await physics_frame
 for row in demo:
  var p=Vector3(row[2],row[4],-row[3])/40.
  var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*5,1)
  var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
  row[4]=hit.get("position",p).y*40.
 t.sync(demo)
 for i in 12:t._process(.02)
 assert(g.tracers._pending.is_empty())
 demo[0].append_array([36,1400,2520,168])
 demo[1].append_array([37,1150,2453,173])
 t.sync(demo)
 t.sync(demo)
 assert(g.tracers._pending.size()==2)
 assert(g.tracers._pending[0][2].is_equal_approx(Vector3(35,4.2,-63)))
 assert(g.tracers._pending[0][1].distance_to(t.instances[60].head.global_position)>.35)
 g.tracers.set_process(false)
 await physics_frame
 await physics_frame
 assert(g.tracers._active.size()==2)
 if "shot" in OS.get_cmdline_user_args():
  g.cam.position=Vector3(32,5.25,-69)
  g.cam.look_at(Vector3(32,4,-64))
  for s in g.tracers._active:s.age=s.flight*.32
  g.tracers._process(.01)
  for i in 12:await process_frame
  root.get_texture().get_image().save_png("/tmp/watcher-trails.png")
 g.tracers.clear()
 demo[0][11]=1
 demo[0][14]=38
 t.sync([demo[0]])
 assert(g.tracers._pending.is_empty())
 rows[0][11]=1
 rows[1][11]=2
 rows[1][5]=90
 t.sync(rows.slice(0,2))
 assert(t.instances.size()==2)
 assert(not t.instances[40].head.visible and not t.instances[41].base.visible)
 for i in 20:t._process(.02)
 assert(t.instances[41].head.basis.z.normalized().is_equal_approx(Vector3.FORWARD))
 t.sync([])
 assert(t.instances.is_empty())
 print("Turrets OK")
 g.close_game()
