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
