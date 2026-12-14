extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var t=g.buildings
 var rows=[
  [41,0,0,0,0,0,180,1,0,0,1,2,10,120,-32767,0,0,0],
  [42,1,0,0,0,0,90,0,0,0,1],
  [43,1,0,0,0,0,90,1,0,0,4],
  [44,2,0,0,0,0,90,0,22,0,1],
 ]
 t.sync(JSON.parse_string(JSON.stringify(rows)))
 assert(t.instances.size()==4)
 assert(t.instances[41].root.basis.y.is_equal_approx(Vector3.LEFT))
 assert(t.instances[41].reach==3.)
 assert(t.instances[43].root.get_node("Pinions").visible)
 assert(not t.instances[42].root.get_node("Ampoules").visible)
 assert(t.instances[44].root.get_node("Rune2").visible)
 await physics_frame
 await physics_frame
 await process_frame
 await process_frame
 assert(t.rays.get_surface_count()==1)
 if "shot" in OS.get_cmdline_user_args():
  g.hud.hide()
  g.cam.position=Vector3(28,4.9,-70.86)
  g.cam.look_at(Vector3(28,3.8,-67))
  await physics_frame
  for i in range(1,4):
   var p=Vector3(28+(2-i)*1.66,3,-67)
   var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*5,1)
   p=g.get_world_3d().direct_space_state.intersect_ray(ray).get("position",p)
   rows[i][2]=p.x*40
   rows[i][3]=-p.z*40
   rows[i][4]=p.y*40
  rows[0][2]=30.26*40
  rows[0][3]=67.65*40
  rows[0][4]=rows[1][4]+4.1
  rows[0][13]=120
  rows[0][14]=0
  rows[0][16]=32767
  t.sync(rows)
  for i in 38:await process_frame
  t.instances[44].moving.rotation.y=.35
  t.set_process(false)
  for i in 4:await process_frame
  root.get_texture().get_image().save_png("/tmp/buildings.png")
 rows[0][11]=3
 rows[1][1]=2
 t.sync(rows.slice(0,2))
 assert(t.instances.size()==2 and t.instances[42].kind==2 and t.instances[41].reach==0.)
 g.last_frame={"id":32}
 rows[2].append_array([0,0,0,0,0,0,2147483648])
 t.sync([rows[2]])
 t._process(.01)
 assert(t.rays.get_surface_count()==1)
 rows[2][17]=1
 t.sync([rows[2]])
 t._process(.01)
 assert(t.rays.get_surface_count()==0)
 var actor=[1,1,160,40,36,90,0,0,0,0,0,0.]
 g.fighters.sync([actor],32,1,.01)
 t._process(.01)
 assert(t.rays.get_surface_count()==0)
 actor[11]=1.
 g.fighters.sync([actor],32,1,.01)
 t._process(.01)
 assert(t.rays.get_surface_count()==1)
 g.fighters.sync([],32,1,.01)
 t._process(.01)
 assert(t.rays.get_surface_count()==0)
 t.clear()
 assert(t.instances.is_empty())
 print("Devices OK")
 g.close_game()
