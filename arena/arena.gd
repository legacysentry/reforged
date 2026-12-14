extends Node3D
const LIGHTING=preload("res://arena/ruins/lighting.gd")
const ONLINE=2
const NET=preload("res://arena/transport.gd")
const MAP="de_dust2_2x2"
var link=NET.new()
var settings=preload("res://arena/settings.gd").new()
var sun=DirectionalLight3D.new()
var dust=CPUParticles3D.new()
var mode=0
var level=preload("res://arena/level.gd").new()
var fighters=preload("res://arena/fighters.gd").new()
var buildings=preload("res://arena/buildings.gd").new()
var placement=preload("res://arena/placement.gd").new()
var portals=preload("res://arena/portals.gd").new()
var impacts=preload("res://arena/impacts.gd").new()
var tracers=preload("res://arena/tracers.gd").new()
var wall_marks=preload("res://arena/wall_marks.gd").new()
var trace_pending=false
var grenades=preload("res://arena/grenades.gd").new()
var pickups=preload("res://arena/pickups.gd").new()
var turrets=preload("res://arena/turrets.gd").new()
var cam=Camera3D.new()
var chat=preload("res://arena/chat.gd").new()
var front=preload("res://arena/front.gd").new()
var hud=preload("res://arena/hud.gd").new()
var arsenal=preload("res://arena/arsenal.gd").new()
var gear
var m16=preload("res://arena/arsenal/m16.gd").new()
var secondary=preload("res://arena/secondary.gd").new()
var blade=preload("res://arena/blade.gd").new()
var jump_edges=[]
var jumping=false
var air_max=0
var air_used=0
var jump_hint=0.
var held_id=-1
var equip_time=0.
var models={}
var flash
var finishes={}
var sounds={}
var muted=false
var menu=true
var show_scores=false
var valid=false
var status=""
var hp=100
var clip=30
var reserve=-1
var frags=0
var team=0
var weapon=22
var yaw=0.
var pitch=0.
var kick=0.
var marker=0.
var ads=0.
var damage=0.
var phase=0.
var reload_time=0.
var buttons=0
var recoil=Vector2.ZERO
var fade=Color.TRANSPARENT
var captured=false
var music=AudioStreamPlayer.new()
var snap_eye=Vector3.ZERO
var last_frame={}
var args=OS.get_cmdline_user_args()

func _ready():
 get_tree().auto_accept_quit=false
 add_child(level)
 add_child(fighters)
 add_child(turrets)
 add_child(pickups)
 add_child(portals)
 add_child(buildings)
 add_child(placement)
 add_child(tracers)
 add_child(wall_marks)
 tracers.wall_contact.connect(wall_marks.impact)
 grenades.exploded.connect(wall_marks.blast)
 add_child(grenades)
 add_child(cam)
 cam.near=.023
 cam.far=240
 cam.fov=71
 lighting()
 settings.applied.connect(apply_settings)
 apply_settings()
 valid=level.load_map(NET.game_dir()+"/cstrike/maps/"+MAP+".bsp") and not level.spawns_ct.is_empty()
 if valid:
  for finish in finishes.values():level.shelter.bind_material(finish)
 if not valid:status="Нет карты de_dust2_2x2.bsp. Проверь папку "+NET.game_dir()
 overview()
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.setup(self)
 hud.add_child(front)
 front.setup(self)
 add_child(chat)
 chat.hide()
 link.chat_chunk.connect(chat.chunk)
 chat.outgoing.connect(link.send_line)
 chat.opened.connect(chat_focus)
 equip(22)
 flash=OmniLight3D.new()
 cam.add_child(flash)
 flash.light_color=Color("78f8ed")
 flash.light_energy=0.
 flash.omni_range=2.2
 flash.position=Vector3(.1,0.,-.45)
 add_child(music)
 muted=DisplayServer.get_name()=="headless"
 if not muted:
  music.stream=preload("res://medieval_forest_fantasy.ogg")
  update_music()
  music.play()
 if "check-runtime" in args:check_runtime()
 elif "arena-shot" in args:capture()
 elif "connect" in args:join_server()

func check_runtime():
 if not valid:
  push_error(status)
  get_tree().quit(1)
  return
 var error=link.start(true)
 if error:
  push_error(error)
  get_tree().quit(1)
  return
 var child=link.pid
 var deadline=Time.get_ticks_msec()+30000
 while not link.port and not link.failed and Time.get_ticks_msec()<deadline:
  await get_tree().process_frame
  link.poll(get_process_delta_time())
 var connected=link.port!=0
 link.stop()
 deadline=Time.get_ticks_msec()+6000
 while OS.is_process_running(child) and Time.get_ticks_msec()<deadline:
  await get_tree().process_frame
 if OS.is_process_running(child):
  OS.kill(child)
  push_error("Engine did not shut down after the offline check")
  get_tree().quit(1)
 elif not connected:
  push_error("Engine exited without an authenticated snapshot")
  get_tree().quit(1)
 else:
  print("Reforged runtime OK: map, engine, authenticated loopback and shutdown")
  get_tree().quit()

func supported(id):
 return arsenal.supports(id)

func equip(id):
 if held_id==id:return
 if gear:gear.hide()
 m16.reset()
 blade.reset()
 grenades.play(0)
 held_id=id
 equip_time=.23
 kick=0.
 ads=0.
 reload_time=0.
 if not supported(id):return
 if not models.has(id):
  var model=arsenal.create(id)
  cam.add_child(model)
  model.scale=Vector3.ONE*.38
  var detailed=id in [22,28]
  finish_model(model,detailed)
  if detailed:
   # Soft reflected light for the view model only. No fog or level lighting.
   var fill=DirectionalLight3D.new()
   fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
   fill.light_cull_mask=2
   fill.light_indirect_energy=0.
   fill.light_volumetric_fog_energy=0.
   fill.light_specular=.28
   fill.light_energy=2.15
   fill.rotation=Vector3(-.72,-.74,0.)
   model.add_child(fill)
  for part in model.find_children("*","MeshInstance3D"):
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
   part.set_instance_shader_parameter("first_person",valid)
   if detailed:part.layers=3
  model.hide()
  models[id]=model
 gear=models[id]

func weapon_title():
 if not supported(weapon):return "СНАРЯЖЕНИЕ"
 return arsenal.title(weapon)

func overview():
 cam.fov=71
 cam.position=Vector3(39.2,7.6,-76)
 cam.look_at(Vector3(28.6,3.4,-61.4))

func save_frame(path):
 var image=get_viewport().get_texture().get_image()
 if get_viewport().use_hdr_2d:
  # Convert before quantizing dark gradients to 8 bits.
  var output=Image.create_empty(image.get_width(),image.get_height(),false,Image.FORMAT_RGB8)
  for y in image.get_height():
   for x in image.get_width():
    output.set_pixel(x,y,image.get_pixel(x,y).linear_to_srgb())
  image=output
 image.save_png(path)

func capture():
 for i in 28:await RenderingServer.frame_post_draw
 save_frame("/tmp/citadel.png")
 if valid:
  hud.hide()
  for i in 12:await RenderingServer.frame_post_draw
  save_frame("/tmp/arena-map.png")
 close_game()

func join_server():
 if not valid:return
 disconnect_session()
 status=link.start()
 link.actions.append("23 %d"%settings.values.effects)
 if not status.is_empty():return
 air_max=0
 air_used=0
 jump_hint=0.
 secondary.reset()
 mode=ONLINE
 team=0
 recoil=Vector2.ZERO
 fade=Color.TRANSPARENT
 reload_time=0.
 marker=0.
 frags=0
 last_frame={}
 hp=100
 clip=30
 kick=0.
 damage=0.
 ads=0.
 yaw=0.
 pitch=0.
 set_menu(false)

func disconnect_session():
 chat.reset()
 if mode==ONLINE:link.stop()
 fighters.clear()
 turrets.clear()
 pickups.clear()
 portals.clear()
 buildings.clear()
 placement.clear()
 impacts.clear()
 tracers.clear()
 wall_marks.clear()
 grenades.clear()
 trace_pending=false
 mode=0
 gear.hide()
 flash.light_energy=0.
 overview()
 set_menu(true)

func chat_focus(open):
 show_scores=false
 secondary.release()
 jumping=false
 jump_edges.clear()
 buttons=0
 placement.blocked=true
 captured=not open and not menu and not muted and "arena-shot" not in args
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func set_menu(open):
 show_scores=false
 menu=open
 if open:chat.dismiss()
 chat.visible=mode==ONLINE and not menu
 secondary.release()
 jumping=false
 jump_edges.clear()
 buttons=0
 front.refresh()
 captured=not menu and not muted and "arena-shot" not in args
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
 update_music()

func apply_settings():
 settings.apply_video(self)
 dust.emitting=settings.values.quality>=1
 dust.visible=dust.emitting
 update_music()
 if mode==ONLINE:link.actions.append("23 %d"%settings.values.effects)

func update_music():
 music.volume_db=(-14. if menu else -26.)+linear_to_db(maxf(.00001,settings.values.music/70.))

func close_game():
 link.stop()
 mode=0
 music.stop()
 music.stream=null
 await get_tree().create_timer(.45).timeout
 get_tree().quit()

func _exit_tree():
 link.stop()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:close_game()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and (captured or chat.is_open()):set_menu(true)

func _input(ev):
 if menu:
  if front.handle(ev):get_viewport().set_input_as_handled()
  return
 if not mode:return
 var code=settings.mapped(ev)
 if mode==ONLINE:
  var chat_event=ev
  if not chat.is_open():
   if code in [KEY_Y,KEY_U,KEY_SLASH]:
    chat_event=InputEventKey.new()
    chat_event.physical_keycode=code
    chat_event.pressed=ev.pressed
    chat_event.echo=ev is InputEventKey and ev.echo
   elif code not in [KEY_ENTER,KEY_KP_ENTER]:chat_event=null
  if chat_event and chat.handle(chat_event):
   get_viewport().set_input_as_handled()
   return
  if chat.is_open():return
  if code==KEY_TAB:
   if not (ev is InputEventKey and ev.echo):show_scores=ev.pressed
   get_viewport().set_input_as_handled()
   return
 if code!=KEY_SPACE or (ev is InputEventKey and ev.echo):return
 if hp<=0 or team not in [1,2]:return
 if ev.pressed:jump_hint=2.
 # Even a complete tap between frames must reach two distinct commands.
 if ev.pressed!=(jump_edges.back() if jump_edges else jumping):jump_edges.append(ev.pressed)

func read_move():
 if jump_edges:jumping=jump_edges.pop_front()
 return get_buttons()

func _unhandled_input(ev):
 if chat.is_open():return
 if "arena-shot" in args:return
 var code=settings.mapped(ev)
 if not menu and mode==ONLINE and placement.current>=0 and ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
  if ev.pressed:
   placement.blocked=true
   if not link.ui.top():link.actions.append(20 if ev.button_index==MOUSE_BUTTON_LEFT else 21)
  return
 if code>0 and ev.pressed and not (ev is InputEventKey and ev.echo):
  if mode==ONLINE and not menu and team in [1,2]:
   if code==KEY_ESCAPE and placement.current>=0 and not link.ui.top():
    link.actions.append(21)
    return
   if code==KEY_B:
    link.actions.append(10)
    return
   if link.ui.top():
    if code==KEY_ESCAPE and link.ui.top().view!=3:
     choose_server_menu(0)
     return
    if code>=KEY_0 and code<=KEY_9:
     choose_server_menu(code-KEY_0)
     return
  if code==KEY_ESCAPE:
   if mode:set_menu(not menu)
   return
  if not menu and code==KEY_M:music.stream_paused=not music.stream_paused
  if menu:return
  if mode==ONLINE:
   var joining=team not in [1,2] or last_frame.get("team_menu",false)
   var keys={KEY_1:1,KEY_2:2,KEY_3:3,KEY_5:5} if joining else {KEY_1:6,KEY_2:14,KEY_3:15,KEY_4:16,KEY_O:4,KEY_Q:19}
   var action=keys.get(code,0)
   if action:link.actions.append(action)
   if joining and code>=KEY_0 and code<=KEY_9:menu_sound(action!=0)
 if menu:return
 if code==-2 and not (ev is InputEventKey and ev.echo):
  secondary.held=ev.pressed and hp>0 and team in [1,2] and placement.current<0 and not link.ui.top()
  if secondary.held:
   secondary.pending=true
 if mode==ONLINE and ev is InputEventMouseButton and ev.pressed:
  if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var m=link.ui.top()
   if not m:link.actions.append(17 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 18)
   elif m.view<2 and link.ui.page(m).pages>1:
    choose_server_menu(8 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 9)
   return
 if ev is InputEventMouseMotion:
  var sens=.118*secondary.zoom*settings.values.sensitivity*.01
  yaw=wrapf(yaw-ev.screen_relative.x*sens,-180.,180.)
  pitch=clampf(pitch+ev.screen_relative.y*sens,-88.,88.)

func choose_server_menu(digit):
 match link.ui.choose(digit,link.actions):
  link.ui.Selection.ACCEPTED:menu_sound(true)
  link.ui.Selection.UNAVAILABLE:menu_sound(false)

func menu_sound(accepted):
 sound("confirm" if accepted else "fall",-12.)

func get_buttons():
 if menu or chat.is_open():return 0
 # ReHLDS sends ping updates while IN_SCORE is held.
 var mask=32768 if show_scores else 0
 if mode==ONLINE and (team not in [1,2] or last_frame.get("team_menu",false)):return mask
 if settings.held("fire"):mask|=1
 if jumping:mask|=2
 if hp<=0 or (mode==ONLINE and (link.ui.top() or placement.consuming_mouse())):
  secondary.release()
 elif secondary.pending or secondary.held:mask|=2048
 secondary.pending=false
 for k in [["duck",4],["forward",8],["back",16],["use",32],["left",512],["right",1024],["walk",4096],["reload",8192]]:
  if settings.held(k[0]):mask|=k[1]
 if mode==ONLINE and placement.consuming_mouse():mask&=~2049
 if mode==ONLINE and not supported(weapon):mask&=~2049
 return mask

func receive(s,dt):
 if last_frame.is_empty():print("LegacySentry connected · ",s.map," · ",link.PROD)
 var eye=s.eye
 var p=Vector3(eye[0],eye[2],-eye[1])/40.
 var spawn=last_frame.is_empty() or (hp<=0 and s.hp>0) or p.distance_to(snap_eye)>6.
 var turn=s.get("look_id",0)!=last_frame.get("look_id",0)
 if turn or spawn:
  yaw=s.aim[1]
  pitch=s.aim[0]
 recoil=Vector2(wrapf(s.angles[1]-s.aim[1],-180,180),wrapf(s.angles[0]-s.aim[0],-180,180))
 fade=Color8(s.fade[0],s.fade[1],s.fade[2],clampi(s.fade[3],0,255))
 var death_id=int(s.last_victim) if s.get("death_seq",0)!=last_frame.get("death_seq",0) else 0
 if death_id:fighters.die(death_id)
 if s.hp<hp and not spawn:damage=.45
 var animated=s.get("anim_id",0)!=last_frame.get("anim_id",0)
 # The bonus replenishes the magazine immediately. Count the view event once,
 # even when the same snapshot also contains a clip change.
 var fired=s.clip<clip and s.clip>=0
 if weapon==20 and s.has("anim_id"):fired=animated and int(s.anim) in [1,2]
 if fired and weapon==int(s.weapon) and weapon not in [0,4,29] and not spawn and not s.dead:
  effect()
  trace_pending=true
 if s.clip>clip or not s.reloading:reload_time=0.
 if s.get("kills",0)>frags:marker=.22
 frags=int(s.get("kills",0))
 hp=0 if s.dead else int(s.hp)
 team=int(s.team)
 weapon=int(s.weapon)
 secondary.sync(weapon if hp>0 else -1,int(s.get("weapon_state",0)),s.get("fov",90))
 equip(weapon)
 air_max=int(s.get("air_max",0))
 air_used=int(s.get("air_used",0))
 if hp<=0:
  link.buffs.clear()
  jumping=false
  jump_edges.clear()
  blade.reset()
 elif weapon==4 and animated:
  grenades.play(int(s.anim))
 elif weapon==29 and animated:
  blade.play(int(s.anim))
 clip=int(s.clip)
 reserve=int(s.ammo)
 if (turn or spawn) and last_frame and not last_frame.dead and hp>0:
  portals.passage(snap_eye,p)
 portals.sync(s.get("portals",[]))
 buildings.sync(s.get("buildings",[]))
 placement.sync(s.get("placement",[]) if hp>0 else [])
 snap_eye=p
 cam.position=p
 fighters.sync(s.players,int(s.id),team,dt)
 impacts.sync(s,dt,fighters,death_id)
 tracers.sync(s.players,int(s.id))
 turrets.sync(s.get("turrets",[]),s.get("rockets",[]))
 pickups.sync(s.get("pickups",[]))
 grenades.sync(s.get("grenades",[]),s.get("blasts",[]))
 last_frame=s

func _process(dt):
 hud.queue_redraw()
 if not mode:return
 if mode==ONLINE:
  for state in link.poll(dt):receive(state,dt)
  if link.failed!="":
   status=link.failed
   disconnect_session()
   return
  chat.names=link.names
  chat.compact_hidden=show_scores or not link.ui.top().is_empty() or team not in [1,2]
  buttons=read_move()
  link.send_input(buttons,pitch,yaw)
  reload_time=maxf(0,reload_time-dt)
  if weapon!=22 and last_frame.get("reloading",false) and reload_time<=0:reload_time=1.45
  if last_frame.is_empty():return
 jump_hint=maxf(0.,jump_hint-dt)
 var moving=bool(buttons&(8|16|512|1024))
 phase+=dt*(12. if moving else 1.8)
 damage=maxf(0.,damage-dt)
 marker=maxf(0.,marker-dt)
 kick*=exp(-dt*17)
 equip_time=maxf(0.,equip_time-dt)
 ads=1. if secondary.zoom<1. else 0.
 cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(settings.values.fov*.5))*secondary.zoom))
 cam.rotation=Vector3(deg_to_rad(-pitch-recoil.y),deg_to_rad(yaw+recoil.x-90.),0)
 if trace_pending:
  trace_pending=false
  var pierce=link.buffs.has(1) and link.buffs[1][0]>Time.get_ticks_msec()
  tracers.local_shot(cam,weapon,pierce or weapon==20)
 gear.visible=hp>0 and team in [1,2] and supported(weapon) and not secondary.scoped
 var arc=maxf(sin(PI*reload_time/1.45),smoothstep(0.,.23,equip_time))
 var sway=(1.-ads)*(.014 if moving else .002)
 gear.position=.38*(Vector3(0. if weapon==10 else .208,-.259,0).lerp(Vector3(0,-.16,-.19),ads)+Vector3(sway*sin(phase*.5),sway*sin(phase)-.15*arc,.04*kick))
 gear.rotation=Vector3(kick*.05-arc*.22,0,-.67*arc)
 if weapon==4:grenades.pose(gear,dt)
 if weapon==29:blade.apply(gear,dt)
 secondary.pose(gear,dt)
 if weapon==22:m16.pose(gear,dt,hp>0 and last_frame.get("reloading",false),kick,equip_time/.23,phase,secondary.transition,secondary.enabled)
 flash.light_energy=kick*kick*(.15 if secondary.enabled and weapon in [16,22] else 1.6)

func effect():
 kick=1.
 sound("aether",-17. if secondary.enabled and weapon in [16,22] else -7.)

func lighting():
 var env=LIGHTING.daylight(LIGHTING.noise_texture())
 cam.environment=env
 # Keep distant players readable across the longer sight lines of the BSP.
 env.volumetric_fog_density=.006
 env.volumetric_fog_length=70.
 env.ssr_max_steps=48
 env.adjustment_enabled=true
 LIGHTING.grade(self)
 add_child(sun)
 LIGHTING.daylight_sun(sun)
 sun.light_volumetric_fog_energy=.45
 sun.shadow_bias=.025
 sun.shadow_normal_bias=.58
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 # Include distant towers in the near cascades as well as the far ones.
 sun.directional_shadow_pancake_size=100.
 sun.directional_shadow_blend_splits=true
 sun.shadow_contact_shadows_allow=true
 sun.shadow_opacity=1.
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=70
 # Emit in world space so the dust does not rotate with the camera.
 cam.add_child(dust)
 dust.local_coords=false
 dust.amount=180
 dust.lifetime=4.
 dust.preprocess=4.
 dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 dust.emission_sphere_radius=9.
 dust.gravity=Vector3(.026,.015,0)
 dust.initial_velocity_max=.18
 dust.scale_amount_min=.004
 dust.scale_amount_max=.014
 dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var grain=SphereMesh.new()
 grain.radial_segments=6
 grain.rings=3
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("ffcf85")
 mat.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
 mat.distance_fade_min_distance=1.5
 mat.distance_fade_max_distance=3.
 grain.material=mat
 dust.mesh=grain

func finish_model(ob,m16_model=false):
 for part in ob.find_children("*","MeshInstance3D"):
  for idx in part.mesh.get_surface_count():
   var source=part.mesh.surface_get_material(idx)
   if !source:continue
   var key=source.resource_name.right(1)
   var kind={"M":1,"E":2,"F":3}.get(key,0)
   var detailed=m16_model and kind in [0,1]
   var material_id=kind+4 if detailed else kind
   if !finishes.has(material_id):
    var finish=ShaderMaterial.new()
    finish.shader=preload("res://arena/arsenal/m16.gdshader") if detailed else preload("res://relic.gdshader")
    finish.set_shader_parameter("wear",preload("res://wear.png"))
    finish.set_shader_parameter("surface_type",kind)
    if valid:level.shelter.bind_material(finish)
    finishes[material_id]=finish
   part.set_surface_override_material(idx,finishes[material_id])

func sound(id,db):
 if muted or DisplayServer.get_name()=="headless":return
 var a=AudioStreamPlayer.new()
 add_child(a)
 if !sounds.has(id):sounds[id]=load("res://"+id+".wav")
 a.stream=sounds[id]
 a.volume_db=db+linear_to_db(maxf(.00001,settings.values.effects*.01))
 a.pitch_scale=randf_range(.8,1.18)
 a.finished.connect(a.queue_free)
 a.play()

func sparks(p,c,count,life,loop=false,smoke=false,spread=0.):
 var fx=CPUParticles3D.new()
 var q=QuadMesh.new()
 q.size=Vector2.ONE*(1.15 if smoke else (.18 if spread else .33))
 var m=ShaderMaterial.new()
 m.shader=preload("res://spark.gdshader")
 m.set_shader_parameter("tint",Color(c))
 m.set_shader_parameter("power",.29 if smoke else 4.)
 q.material=m
 fx.mesh=q
 fx.amount=count
 fx.lifetime=life
 fx.one_shot=!loop
 fx.explosiveness=0 if loop else .96
 fx.direction=Vector3.UP
 fx.spread=35 if loop else 110
 fx.initial_velocity_min=.4
 fx.initial_velocity_max=1.6 if loop else 5
 fx.gravity=Vector3(.32,.23 if loop else -4,0)
 fx.scale_amount_min=.31
 if spread:
  fx.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
  fx.emission_box_extents=Vector3(spread,1,15)
 if loop:fx.preprocess=life
 else:fx.finished.connect(fx.queue_free)
 add_child(fx)
 fx.position=p
 fx.emitting=true
 return fx
