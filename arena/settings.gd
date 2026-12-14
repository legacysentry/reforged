extends RefCounted

signal applied
const SETTINGS_FILE="user://arena.cfg"
const DEFAULTS={"window":0,"resolution":0,"vsync":1,"fsr":0,"msaa":1,"quality":2,"fps":0,"show_fps":0,
 "brightness":100,"music":70,"effects":100,"sensitivity":100,"invert":0,"fov":69,"crosshair":0}
const RANGES={"window":[0,1],"resolution":[0,4],"vsync":[0,1],"fsr":[0,1],"msaa":[0,3],"quality":[0,2],
 "fps":[0,5],"show_fps":[0,1],"brightness":[60,150],"music":[0,100],"effects":[0,100],
 "sensitivity":[10,300],"invert":[0,1],"fov":[55,90],"crosshair":[0,3]}
const KEYS={"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,
 "duck":KEY_CTRL,"walk":KEY_SHIFT,"use":KEY_E,"fire":-1,"alt":-2,"reload":KEY_R,
 "last":KEY_Q,"guns":KEY_O,"player":KEY_B,"chat":KEY_Y,"team_chat":KEY_U,
 "palette":KEY_SLASH,"music":KEY_M,"scores":KEY_TAB}
const LABELS={"forward":"Вперёд","back":"Назад","left":"Влево","right":"Вправо",
 "jump":"Прыжок","duck":"Присесть","walk":"Идти шагом","use":"Использовать",
 "fire":"Основное действие","alt":"Второе действие","reload":"Перезарядка",
 "last":"Прошлое оружие","guns":"Выбор оружия","player":"Меню игрока",
 "chat":"Общий чат","team_chat":"Командный чат","palette":"Палитра команд","music":"Пауза музыки","scores":"Статистика раунда"}
const MOUSE={-1:"ЛКМ",-2:"ПКМ",-3:"СКМ",-8:"Мышь 4",-9:"Мышь 5"}
const SCREENS=[Vector2i.ZERO,Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
const LIMITS=[0,60,90,120,144,240]
var values=DEFAULTS.duplicate()
var binds=KEYS.duplicate()
var path:String
var last_display=Vector2i(-1,-1)
var scaler:Node

func _init(file=SETTINGS_FILE):
 path=file
 var config=ConfigFile.new()
 var status=config.load(path)
 if status==ERR_FILE_NOT_FOUND and path==SETTINGS_FILE:
  var old_dir=OS.get_user_data_dir().get_base_dir().path_join("Legacy Sentry")
  status=config.load(old_dir.path_join(path.get_file()))
 if status!=OK:return
 for id in DEFAULTS:
  var n=config.get_value("options",id,DEFAULTS[id])
  if n is int:values[id]=clampi(n,RANGES[id][0],RANGES[id][1])
 var saved={}
 for id in KEYS:
  var code=config.get_value("keys",id,KEYS[id])
  # Keep older profiles that already assigned Tab to a different action.
  if id=="scores" and not config.has_section_key("keys",id) and saved.values().has(code):
   for candidate in KEYS.values():
    if not saved.values().has(candidate):
     code=candidate
     break
  if not code is int or not allowed(code) or saved.values().has(code):return
  saved[id]=code
 binds=saved

func key_name(code:int)->String:
 if code<0:return MOUSE.get(code,"—")
 if code==KEY_SPACE:return "Пробел"
 return OS.get_keycode_string(code)

func allowed(code:int)->bool:
 if code<0:return MOUSE.has(code)
 # Number keys belong to the server's numbered menus and inventory slots.
 return code>0 and code<KEY_CODE_MASK and code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_META,KEY_UNKNOWN] and (code<KEY_0 or code>KEY_9) and not key_name(code).is_empty()

func event_code(ev)->int:
 var code=0
 if ev is InputEventKey:code=ev.physical_keycode if ev.physical_keycode else ev.keycode
 elif ev is InputEventMouseButton:code=-int(ev.button_index)
 return code if allowed(code) else 0

func rebind(draft:Dictionary,id:String,code:int)->bool:
 if not draft.has(id) or not allowed(code):return false
 var other=draft.find_key(code)
 if other!=null:draft[other]=draft[id]
 draft[id]=code
 return true

func commit(options:Dictionary,keys:Dictionary)->bool:
 var cfg=ConfigFile.new()
 var used={}
 for id in DEFAULTS:
  if not options.get(id) is int or options[id]<RANGES[id][0] or options[id]>RANGES[id][1]:return false
  cfg.set_value("options",id,options[id])
 for id in KEYS:
  var code=keys.get(id)
  if not code is int or not allowed(code) or used.has(code):return false
  used[code]=true
  cfg.set_value("keys",id,code)
 if cfg.save(path)!=OK:return false
 values=options.duplicate()
 binds=keys.duplicate()
 applied.emit()
 return true

func held(id:String)->bool:
 var code:int=binds[id]
 return Input.is_mouse_button_pressed(-code) if code<0 else Input.is_physical_key_pressed(code)

# Map physical input onto the original action codes only during play.
func mapped(ev)->int:
 var code=event_code(ev)
 if not code:
  if ev is InputEventKey:return ev.physical_keycode if ev.physical_keycode else ev.keycode
  return 0
 var action=binds.find_key(code)
 if action!=null:return KEYS[action]
 if code==KEY_N and binds.player==KEY_B:return KEY_B
 return 0

func binding(id:String)->String:
 return key_name(binds[id])

func apply_scaling(game):
 if not values.fsr or "arena-shot" in OS.get_cmdline_user_args():
  if is_instance_valid(scaler):
   scaler.free()
   scaler=null
 elif not is_instance_valid(scaler):
  scaler=preload("res://arena/adaptive_resolution.gd").new()
  game.add_child(scaler)

func apply_video(game):
 var env:Environment=game.cam.environment
 env.adjustment_brightness=values.brightness*.01
 env.ssao_enabled=values.quality>=1
 env.ssil_enabled=values.quality>=2
 env.ssr_enabled=values.quality>=2
 env.volumetric_fog_enabled=values.quality>=1
 game.sun.directional_shadow_max_distance=[30.,48.,70.][values.quality]
 var window:Window=game.get_window()
 if DisplayServer.get_name()=="headless":return
 window.msaa_3d=values.msaa
 apply_scaling(game)
 Engine.max_fps=LIMITS[values.fps]
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
 var display=Vector2i(values.window,values.resolution)
 if display==last_display:return
 var initial=last_display.x<0
 last_display=display
 if initial and ("--resolution" in OS.get_cmdline_args() or "--fullscreen" in OS.get_cmdline_args() or "--maximized" in OS.get_cmdline_args()):return
 if values.window==1:
  window.mode=Window.MODE_FULLSCREEN
  return
 if window.mode!=Window.MODE_WINDOWED:
  window.mode=Window.MODE_WINDOWED
  await window.get_tree().process_frame
  if last_display!=display:return
 var area=DisplayServer.screen_get_usable_rect(window.current_screen)
 var decoration=(window.get_size_with_decorations()-window.size).max(Vector2i.ZERO)
 var target=window_size(area.size-decoration,values.resolution)
 window.size=target
 window.position=area.position+(area.size-target-decoration)/2+Vector2i(0,decoration.y)

func window_size(available:Vector2i,index:int)->Vector2i:
 # Fit the 16:9 canvas inside the desktop, including the macOS title bar.
 var units=minf(available.x/16.,available.y/9.)
 if index==0:units*=.85
 else:units=minf(units,SCREENS[index].x/16.)
 return Vector2i(16,9)*maxi(1,floori(units))
