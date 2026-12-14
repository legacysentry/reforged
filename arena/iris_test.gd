extends SceneTree
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.hud.hide()
 var devices=g.buildings
 devices.set_process(false)
 var row=[41,0,0,0,0,0,0,0,0,0,1,1,10,120,32767,0,0,0]
 devices.sync([row])
 var iris=devices.instances[41].iris
 devices._process(.08)
 assert(iris.lamps[0].emission_energy_multiplier!=iris.lamps[2].emission_energy_multiplier)
 row[11]=2
 devices.sync([row])
 devices._process(.6)
 assert(is_equal_approx(iris.bezel.rotation.y,PI/3.))
 assert(iris.glow.visible and iris.lens.emission.r>iris.lens.emission.b)
 row[11]=3
 devices.sync([row])
 devices._process(.34)
 assert(not iris.glow.visible)
 devices._process(.67)
 assert(iris.glow.visible)
 row[11]=0
 row[7]=2
 devices.sync([row])
 assert(not iris.glow.visible)
 row[0]=-1
 row[7]=1
 devices.sync([row])
 assert(not devices.instances[-1].iris.glow.visible)
 row[0]=42
 row[11]=2
 devices.sync([row])
 var blue=devices.instances[42].iris
 assert(blue.lens.emission.b>blue.lens.emission.r)
 if "shot" in OS.get_cmdline_user_args():
  await physics_frame
  await physics_frame
  if "motion" in OS.get_cmdline_user_args():root.size=Vector2i(960,540)
  var start=Vector3(28.5,4.9,-70)
  var ray=PhysicsRayQueryParameters3D.create(start,start+Vector3.BACK*100.,1)
  var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
  var n=hit.normal
  var p=hit.position+n*.104
  row=[41,0,p.x*40.,-p.z*40.,p.y*40.,0,rad_to_deg(atan2(-n.z,n.x)),0,0,0,1,2,10,120,n.x*32767,-n.z*32767,n.y*32767,0]
  devices.sync([row])
  await physics_frame
  await physics_frame
  g.cam.position=p+n*.38+Vector3.UP*.064-Vector3.UP.cross(n)*.21
  g.cam.look_at(p)
  for i in 12:
   devices._process(.06)
   await process_frame
  await RenderingServer.frame_post_draw
  g.save_frame("/tmp/iris.png")
  if "motion" in OS.get_cmdline_user_args():
   devices.clear()
   DirAccess.make_dir_recursive_absolute("/tmp/reforged-iris-seq")
   var frames:Array[Image]=[]
   for frame in 80:
    row[7]=2 if frame<8 else 0
    row[11]=0 if frame<8 else (1 if frame<26 else (2 if frame<56 else 3))
    devices.sync([row])
    devices._physics_process(0.)
    var angle=.68-.41*sin(frame*PI/80.)
    g.cam.position=p+(n*cos(angle)-Vector3.UP.cross(n)*sin(angle))*.406+Vector3.UP*.064
    g.cam.look_at(p)
    devices._process(1./20.)
    await process_frame
    await RenderingServer.frame_post_draw
    frames.append(root.get_texture().get_image())
   for frame in frames.size():
    frames[frame].save_jpg("/tmp/reforged-iris-seq/%03d.jpg"%frame,.96)
 print("Iris animation OK")
 g.close_game()
