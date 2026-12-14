extends Control
## GTML owns both forms. Only the title ornament and the animated backdrop
## are painted on this canvas so the knight can stay in the 3D world.
const View=preload("res://addons/gtml/src/GtmlView.gd")
const GOLD=Color("f1c885")
const IVORY=Color("f5eddf")
const SILVER=Color("acc3cc")
const TABS=["video","sound","mouse","keys"]
const COUNT=6
var game
var menu=View.new()
var form=View.new()
var title_font=FontVariation.new()
var serif=SystemFont.new()
var ui=SystemFont.new()
var tab=""
var page=0
var binding=""
var hint=""
var values={}
var binds={}
var stage
var knight
var time=0.
var ready_ui=false

func setup(parent):
 game=parent
 visibility_changed.connect(sync_stage)
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=MOUSE_FILTER_STOP
 title_font.base_font=preload("res://arena/fonts/oswald-bold.woff2")
 title_font.spacing_glyph=-2
 serif.font_names=["Georgia","Times New Roman","DejaVu Serif"]
 ui.font_names=["Avenir Next","Arial","DejaVu Sans"]
 build(menu,"front",Rect2(116,402,424,292))
 build(form,"front_options",Rect2(388,194,824,556))
 form.hide()
 refresh()
 # GTML creates its controls on the first frame after _ready.
 await get_tree().process_frame
 await get_tree().process_frame
 ready_ui=true
 for id in ["start","leave","options","exit"]:
  var button=menu.get_element_by_id(id)
  var ornament_layer=Control.new()
  ornament_layer.mouse_filter=MOUSE_FILTER_IGNORE
  button.add_child(ornament_layer)
  ornament_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  ornament_layer.draw.connect(button_detail.bind(id,ornament_layer))
 for id in ["start","resolution","prev","next"]:
  var control=(menu if id=="start" else form).get_element_by_id(id)
  control.gui_input.connect(disabled_input.bind(control))
 for id in game.settings.DEFAULTS:
  var ctrl=form.get_element_by_id(id)
  if ctrl is OptionButton:
   ctrl.item_selected.connect(choose_value.bind(id))
   ctrl.add_theme_constant_override("arrow_margin",14)
   for state in ["normal","hover","pressed","disabled","focus"]:
    var box=ctrl.get_theme_stylebox(state).duplicate()
    box.content_margin_left=15
    box.content_margin_right=15
    ctrl.add_theme_stylebox_override(state,box)
   ctrl.get_popup().add_theme_font_override("font",ui)
   var popup=ctrl.get_popup()
   popup.add_theme_font_size_override("font_size",22)
   popup.add_theme_color_override("font_color",Color("fff6df"))
   popup.add_theme_color_override("font_hover_color",Color("ffdda3"))
   popup.add_theme_constant_override("v_separation",10)
   var frame=StyleBoxFlat.new()
   frame.bg_color=Color("213a4b")
   frame.border_color=Color("998362")
   frame.set_border_width_all(2)
   frame.set_content_margin_all(9)
   popup.add_theme_stylebox_override("panel",frame)
   var hover=StyleBoxFlat.new()
   hover.bg_color=Color("396272")
   popup.add_theme_stylebox_override("hover",hover)
  elif ctrl is HSlider:
   ctrl.custom_minimum_size.x=262
   ctrl.value_changed.connect(change_value.bind(id))
   if id=="effects":ctrl.drag_ended.connect(sample_effect)
   var track=StyleBoxFlat.new()
   track.bg_color=Color("4e677a")
   track.content_margin_top=3
   track.content_margin_bottom=3
   ctrl.add_theme_stylebox_override("slider",track)
   var filled=track.duplicate()
   filled.bg_color=GOLD
   ctrl.add_theme_stylebox_override("grabber_area",filled)
   ctrl.add_theme_stylebox_override("grabber_area_highlight",filled)
 refresh()

func build(view,template,rect):
 view.fonts={"UI":ui}
 view.position=rect.position
 view.size=rect.size
 view.default_gap=0
 view.html_path="res://arena/"+template+".html"
 view.css_path="res://arena/front.css"
 view.button_clicked.connect(action)
 add_child(view)

func sync_stage():
 if is_instance_valid(stage):stage.visible=is_visible_in_tree() and not game.mode

func refresh():
 visible=game.menu
 if not visible:
  tab=""
  binding=""
 var show_knight=visible and not game.mode
 if show_knight and not stage:
  stage=preload("res://arena/fighters.gd").new()
  game.cam.add_child(stage)
  sync_stage()
  knight=stage._spawn(2)
  knight.target=Vector3(.62,-1.04,-1.20)
  knight.yaw=-.73
  knight.model.position=knight.target
  knight.model.rotation.y=knight.yaw
  for source in [[Vector3(-.2,.65,-.48),Color("ffc37d"),1.1],[Vector3(1.,.55,-1.65),Color("42caff"),1.8]]:
   var light=OmniLight3D.new()
   stage.add_child(light)
   light.position=source[0]
   light.light_color=source[1]
   light.light_energy=source[2]
   light.omni_range=1.35
 if not show_knight and stage:
  stage.hide()
  stage.queue_free()
  stage=null
  knight=null
 form.visible=tab!=""
 menu.visible=tab==""
 if not ready_ui:return
 var play=menu.get_element_by_id("start")
 play.text="Продолжить" if game.mode else "Войти на сервер"
 menu.get_wrapper_by_id("leave").visible=game.mode==game.ONLINE
 play.disabled=not game.valid
 queue_redraw()

func _process(dt):
 if not is_visible_in_tree():return
 time+=dt
 if knight:
  knight.inclination=.34+.025*sin(time*1.42)
  knight.yaw=-.73+.04*sin(time*.45)
  knight.pose(dt)
  var chest=knight.rig.get_bone_global_pose(knight.bone.spine).basis.get_rotation_quaternion()
  knight.rig.set_bone_pose_rotation(knight.bone.helm,chest.inverse()*Quaternion(Vector3.UP,.23+sin(time*.67)*.07)*Quaternion(Vector3.RIGHT,-.09))
 queue_redraw()

func action(id):
 if not ready_ui or binding:return
 var accepted=true
 match id:
  "start":
   if game.mode:game.set_menu(false)
   else:
    game.join_server()
    accepted=game.mode==game.ONLINE
  "leave":
   if game.mode==game.ONLINE:game.disconnect_session()
  "exit":game.close_game()
  "options":
   values=game.settings.values.duplicate()
   binds=game.settings.binds.duplicate()
   page=0
   show_tab("video")
  "cancel":back()
  "apply":
   accepted=game.settings.commit(values,binds)
   if accepted:back()
   else:hint="Не удалось сохранить настройки"
  "reset":
   values=game.settings.DEFAULTS.duplicate()
   binds=game.settings.KEYS.duplicate()
   show_tab(tab)
   hint="Все настройки сброшены. Нажмите «Применить», чтобы сохранить."
  "prev","next":
   page+=1 if id=="next" else -1
   show_keys()
  _:
   if id in TABS:show_tab(id)
   elif id.begins_with("bind"):
    binding=game.settings.KEYS.keys()[page*COUNT+int(id.substr(4))]
    hint="Нажмите клавишу или кнопку мыши. Esc отменяет назначение."
    show_keys()
 game.menu_sound(accepted)

func disabled_input(ev,control):
 if control.disabled and ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
  game.menu_sound(false)

func sample_effect(changed):
 if not changed or game.muted:return
 var sound=AudioStreamPlayer.new()
 add_child(sound)
 sound.stream=preload("res://confirm.wav")
 sound.volume_db=-12.+linear_to_db(maxf(.00001,values.effects*.01))
 sound.finished.connect(sound.queue_free)
 sound.play()

func back():
 game.update_music()
 tab=""
 binding=""
 refresh()

func show_tab(id):
 if tab=="sound":game.update_music()
 tab=id
 hint=""
 refresh()
 for name in TABS:
  form.get_wrapper_by_id(name+"-page").visible=name==tab
  form.get_element_by_id(name).modulate=Color.WHITE if name==tab else Color("cbe4f3")
 for key in values:
  var ctrl=form.get_element_by_id(key)
  if ctrl is OptionButton:ctrl.select(values[key])
  elif ctrl is HSlider:
   ctrl.set_value_no_signal(values[key])
   change_value(values[key],key)
 select_value(values.window,"window")
 if tab=="keys":show_keys()

func select_value(index,id):
 values[id]=index
 if id=="window":form.get_element_by_id("resolution").disabled=index==1

func choose_value(index,id):
 select_value(index,id)
 game.menu_sound(true)

func change_value(value,id):
 values[id]=int(value)
 if id=="music" and tab=="sound":
  game.music.volume_db=-14.+linear_to_db(maxf(.00001,value/70.))
 form.get_element_by_id(id+"-val").text=str(int(value))+("°" if id=="fov" else "%")

func show_keys():
 var ids=game.settings.KEYS.keys()
 var total=ceili(float(ids.size())/COUNT)
 page=clampi(page,0,total-1)
 form.get_element_by_id("counter").text="%d  /  %d"%[page+1,total]
 form.get_element_by_id("prev").disabled=page==0
 form.get_element_by_id("next").disabled=page==total-1
 for i in COUNT:
  var index=page*COUNT+i
  form.get_wrapper_by_id("row"+str(i)).visible=index<ids.size()
  if index>=ids.size():continue
  var id=ids[index]
  form.get_element_by_id("desc"+str(i)).text=game.settings.LABELS[id]
  var b=form.get_element_by_id("bind"+str(i))
  b.text="Нажмите клавишу…" if binding==id else game.settings.key_name(binds[id])
  b.modulate=GOLD if binding==id else Color.WHITE

func handle(ev):
 if not visible or not ready_ui:return false
 if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE:
  if binding:
   binding=""
   hint=""
   show_keys()
   game.menu_sound(true)
  elif tab:
   back()
   game.menu_sound(true)
  elif game.mode:
   game.set_menu(false)
   game.menu_sound(true)
  return true
 if binding:
  if (ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed:
   var code=game.settings.event_code(ev)
   if code:
    game.settings.rebind(binds,binding,code)
    binding=""
    hint=""
    show_keys()
   else:hint="Клавиша недоступна. Выберите другую или нажмите Esc."
   game.menu_sound(code!=0)
  return true
 if tab=="keys" and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  var previous_page=page
  page+=1 if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
  show_keys()
  game.menu_sound(page!=previous_page)
  return true
 return false

func text(x,y,s,px,c,face=null):
 draw_string(face if face else ui,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func diamond(p,sz,c):
 var pts=PackedVector2Array([p+Vector2.UP*sz,p+Vector2.RIGHT*sz,p+Vector2.DOWN*sz,p+Vector2.LEFT*sz])
 draw_colored_polygon(pts,c)

func button_detail(id,b):
 var c=Color("202330") if id=="start" else GOLD
 var p=Vector2(36,32)
 match id:
  "start":
   b.draw_polyline(PackedVector2Array([p+Vector2(-11,-13),p+Vector2(7,0),p+Vector2(-11,13),p+Vector2(-6,0),p+Vector2(-11,-13)]),c,2.,true)
   b.draw_polyline(PackedVector2Array([p+Vector2(4,-11),p+Vector2(15,0),p+Vector2(4,11)]),c,2.,true)
  "leave":
   b.draw_polyline(PackedVector2Array([p+Vector2(1,-13),p+Vector2(-12,-13),p+Vector2(-12,13),p+Vector2(1,13)]),c,2.,true)
   b.draw_line(p+Vector2.LEFT*4,p+Vector2.RIGHT*15,c,2.,true)
   b.draw_polyline(PackedVector2Array([p+Vector2(7,-8),p+Vector2(15,0),p+Vector2(7,8)]),c,2.,true)
  "options":
   for i in 3:
    var origin=p+Vector2(0,-10+i*10)
    var knob=origin+Vector2([-6,6,-3][i],0)
    b.draw_line(origin+Vector2.LEFT*14,knob+Vector2.LEFT*3,c,2.,true)
    b.draw_line(knob+Vector2.RIGHT*3,origin+Vector2.RIGHT*14,c,2.,true)
    b.draw_arc(knob,3.,0,TAU,18,c,2.,true)
  "exit":
   b.draw_arc(p,12.,-PI*.32,PI*1.32,34,c,2.,true)
   b.draw_line(p+Vector2.UP*16,p,c,2.,true)

func ornament(x,y,width):
 draw_line(Vector2(x,y),Vector2(x+width,y),Color("bc966678"),1.,true)
 diamond(Vector2(x,y),3.,GOLD)
 diamond(Vector2(x+width,y),3.,GOLD)
 for k in [-1,0,1]:
  var pos=Vector2(x+width*.5+k*17.,y)
  diamond(pos,9. if k==0 else 4.,GOLD)
  if not k:diamond(pos,5.,Color("112539"))

func _draw():
 if not game:return
 if tab:
  draw_rect(Rect2(0,0,1600,900),Color("030913b8"))
  var r=Rect2(332,72,936,756)
  draw_rect(r,Color("132b3bfa"))
  draw_rect(r,Color("bea075"),false,1.)
  draw_rect(r.grow(-6),Color("49443b"),false,1.)
  text(388,153,"Настройки",46,IVORY,serif)
  ornament(690,141,522)
  draw_line(Vector2(388,254),Vector2(1212,254),Color("394451"))
  var x=388+TABS.find(tab)*209
  draw_line(Vector2(x,254),Vector2(x+197,254),GOLD,3.)
  if tab=="mouse":
   var p=Vector2(1036,593)
   var color=[Color("80f4ec"),GOLD,Color.WHITE,Color("77ff91")][values.crosshair]
   text(388,600,"Образец прицела",21,SILVER)
   draw_circle(p,60.,Color("183041"))
   draw_arc(p,60.,0,TAU,90,Color("6b8994"),1.5,true)
   for i in 4:
    var d=Vector2.RIGHT.rotated(i*PI*.5)
    draw_line(p+d*8,p+d*19,color,2.,true)
   draw_circle(p,2,color)
  elif tab=="sound":
   ornament(388,454,824)
   text(388,523,"Предпрослушивание",27,IVORY,serif)
   text(388,568,"Музыка меняет громкость сразу. Чтобы проверить громкость",20,SILVER)
   text(388,599,"эффектов, перетащите второй ползунок и отпустите его.",20,SILVER)
  text(388,792,hint if hint else ("Выберите клавишу для замены. Колесо мыши листает страницы." if tab=="keys" else ""),18,GOLD)
  return
 for i in 200:
  draw_rect(Rect2(i*8,0,8,900),Color(.014,.038,.071,.96*(1.-smoothstep(.15,.62,i/200.))))
 for i in 60:
  draw_rect(Rect2(0,900-i*5-5,1600,5),Color(.016,.038,.069,.94*pow(1.-i/60.,2)))
 for i in 65:
  var phase=fmod(i*.618+time*.03,1.)
  var p=Vector2(fmod(i*247.8+44.*sin(phase*4.+i)+1550.,1530.)+30.,900.-phase*900.)
  var light=Color(1.,.62,.24,.8*sin(phase*PI)*(.65+.35*sin(time*3.+i)))
  draw_circle(p,1.3,light,true,-1.,true)
  light.a*=.16
  draw_circle(p,4.,light,true,-1.,true)
 text(111,206,"Legacy",93,IVORY,title_font)
 text(111,306,"Sentry",93,Color("e8b65b"),title_font)
 ornament(118,360,420)
 var server_y=775 if game.mode else 699
 text(116,server_y,game.NET.PROD,20,IVORY)
 text(116,server_y+35,"de_dust2_2x2",18,SILVER)
 if game.status!="":
  draw_multiline_string(ui,Vector2(116,server_y+70),game.status,HORIZONTAL_ALIGNMENT_LEFT,780,17,2,Color("ffb098"))
