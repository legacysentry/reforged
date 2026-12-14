extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var t=preload("res://arena/pickups.gd").new()
 g.add_child(t)
 var rows=[]
 for i in 11:
  var power=i>=4 and i<=8
  var col=i-4 if power else (i-5 if i>=9 else i)
  var x=(col-(2. if power else 2.5))*.74
  rows.append([40+i,i,40*x,40 if power else 0,8 if power else 0,-90])
 t.sync(JSON.parse_string(JSON.stringify(rows)))
 assert(t.instances.size()==11)
 for i in 11:
  var p=t.instances[40+i]
  assert(p.mesh.mesh==t.templates[i].mesh)
  assert(p.mesh.get_surface_override_material(0)!=null)
  assert(p.base.is_equal_approx(Vector3(rows[i][2],rows[i][4],-rows[i][3])/40.))
 if "shot" in OS.get_cmdline_user_args():
  g.hud.hide()
  g.level.hide()
  g.cam.position=Vector3(0,1.53,2.1)
  g.cam.look_at(Vector3(0,.29,-.45))
  g.cam.fov=65
  var floor_mesh=MeshInstance3D.new()
  floor_mesh.mesh=PlaneMesh.new()
  floor_mesh.mesh.size=Vector2(12,12)
  floor_mesh.material_override=StandardMaterial3D.new()
  floor_mesh.material_override.albedo_color=Color("2e3549")
  g.add_child(floor_mesh)
  for i in 30:await process_frame
  t.set_process(false)
  for p in t.instances.values():p.mesh.rotation.y=0
  await process_frame
  await process_frame
  root.get_texture().get_image().save_png("/tmp/pickups.png")
 rows[0][1]=6
 t.sync(rows.slice(0,1))
 assert(t.instances.size()==1 and t.instances[40].kind==6)
 t.sync([])
 assert(t.instances.is_empty())
 t.clear()
 print("Pickups OK")
 g.close_game()
