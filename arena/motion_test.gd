extends SceneTree

func _initialize():call_deferred("run")

func space(g,down):
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_SPACE
 ev.pressed=down
 g._input(ev)

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.settings.binds=g.settings.KEYS.duplicate()
 g.mode=g.ONLINE
 g.set_menu(false)
 var s={"map":g.MAP,"eye":[1200,2510,220],"angles":[0,90,0],"aim":[0,90],
 "hp":100,"weapon":22,"clip":30,"ammo":90,"team":2,"id":1,"dead":false,
 "reloading":false,"fade":[0,0,0,0],"players":[],"air_max":1,"air_used":0}
 g.receive(s.duplicate(),.016)
 var y=g.cam.position.y
 space(g,true)
 assert(g.read_move()&2 and g.read_move()&2)
 # Release and tap within the same frame. Each edge needs a separate command.
 space(g,false)
 space(g,true)
 space(g,false)
 assert(not g.read_move()&2)
 assert(g.read_move()&2)
 assert(not g.read_move()&2)
 assert(g.air_used==0 and g.cam.position.y==y)
 s.air_used=1
 s.eye=[1200,2510,260]
 g.receive(s.duplicate(),.016)
 assert(g.air_max==1 and g.air_used==1 and g.cam.position.y>y+.5)
 s.air_used=0
 s.eye=[1200,2510,220]
 g.receive(s.duplicate(),.016)
 assert(g.air_used==0 and g.cam.position.y==y)
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_3
 ev.pressed=true
 g._unhandled_input(ev)
 assert(g.link.actions.back()==15 and g.weapon==22)
 s.weapon=29
 s.clip=-1
 g.receive(s.duplicate(),.016)
 assert(g.weapon==29)
 g.equip_time=0.
 for sequence in [1,4]:
  s.anim=sequence
  s.anim_id=sequence
  g.receive(s.duplicate(),.016)
  assert(g.blade.thrust==(sequence==4) and g.blade.duration>0.)
  g._process(g.blade.duration*.43)
  assert(g.gear.rotation.length()>.1 and g.clip==-1)
  g._process(1.)
  assert(g.gear.rotation.length()<.01)
 print("Jump input edges, server air jumps, landing reset and both blade poses OK")
 g.close_game()
