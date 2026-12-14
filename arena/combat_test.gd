extends SceneTree
# Replay the adapter's JSON rows through the full client without network access.
func _initialize():call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.hud.hide()
 var actor=[3,1,1210,2660,196,73,0,0,0,false,0,1.,0,0.]
 var watcher=[60,2,1090,2540,160,45,3,0,1,1,0,3,0,0,7,1300,2700,210]
 var s={"map":"de_dust2_2x2","eye":[1200,2510,220],"angles":[0,90,0],"aim":[0,90],
 "hp":100,"armor":0,"weapon":22,"clip":30,"ammo":90,"team":2,"id":1,"kills":0,
 "dead":false,"reloading":false,"fade":[0,0,0,0],"players":[actor],"turrets":[watcher]}
 g.receive(JSON.parse_string(JSON.stringify(s)),.016)
 var f=g.fighters.actors[3]
 assert(not f.burst and g.tracers._pending.size()==1)
 watcher[14]=8
 watcher[15]=1207
 watcher[16]=2645
 watcher[17]=207
 g.receive(JSON.parse_string(JSON.stringify(s)),.016)
 assert(not f.burst and g.tracers._pending.size()==2)
 actor[12]=1
 actor[13]=27.3
 watcher.resize(14)
 g.receive(JSON.parse_string(JSON.stringify(s)),.016)
 assert(f.burst and f.burst.visible)
 assert(f.burst.global_position.is_equal_approx(Vector3(1207,207,-2645)/40.))
 g.fighters._process(.37)
 g.receive(JSON.parse_string(JSON.stringify(s)),.37)
 assert(not f.burst.visible)
 actor[12]=0
 s.impacts=[[1210,2656,218]]
 g.receive(JSON.parse_string(JSON.stringify(s)),.1)
 assert(f.burst.visible and f.burst.global_position.is_equal_approx(Vector3(1210,218,-2656)/40.))
 print("Integrated sentry miss, delayed confirmed hit and player impact OK")
 g.close_game()
