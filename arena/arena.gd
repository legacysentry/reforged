extends Node3D
const TRAIN=1
const ONLINE=2
const NET=preload("res://arena/transport.gd")
const MAP="de_dust2_2x2"
var link=NET.new()
var settings=preload("res://arena/settings.gd").new()
var sun=DirectionalLight3D.new()
var mode=0
var level=preload("res://arena/level.gd").new()
var fighters=preload("res://arena/fighters.gd").new()
var buildings=preload("res://arena/buildings.gd").new()
var placement=preload("res://arena/placement.gd").new()
var portals=preload("res://arena/portals.gd").new()
var impacts=preload("res://arena/impacts.gd").new()
var tracers=preload("res://arena/tracers.gd").new()
var trace_pending=false
var pickups=preload("res://arena/pickups.gd").new()
var turrets=preload("res://arena/turrets.gd").new()
var cam=Camera3D.new()
var chat=preload("res://arena/chat.gd").new()
var front=preload("res://arena/front.gd").new()
var hud=preload("res://arena/hud.gd").new()
var practice
var arsenal=preload("res://arena/arsenal.gd").new()
var gear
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
 add_child(cam)
 cam.near=.023
 cam.far=240
 cam.fov=71
 lighting()
 settings.applied.connect(apply_settings)
 apply_settings()
 var root=OS.get_environment("LS2_ROOT")
 if root.is_empty():root=OS.get_environment("HOME")+"/code/legacysentry2"
 valid=level.load_map(root+"/client/game/cstrike/maps/"+MAP+".bsp") and not level.spawns_ct.is_empty()
 if not valid:status="Нет карты de_dust2_2x2.bsp в клиенте LegacySentry2. Проверь LS2_ROOT."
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
 if "connect" in args:begin(ONLINE)
 elif "train" in args:begin(TRAIN)
 if "arena-shot" in args:capture()

func supported(id):
 return arsenal.supports(id)

func equip(id):
 if held_id==id:return
 if gear:gear.hide()
 blade.reset()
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
  finish_model(model)
  for part in model.find_children("*","MeshInstance3D"):
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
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

func capture():
 for i in 28:await get_tree().process_frame
 get_viewport().get_texture().get_image().save_png("/tmp/citadel.png")
 begin(TRAIN)
 await get_tree().create_timer(2.8).timeout
 get_viewport().get_texture().get_image().save_png("/tmp/training.png")
 close_game()

func begin(next):
 if not valid:return
 disconnect_session()
 status=""
 if next==ONLINE:
  status=link.start()
  link.actions.append("23 %d"%settings.values.effects)
  if not status.is_empty():return
 air_max=1 if next==TRAIN else 0
 air_used=0
 jump_hint=0.
 secondary.reset()
 mode=next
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
 if mode==TRAIN:
  weapon=22
  secondary.sync(22,0,90)
  equip(22)
  yaw=-59.
  team=2
  practice=preload("res://arena/practice.gd").new()
  add_child(practice)
  practice.setup(self)
  cam.position=practice.spawn+Vector3.UP*.68
  cam.rotation=Vector3(0,deg_to_rad(yaw-90.),0)
 set_menu(false)

func disconnect_session():
 chat.reset()
 if mode==ONLINE:link.stop()
 if practice:
  practice.queue_free()
  practice=null
 fighters.clear()
 turrets.clear()
 pickups.clear()
 portals.clear()
 buildings.clear()
 placement.clear()
 impacts.clear()
 tracers.clear()
 trace_pending=false
 mode=0
 gear.hide()
 flash.light_energy=0.
 overview()
 set_menu(true)

func chat_focus(open):
 secondary.release()
 jumping=false
 jump_edges.clear()
 buttons=0
 placement.blocked=true
 captured=not open and not menu and not muted and "arena-shot" not in args
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func set_menu(open):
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
  if mode==TRAIN and not menu and code in [KEY_1,KEY_3]:
   weapon=29 if code==KEY_3 else 22
   secondary.sync(weapon,4 if secondary.training_veil else 0,90)
   equip(weapon)
   return
  if mode==ONLINE and not menu and team in [1,2]:
   if code==KEY_ESCAPE and placement.current>=0 and not link.ui.top():
    link.actions.append(21)
    return
   if code==KEY_B:
    link.actions.append(10)
    return
   if link.ui.top():
    if code==KEY_ESCAPE and link.ui.top().view!=3:
     link.ui.choose(0,link.actions)
     return
    if code>=KEY_0 and code<=KEY_9:
     link.ui.choose(code-KEY_0,link.actions)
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
    link.ui.choose(8 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 9,link.actions)
   return
 if ev is InputEventMouseMotion:
  var sens=.118*secondary.zoom*settings.values.sensitivity*.01
  yaw=wrapf(yaw-ev.screen_relative.x*sens,-180.,180.)
  pitch=clampf(pitch+ev.screen_relative.y*sens,-88.,88.)

func get_buttons():
 if chat.is_open():return 0
 if menu or (mode==ONLINE and (team not in [1,2] or last_frame.get("team_menu",false))):return 0
 var mask=1 if settings.held("fire") else 0
 if jumping:mask|=2
 if hp<=0 or (mode==ONLINE and (link.ui.top() or placement.consuming_mouse())):
  secondary.release()
 elif mode==TRAIN and weapon==22:
  if secondary.pending and reload_time<=0 and practice.cooldown<=0:
   secondary.training_veil=not secondary.training_veil
   secondary.sync(22,4 if secondary.training_veil else 0,90)
   practice.cooldown=.88
   sound("charge",-16.)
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
 if s.clip<clip and s.clip>=0 and weapon==int(s.weapon) and weapon not in [0,4,29] and not spawn:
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
 elif weapon==29 and s.get("anim_id",0)!=last_frame.get("anim_id",0):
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
 turrets.sync(s.get("turrets",[]))
 pickups.sync(s.get("pickups",[]))
 last_frame=s

func _physics_process(dt):
 if not mode:return
 if mode==TRAIN and not menu:
  buttons=read_move()
  practice.step(dt,buttons)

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
  chat.compact_hidden=not link.ui.top().is_empty() or team not in [1,2]
  buttons=read_move()
  link.send_input(buttons,pitch,yaw)
  reload_time=maxf(0,reload_time-dt)
  if last_frame.get("reloading",false) and reload_time<=0:reload_time=1.45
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
 cam.rotation=Vector3(deg_to_rad(-pitch-recoil.y)+(.012*kick if mode==TRAIN else 0.),deg_to_rad(yaw+recoil.x-90.),0)
 if trace_pending:
  trace_pending=false
  var pierce=link.buffs.has(1) and link.buffs[1][0]>Time.get_ticks_msec()
  tracers.local_shot(cam,weapon,pierce or weapon==20)
 gear.visible=hp>0 and team in [1,2] and supported(weapon) and not secondary.scoped
 var arc=maxf(sin(PI*reload_time/1.45),smoothstep(0.,.23,equip_time))
 var sway=(1.-ads)*(.014 if moving else .002)
 gear.position=.38*(Vector3(0. if weapon==10 else .208,-.259,0).lerp(Vector3(0,-.16,-.19),ads)+Vector3(sway*sin(phase*.5),sway*sin(phase)-.15*arc,.04*kick))
 gear.rotation=Vector3(kick*.05-arc*.22,0,-.67*arc)
 if weapon==29:blade.apply(gear,dt)
 secondary.pose(gear,dt)
 flash.light_energy=kick*kick*(.15 if secondary.enabled and weapon in [16,22] else 1.6)

func effect():
 kick=1.
 sound("aether",-17. if secondary.enabled and weapon in [16,22] else -7.)

func impact(end):
 tracers.training_shot(cam,end)
 effect()
 sparks(end,"78f8ed",8,.16)
 if marker>0:sound("confirm",-11.)

func lighting():
 if DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_HDR_OUTPUT) and DisplayServer.window_is_hdr_output_supported():
  get_window().hdr_output_requested=true
 var env=Environment.new()
 cam.environment=env
 var heavens=Sky.new()
 var sky_material=ShaderMaterial.new()
 sky_material.shader=preload("res://night.gdshader")
 heavens.process_mode=Sky.PROCESS_MODE_REALTIME
 heavens.sky_material=sky_material
 env.sky=heavens
 env.background_mode=Environment.BG_SKY
 env.background_color=Color("516581")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("a3c4eb")
 env.ambient_light_energy=.72
 env.ssao_enabled=true
 env.ssao_radius=.91
 env.ssao_intensity=2.15
 env.ssao_light_affect=.33
 env.ssao_detail=1.1
 env.ssr_enabled=false
 env.ssr_max_steps=48
 env.ssil_enabled=true
 env.sdfgi_enabled=false
 env.sdfgi_energy=.57
 env.sdfgi_read_sky_light=false
 env.sdfgi_cascades=4
 env.sdfgi_min_cell_size=.25
 env.volumetric_fog_enabled=true
 env.volumetric_fog_density=.0053
 env.volumetric_fog_length=70.
 env.volumetric_fog_anisotropy=.34
 env.volumetric_fog_albedo=Color("466080")
 env.glow_enabled=true
 env.glow_bloom=.022
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.adjustment_enabled=true
 env.adjustment_contrast=1.01
 env.adjustment_saturation=1.03
 add_child(sun)
 sun.rotation_degrees=Vector3(-54,-121,0)
 sun.light_color=Color("e1e9ff")
 sun.light_energy=2.37
 sun.light_angular_distance=2.25
 sun.light_volumetric_fog_energy=.45
 sun.shadow_bias=.025
 sun.shadow_normal_bias=.58
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.shadow_contact_shadows_allow=true
 sun.shadow_opacity=.86
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=70
func finish_model(ob):
 for part in ob.find_children("*","MeshInstance3D"):
  for idx in part.mesh.get_surface_count():
   var source=part.mesh.surface_get_material(idx)
   if !source:continue
   var key=source.resource_name.right(1)
   var kind={"M":1,"E":2,"F":3}.get(key,0)
   if !finishes.has(kind):
    var finish=ShaderMaterial.new()
    finish.shader=preload("res://relic.gdshader")
    finish.set_shader_parameter("wear",preload("res://wear.png"))
    finish.set_shader_parameter("surface_type",kind)
    finishes[kind]=finish
   part.set_surface_override_material(idx,finishes[kind])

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
