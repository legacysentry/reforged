extends Node3D
# Entirely local training. Never runs for a connected client.
var body=CharacterBody3D.new()
var nav=NavigationRegion3D.new()
var bots=[]
var spawn:Vector3
var health=100
var kills=0
var deaths=0
var clip=30
var reload_time=0.
var cooldown=0.
var respawn=0.
var game
var ready_for_paths=false
var jump_held=false
var slash_side=false

func setup(parent):
 game=parent
 spawn=game.level.spawns_ct[0]
 body.collision_layer=2
 body.collision_mask=1
 body.floor_snap_length=.45
 var collision=CollisionShape3D.new()
 collision.shape=CapsuleShape3D.new()
 collision.shape.radius=.35
 collision.shape.height=1.8
 body.add_child(collision)
 add_child(body)
 body.position=spawn
 var mesh=NavigationMesh.new()
 mesh.geometry_parsed_geometry_type=NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
 mesh.cell_size=.125
 mesh.cell_height=.125
 mesh.agent_height=1.75
 mesh.agent_radius=.375
 mesh.agent_max_climb=.5
 mesh.agent_max_slope=48
 mesh.region_min_size=1.
 nav.navigation_mesh=mesh
 add_child(nav)
 NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map,.125)
 NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map,.125)
 var src=NavigationMeshSourceGeometryData3D.new()
 NavigationServer3D.parse_source_geometry_data(mesh,src,game.level)
 NavigationServer3D.bake_from_source_geometry_data(mesh,src)
 nav.navigation_mesh=mesh
 for i in 5:
  bots.append({"id":i+2,"p":Vector3.ZERO,"hp":0,"delay":.1+i*.36,"yaw":0.,"path":[],"next":0.,"attack":1.5})
 print("Training navigation polygons: ",mesh.get_polygon_count())

func ray(a,b):
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func shoot(melee=false,thrust=false):
 var a=game.cam.position
 var dir=-game.cam.basis.z
 var limit=a+dir*(1.9 if melee else 150.)
 var hit=ray(a,limit)
 var end=hit.get("position",limit)
 var victim=null
 for bot in bots:
  if bot.hp<=0:continue
  for height in [.4,.9,1.43]:
   var pt=Geometry3D.segment_intersects_sphere(a,end,bot.p+Vector3.UP*height,.43)
   if not pt.is_empty():
    end=pt[0]
    victim=bot
 if victim!=null:
  victim.hp-= (80 if thrust else 45) if melee else 35
  game.marker=.14
  game.fighters.hit(victim.id,end)
  if victim.hp<=0:
   kills+=1
   victim.delay=3.
   game.fighters.die(victim.id)
 if melee:
  slash_side=not slash_side
  game.blade.play(4 if thrust else (6 if slash_side else 7))
  cooldown=.82 if thrust else .4
  if victim!=null or hit:
   game.sparks(end,"78f8ed",6,.14)
   game.sound("confirm",-14)
  return
 game.impact(end)
 clip-=1
 cooldown=.105

func step(dt,buttons):
 var map=get_world_3d().navigation_map
 if NavigationServer3D.map_get_iteration_id(map)==0:return
 if health<=0:
  respawn-=dt
  if respawn<=0:
   health=100
   body.position=spawn
   body.velocity=Vector3.ZERO
   clip=30
   reload_time=0.
  else:buttons=0
 var axis=Vector3(float(bool(buttons&1024))-float(bool(buttons&512)),0,float(bool(buttons&16))-float(bool(buttons&8)))
 var wish=axis.normalized().rotated(Vector3.UP,deg_to_rad(game.yaw-90.))*(3. if buttons&4 else (3.25 if buttons&4096 else 6.25))
 body.velocity.x=move_toward(body.velocity.x,wish.x,dt*44.)
 body.velocity.z=move_toward(body.velocity.z,wish.z,dt*44.)
 body.velocity.y-=20.*dt
 if body.is_on_floor():game.air_used=0
 if buttons&2 and not jump_held:
  if body.is_on_floor():body.velocity.y=6.75
  elif game.air_used<game.air_max:
   body.velocity.y=6.75
   game.air_used+=1
 jump_held=bool(buttons&2)
 # Raise the capsule only for a clear step, retaining floor snap.
 var planar=Vector3(body.velocity.x,0,body.velocity.z)*dt
 if body.is_on_floor() and planar.length_squared()>.00001 and body.test_move(body.transform,planar):
  var lift=Vector3.UP*.43
  if not body.test_move(body.transform,lift) and not body.test_move(body.transform.translated(lift),planar):
   var down=KinematicCollision3D.new()
   if body.test_move(body.transform.translated(lift+planar),-lift,down) and down.get_normal().y>.7:
    body.position.y+=maxf(0.,lift.y+down.get_travel().y)
 body.move_and_slide()
 if body.is_on_floor():game.air_used=0
 if body.position.y < -100:body.position=spawn
 var eye=body.position+Vector3.UP*(.1 if buttons&4 else .68)
 game.cam.position=eye
 cooldown-=dt
 if game.weapon==29:
  reload_time=0.
  if cooldown<=0 and game.equip_time<=0 and buttons&(1|2048):shoot(true,bool(buttons&2048))
 elif reload_time>0.:
  reload_time=maxf(0,reload_time-dt)
  if reload_time==0.:clip=30
 elif (buttons&8192 or clip==0) and clip<30:
  reload_time=1.45
  game.sound("charge",-12)
 elif buttons&1 and cooldown<=0:shoot()
 var players=[]
 var goal=NavigationServer3D.map_get_closest_point(map,body.position-Vector3.UP*.89)
 for bot in bots:
  if bot.hp<=0:
   bot.delay-=dt
   if bot.delay>0:continue
   var best=INF
   for i in 24:
    var p=NavigationServer3D.map_get_closest_point(map,goal+Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*randf_range(9.,21.))
    var d=absf(p.distance_to(goal)-14.)
    if d>=best:continue
    var path=NavigationServer3D.map_get_path(map,p,goal,true)
    if path.size()<2 or path[-1].distance_to(goal)>1.:continue
    best=d
    bot.p=p
   if best==INF:continue
   bot.hp=100
   bot.next=0.
   bot.attack=2.
  bot.next-=dt
  if bot.next<=0:
   bot.path=Array(NavigationServer3D.map_get_path(map,bot.p,goal,true))
   bot.next=randf_range(.35,.68)
  while bot.path.size() and bot.p.distance_to(bot.path[0])<.15:bot.path.pop_front()
  var delta=eye-bot.p
  var visible_target=delta.length()<18. and ray(bot.p+Vector3.UP*1.35,eye).is_empty()
  if bot.path.size() and (not visible_target or delta.length()>5.):
   var to=bot.path[0]
   bot.p=bot.p.move_toward(to,dt*3.55)
   if not visible_target:delta=to-bot.p
  bot.yaw=rad_to_deg(atan2(-delta.z,delta.x))
  bot.attack-=dt
  var firing=visible_target and bot.attack<=0. and health>0
  if firing:
   bot.attack=randf_range(1.3,2.4)
   health=maxi(0,health-6)
   game.damage=.4
   if health==0:
    deaths+=1
    respawn=2.5
  var tilt=rad_to_deg(atan2(bot.p.y+1.43-eye.y,Vector2(delta.x,delta.z).length())) if visible_target else 0.
  players.append([bot.id,1,bot.p.x*40,-bot.p.z*40,bot.p.y*40+36,bot.yaw,0,0,0,firing,tilt])
 game.fighters.sync(players,1,2,dt)
 game.tracers.sync(players,1)
 game.hp=health
 game.clip=clip
 game.frags=kills
 game.reserve=-1
 game.reload_time=reload_time
