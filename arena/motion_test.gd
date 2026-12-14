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
 g.begin(g.TRAIN)
 var p=g.practice
 p.bots.clear()
 for i in 12:await physics_frame
 for pos in g.level.spawns_ct:
  if p.ray(pos,pos+Vector3.UP*4).is_empty():
   p.body.position=pos
   break
 for i in 20:await physics_frame
 assert(p.body.is_on_floor())
 var y=p.body.position.y
 space(g,true)
 for i in 16:await physics_frame
 assert(g.air_used==0 and p.body.position.y>y+.5)
 # Release and tap within the same frame.
 space(g,false)
 space(g,true)
 space(g,false)
 for i in 5:await physics_frame
 assert(g.air_used==1 and p.body.velocity.y>4)
 var speed=p.body.velocity.y
 space(g,true)
 space(g,false)
 for i in 4:await physics_frame
 assert(p.body.velocity.y<speed and g.air_used==1)
 for i in 54:await physics_frame
 assert(p.body.is_on_floor() and g.air_used==0)
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_3
 ev.pressed=true
 g._unhandled_input(ev)
 assert(g.weapon==29)
 g.equip_time=0.
 var ammo=p.clip
 for mask in [1,2048]:
  p.cooldown=0
  p.step(.01,mask)
  assert(g.blade.thrust==(mask==2048) and g.blade.duration>0.)
  g._process(g.blade.duration*.43)
  assert(g.gear.rotation.length()>.1 and p.clip==ammo)
  g._process(1.)
  assert(g.gear.rotation.length()<.01)
 print("Air jump, landing reset and both blade poses OK")
 g.close_game()
