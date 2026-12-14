extends SceneTree
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var models=g.buildings
 models.set_process(false)
 var row=[610,2,0,0,0,0,-90,255,1,2,1]
 models.sync([row])
 var radar=models.instances[610].radar
 assert(not radar.display.visible)
 var folded=radar.yoke.position.y
 for i in 96:radar.animate(1./60)
 assert(radar.display.visible and radar.yoke.position.y>folded+.2)
 row[9]=0
 for mask in 8:
  row[8]=1+3*mask
  models.sync([row])
  for i in 3:assert(radar.modules[i].visible==bool(mask&(1<<i)))
  for i in 48:radar.animate(1./60)
  assert(radar.pennant.visible==(mask>0))
  assert(radar.stage==[0,1,1,2,1,2,2,3][mask])
  for part in radar.modules:
   if part.visible:assert(absf(part.position.y)<.001)
 row[9]=1
 models.sync([row])
 assert(radar.sweep.get_shader_parameter("mode")==2)
 row[8]=10
 models.sync([row])
 assert(radar.sweep.get_shader_parameter("mode")==1)
 row[9]=3
 models.sync([row])
 radar.animate(.1)
 assert(radar.lens.emission.r>radar.lens.emission.b)
 row[9]=4
 models.sync([row])
 assert(not radar.display.visible)
 for i in 120:radar.animate(1./60)
 assert(absf(radar.speed)<.001)
 row[9]=5
 models.sync([row])
 radar.animate(1.2)
 assert(radar.dish.position.y<.85)
 row[0]=-1
 models.sync([row])
 assert(not models.instances[-1].radar.display.visible)
 if "shot" in OS.get_cmdline_user_args():
  g.hud.hide()
  await physics_frame
  await physics_frame
  var rows=[]
  for i in 4:
   var p=Vector3(28+(1.5-i)*1.3,3,-67)
   var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*5,1)
   p=g.get_world_3d().direct_space_state.intersect_ray(ray).get("position",p)
   rows.append([14+i,2,p.x*40,-p.z*40,p.y*40,0,69,255,[1,4,10,22][i],0,1])
  models.sync(rows)
  var center=models.instances[17].root.position+Vector3.UP*.81
  g.cam.position=center+Vector3(-.25,.44,-2.16)
  g.cam.look_at(center)
  for i in 16:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/radar-detail.png")
  center.x=28
  g.cam.position=center+Vector3(0,.71,-3.22)
  g.cam.look_at(center)
  rows[3][9]=1
  models.sync(rows)
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/radar-tiers.png")
  if "motion" in OS.get_cmdline_user_args():
   g.cam.position=center+Vector3(-.2,.43,-2.)
   g.cam.look_at(center)
   var one=rows[0]
   one[0]=623
   one[2]=center.x*40
   one[9]=2
   DirAccess.make_dir_recursive_absolute("/tmp/reforged-radar-seq")
   for i in 240:
    if i==48:one[9]=0
    if i==65:one[8]=4
    if i==92:one[8]=10
    if i==120:one[8]=22
    if i==150:one[9]=1
    if i==184:one[9]=3
    if i==205:one[9]=5
    models.sync([one])
    models._process(1./30)
    await RenderingServer.frame_post_draw
    var frame=root.get_texture().get_image()
    frame.resize(1280,720,Image.INTERPOLATE_LANCZOS)
    assert(frame.save_png("/tmp/reforged-radar-seq/%03d.png"%i)==OK)
 print("Radar deploy, 8 module combinations, alert, pause, collapse and preview OK")
 g.close_game()
