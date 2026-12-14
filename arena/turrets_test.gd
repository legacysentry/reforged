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
  assert(ob.head.get_node("Wings").visible==(i>=1))
  assert(ob.head.get_node("Mantle").visible==(i>=2))
  assert(ob.halo.visible==(i>=2))
  assert(not ob.drone.visible)
  assert(is_equal_approx(ob.head.position.y,t.PIVOT[i+1]))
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
  g.save_frame("/tmp/watchers.png")
 assert(g.tracers._pending.is_empty())
 # Assemble the fourth tier in place, then fly the drone back to its dock.
 var upgrade=rows[0].duplicate()
 var first=t.instances[40]
 upgrade[6]=4
 upgrade[12]=7
 upgrade[13]=1
 t.sync([upgrade])
 assert(first.base.get_node("Armour").visible)
 for label in ["Dock","Drone","Optics","Panniers"]:assert(first.head.get_node(label).visible)
 assert(is_equal_approx(first.head.position.y,t.PIVOT[1]))
 t._process(.2)
 assert(first.head.position.y>t.PIVOT[1] and first.head.position.y<t.PIVOT[4])
 t._process(.3)
 assert(first.slides.is_empty() and is_equal_approx(first.head.position.y,t.PIVOT[4]))
 assert(first.drone.position.is_equal_approx(t.DOCK))
 upgrade[12]=8
 t.sync([upgrade])
 assert(first.drone.visible and not first.head.get_node("Optics").visible)
 assert(not first.head.get_node("Panniers").visible and first.head.get_node("Dock").visible)
 t._process(.8)
 assert(first.drone.position.distance_to(t.DOCK)>.6)
 upgrade[12]=4
 t.sync([upgrade])
 t._process(.35)
 assert(first.drone.position.distance_to(t.DOCK)>.1)
 t._process(.4)
 assert(first.drone.position.is_equal_approx(t.DOCK) and first.drone.rotation.is_zero_approx())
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
 var active=t.instances[60]
 assert(not active.flash.visible and active.spin==0.)
 demo[0].append_array([36,1400,2520,168])
 demo[1].append_array([37,1150,2453,173])
 t.sync(demo)
 t.sync(demo)
 assert(g.tracers._pending.size()==2)
 assert(g.tracers._pending[0][2].is_equal_approx(Vector3(35,4.2,-63)))
 assert(g.tracers._pending[0][1].is_equal_approx(active.flash.global_position))
 assert(active.flash.position.z>active.rotor.get_aabb().end.z)
 assert(active.flash.visible and active.spin>0.)
 t._process(.03)
 var kick=active.rotor.position.z
 var speed=active.spin
 assert(kick<-.02 and active.flash.visible and active.rotor.rotation.z>0.)
 t.sync(demo)
 t._process(.09)
 assert(active.rotor.position.z>kick and not active.flash.visible)
 assert(active.spin<speed and active.spin>0.)
 t._process(.4)
 assert(is_zero_approx(active.rotor.position.z))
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
  g.save_frame("/tmp/watcher-trails.png")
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
 # A rocket can be visible independently of its watcher.
 var rockets=t.rockets
 rockets.set_process(false)
 t.sync([],[[267,0,40,120,-30,90],[-1,0,0,0,0,0],[12,NAN,0,0,0,0]])
 assert(rockets.flights.size()==1)
 var flight=rockets.flights[267]
 assert(flight.pos.is_equal_approx(Vector3(0,3,-1)))
 assert(flight.dir.is_equal_approx(Vector3(0,.5,-sqrt(.75))))
 rockets._process(.01)
 assert(rockets.mesh.get_surface_count()==1)
 t.sync([],[[267,0,80,140,-30,90]])
 rockets._process(.01)
 assert(flight.history.size()==2)
 assert(rockets.mesh.get_surface_count()==1)
 t.sync([])
 assert(not flight.visible)
 rockets._process(.03)
 assert(rockets.mesh.get_surface_count()==1)
 t.sync([],[[267,0,40,120,-30,90]])
 assert(flight.history.size()==1)
 t.sync([],[[267,800,40,120,-30,90]])
 assert(flight.history.size()==1)
 t.sync([])
 rockets._process(.01)
 assert(not rockets.mesh.get_surface_count())
 rockets._process(.3)
 assert(rockets.flights.is_empty() and not rockets.mesh.get_surface_count())
 t.sync([],[[267,0,40,120,-30,90]])
 t.clear()
 assert(rockets.flights.is_empty())
 if "shot" in OS.get_cmdline_user_args():
  var watcher=demo[0].slice(0,14)
  watcher[11]=3
  watcher[6]=4
  for i in 12:
   t.sync([watcher],[[267,watcher[2]+20+i*10,watcher[3]-8-i*3.6,watcher[4]+44,0,-20]])
   rockets._process(.01)
  for i in 12:await RenderingServer.frame_post_draw
  g.save_frame("/tmp/watcher-rocket.png")
 print("Turrets and rocket visuals OK")
 g.close_game()
