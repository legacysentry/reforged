extends SceneTree
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.mode=g.ONLINE
 var s={"map":g.MAP,"eye":[1200,2510,220],"angles":[0,90,0],"aim":[0,90],
 "hp":100,"armor":0,"weapon":20,"clip":100,"ammo":200,"team":2,"id":1,
 "dead":false,"reloading":false,"fade":[0,0,0,0],"players":[],"anim_id":1,"anim":4}
 g.receive(s.duplicate(true),.016)
 s.anim_id=2
 s.anim=1
 g.receive(s.duplicate(true),.016)
 assert(g.trace_pending)
 g._process(.016)
 assert(g.tracers._pending.size()==1 and g.tracers._pending[0][5])
 g.receive(s.duplicate(true),.016)
 assert(not g.trace_pending)
 s.weapon=4
 s.anim_id=3
 s.clip=-1
 g.receive(s.duplicate(true),.016)
 g._process(.4)
 assert(g.grenades.stage==1 and g.gear.get_node("Spark").visible)
 s.anim_id=4
 s.anim=2
 s.grenades=[[70,1200,2550,210]]
 s.players=[[2,2,1220,2590,200,0,0,0,0,true,0,1.,0,0,0,1]]
 g.receive(s.duplicate(true),.016)
 g._process(.14)
 g.fighters._process(.01)
 var actor=g.fighters.actors[2]
 assert(actor.orb.visible and not g.gear.get_node("Spark").visible)
 assert(g.gear.get_node("Gauntlet").visible)
 assert(g.grenades.flights[70][0].position==Vector3(30,5.25,-63.75))
 # A server point on the BSP floor must leave the visible orb above it.
 await physics_frame
 await physics_frame
 var start=Vector3(28.5,4.9,-70)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*10.,1))
 assert(hit and hit.normal.y>.99)
 var p=hit.position
 var landed=[[70,p.x*40.,-p.z*40.,p.y*40.]]
 g.grenades.sync(landed,[])
 var flight=g.grenades.flights[70]
 var orb=flight[0].get_child(0)
 for vertex in orb.mesh.get_faces():
  assert((orb.global_transform*vertex).y>=p.y)
 assert(flight[1].position==flight[0].position)
 var resting=flight[0].transform
 g.grenades.sync(landed,[])
 assert(flight[0].transform.is_equal_approx(resting))
 landed[0][3]+=20.
 g.grenades.sync(landed,[])
 assert(flight[0].position.is_equal_approx(p+Vector3.UP*.5))
 s.players[0][15]=2
 s.grenades=[]
 s.blasts=[[1200,2600,205,2.5]]
 g.receive(s.duplicate(true),.016)
 g.fighters._process(.15)
 g.fighters._process(.01)
 assert(not actor.orb.visible)
 assert(g.grenades.flights.is_empty())
 assert(g.grenades.find_children("*","OmniLight3D",false,false).size()==1)
 var b=g.buildings
 b.sync([[41,0,0,0,4000,0,0,1,0,0,1,2,10,400,32767,0,0,0]])
 var laser=b.instances[41]
 b._physics_process(.016)
 actor.model.position=Vector3(3,99,0)
 b._process(.016)
 assert(laser.contact and is_equal_approx(laser.end.x,2.68))
 actor.model.position.z=2
 b._process(.016)
 assert(is_equal_approx(laser.end.x,10.))
 g.cam.position=Vector3(5,100.6,0)
 b._process(.016)
 assert(is_equal_approx(laser.end.x,4.68))
 g.disconnect_session()
 print("Bonus tracer, throws, blast, local and allied laser occlusion OK")
 g.close_game()
