extends Control
const Scoreboard=preload("res://arena/scoreboard.gd")
const GOLD=Color("f3cd88")
const ICE=Color("80f4ec")
const WHITE=Color("f1e8d8")
const INK=Color("08101bf0")
const DAMAGE_MINE=Color("8cc8ff")
const DAMAGE_ON_ME=Color("ff5c5c")
const DAMAGE_GRENADE_COUNT=Color("b8bcc8")
const DAMAGE_SCALE=900./720.
var damage_numbers=preload("res://arena/damage_numbers.gd").new()
var game
var sans=SystemFont.new()
var fps_label=Label.new()
var last_fps=-1
var kill_feed=[]

func setup(parent):
 game=parent
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=MOUSE_FILTER_IGNORE
 sans.font_names=["Avenir Next","Arial","DejaVu Sans"]

 add_child(fps_label)
 fps_label.mouse_filter=MOUSE_FILTER_IGNORE
 fps_label.z_index=10
 fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 fps_label.position=Vector2(size.x-136,16)
 fps_label.size=Vector2(112,36)
 fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 fps_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 fps_label.add_theme_font_override("font",sans)
 fps_label.add_theme_font_size_override("font_size",19)
 fps_label.add_theme_color_override("font_color",ICE)
 var box=StyleBoxFlat.new()
 box.bg_color=INK
 fps_label.add_theme_stylebox_override("normal",box)
 game.settings.applied.connect(update_fps_visibility)
 game.link.death_notice.connect(record_death)
 game.link.session_stopped.connect(clear_feed)
 game.link.damage_hit.connect(record_damage)
 game.link.session_stopped.connect(damage_numbers.clear)
 update_fps_visibility()

func clear_feed():
 kill_feed.clear()

func record_death(killer,victim,headshot,cause):
 var label=cause.trim_prefix("weapon_").to_upper()
 if killer.id==0 or killer.id==victim.id:
  label="ГИБЕЛЬ" if killer.id==0 else "САМОУБИЙСТВО"
  killer=null
 elif label.is_empty():label="→"
 if headshot:label+="  HS"
 var parts=[]
 if killer:parts.append(feed_part(killer.name,TEAM_COLORS[killer.team],148))
 parts.append(feed_part(label,GOLD,112 if killer else 200))
 parts.append(feed_part(victim.name,TEAM_COLORS[victim.team],148))
 var width=12
 for part in parts:width+=part.width+12
 kill_feed.append({"parts":parts,"width":width,"expires":Time.get_ticks_msec()+6000})
 if kill_feed.size()>4:kill_feed.pop_front()

const TEAM_COLORS=[WHITE,Color("ff897e"),Color("83caff")]
func feed_part(value:String,color:Color,limit:int):
 var px=18
 while px>14 and sans.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:px-=1
 if sans.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:
  value=value.left(24)
  while sans.get_string_size(value+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:
   value=value.left(-1)
  value+="…"
 return {"text":value,"color":color,"px":px,"width":ceili(sans.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)}

func expire_feed(now):
 while kill_feed and kill_feed[0].expires<=now:kill_feed.pop_front()

func draw_feed():
 var now=Time.get_ticks_msec()
 expire_feed(now)
 var y=62 if fps_label.visible else 16
 for entry in kill_feed:
  var alpha=clampf((entry.expires-now)/500.,0.,1.)
  var x=1576-entry.width
  draw_rect(Rect2(x,y,entry.width,34),Color(INK,INK.a*alpha))
  for part in entry.parts:
   text_at(x+12,y+23,part.text,part.px,Color(part.color,alpha))
   x+=part.width+12
  y+=39

func record_damage(flags:int,target:int,amount:int):
 damage_numbers.hit(flags,target,amount,Time.get_ticks_msec()*.001)

func update_fps_visibility():
 fps_label.visible=bool(game.settings.values.show_fps)
 set_process(fps_label.visible)
 if fps_label.visible:_process(0.)

func _process(_dt):
 var fps=Engine.get_frames_per_second()
 if fps!=last_fps:
  last_fps=fps
  fps_label.text="%d FPS"%fps

func text_at(x,y,s,px,c=WHITE,face=null):
 draw_string(face if face else sans,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func center(y,s,px,c=WHITE):
 draw_string(sans,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,1600,px,c)

func _draw():
 if not game or game.menu or game.mode!=game.ONLINE:return
 if game.last_frame.is_empty():
  draw_rect(Rect2(0,0,1600,900),Color("0612219c"))
  center(433,"Подключение к LegacySentry",33,GOLD)
  center(482,game.NET.PROD+"     ·     Esc   Меню",21)
  return
 if game.secondary.scoped:draw_scope()
 if game.fade.a>0:draw_rect(Rect2(0,0,1600,900),game.fade)
 if game.damage>0:
  for i in 28:
   var k=i*4
   draw_rect(Rect2(k,k,1600-k*2,900-k*2),Color(.99,.06,.02,game.damage*(1.-i/28.)),false,4)
 if game.show_scores:
  Scoreboard.draw(self,game.link.roster,int(game.last_frame.get("id",0)))
  return
 var tag="ЛАЗУРЬ   /   CT" if game.team==2 else "БАГРЯНЕЦ   /   T"
 draw_rect(Rect2(555,16,490,48),INK)
 center(48,"%s     ◆     СЧЁТ   %d"%[tag,game.frags],19,GOLD)
 draw_feed()
 if game.team not in [1,2] or game.last_frame.get("team_menu",false):
  draw_rect(Rect2(420,354,760,140),INK)
  center(408,"Выбор стороны",28,GOLD)
  center(459,"1   Багрянец (T)       2   Лазурь (CT)       3   Автовыбор",22)
  return
 draw_server_menu()
 draw_damage_numbers()
 if game.hp>0:draw_buffs()
 if not game.supported(game.weapon) and not game.link.ui.top():
  draw_rect(Rect2(360,80,880,48),INK)
  center(111,game.settings.binding("guns")+"   Оружие       1   Основное       2   Пистолет",19)
 if game.hp<=0:
  center(450,"Ожидание возрождения",29,GOLD)
  return
 if game.placement.current>=0 and not game.link.ui.top():
  var prompt="Удерживайте прицел" if game.placement.current==0 else "ЛКМ   Установить"
  if not game.placement.valid:prompt="Выберите другое место"
  draw_rect(Rect2(535,744,530,46),INK)
  center(774,prompt+"      ПКМ / Esc   Отмена",19,ICE if game.placement.valid else Color("ff9273"))
 elif game.jump_hint>0:
  var msg="Прыжки в воздухе    %d / %d"%[maxi(0,game.air_max-game.air_used),game.air_max] if game.air_max>0 else "Двойной прыжок   ·   "+game.settings.binding("player")+" → Усиления"
  draw_rect(Rect2(591,750,418,40),INK)
  center(777,msg,18,ICE if game.air_max else GOLD)
 var tint=[ICE,GOLD,WHITE,Color("80ff80")][game.settings.values.crosshair]
 var mid=Vector2(800,450)
 for i in 4:
  var dir=Vector2.RIGHT.rotated(i*PI*.5)
  var gap=8.+game.kick*11.
  if game.ads<.85:
   draw_line(mid+dir*gap,mid+dir*(gap+11),INK,5,true)
   draw_line(mid+dir*gap,mid+dir*(gap+11),tint,2,true)
  if game.marker>0:
   dir=dir.rotated(PI*.25)
   draw_line(mid+dir*13,mid+dir*24,WHITE,3,true)
 draw_circle(mid,4,INK)
 draw_circle(mid,2.4,tint)
 for x in [36,1264]:
  draw_rect(Rect2(x,805,300,62),INK)
  draw_line(Vector2(x,805),Vector2(x+300,805),GOLD,2)
 text_at(60,846,"ЗДОРОВЬЕ",19,GOLD)
 text_at(241,848,str(game.hp),30,ICE)
 fitted(1282,845,"ЗАРЯД" if game.reload_time>0 else game.weapon_title(),145,17,GOLD)
 var mode_label=game.secondary.label()
 if mode_label:
  draw_rect(Rect2(1378,769,186,32),INK)
  fitted(1385,791,mode_label,170,15,ICE,HORIZONTAL_ALIGNMENT_CENTER)
 var count="%02d / %s"%[maxi(0,game.clip),"∞" if game.reserve<0 else str(game.reserve)]
 if game.weapon==29:count=""
 if game.weapon==4:count=str(maxi(0,game.reserve))
 fitted(1430,848,count,115,25,ICE,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_damage_numbers():
 var now=Time.get_ticks_msec()*.001
 damage_numbers.expire(now)
 var font_size=roundi(damage_numbers.SIZE*DAMAGE_SCALE)
 var tail_size=roundi(font_size*.7)
 for number in damage_numbers.numbers:
  var placement=damage_numbers.place(number,now)
  if placement.z<=0.:continue
  var center_point=Vector2(800,450)+Vector2(placement.x,placement.y)*DAMAGE_SCALE
  var main=("−%d" if number.down else "%d")%number.total
  var tail=" ×%d"%number.count if number.is_grenade and number.count>1 else ""
  var main_width=sans.get_string_size(main,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
  var tail_width=sans.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,tail_size).x
  var left=floorf(center_point.x-(main_width+tail_width)*.5)
  var tint=DAMAGE_ON_ME if number.down else DAMAGE_MINE
  draw_damage_text(left,center_point.y,main,font_size,tint,placement.z)
  if tail:
   draw_damage_text(left+main_width,center_point.y+font_size*.06,tail,tail_size,DAMAGE_GRENADE_COUNT,placement.z)

func draw_damage_text(x:float,y:float,value:String,font_size:int,tint:Color,alpha:float):
 var origin=Vector2(x,floorf(y+(sans.get_ascent(font_size)-sans.get_descent(font_size))*.5))
 tint.a=alpha
 draw_string_outline(sans,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,2,Color(0,0,0,alpha))
 draw_string(sans,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func fitted(x,y,s,w,px,c,align=HORIZONTAL_ALIGNMENT_LEFT):
 while px>14 and sans.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
 draw_string(sans,Vector2(x,y),s,align,w,px,c)

func draw_server_menu():
 var ui=game.link.ui
 if ui.toast and Time.get_ticks_msec()<ui.expires:
  draw_rect(Rect2(464,138,672,58),INK)
  fitted(480,174,ui.toast,640,19,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 if ui.hint:
  draw_rect(Rect2(504,600,592,40),INK)
  fitted(518,627,ui.hint,564,18,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 var m=ui.top()
 if not m:
  draw_rect(Rect2(35,750,210,39),INK)
  text_at(51,776,game.settings.binding("player")+"    Меню игрока",18,GOLD)
  return
 var pg=ui.page(m)
 var node=m.nodes[m.path[-1][0]]
 var height=134
 var subtitle=m.subtitle if not node.id else node.desc
 if subtitle:height+=30
 for row in pg.rows:
  height+=13 if row[1].kind==3 else 42
  if row[1].desc and row[1].kind==0:height+=22
 if pg.pages>1:height+=36
 if m.nodes[0].desc:height+=29
 var y=maxi(20,roundi(440-height*.5))
 var left=35
 var width=488
 draw_rect(Rect2(left,y,width,height),Color("071321f4"))
 draw_rect(Rect2(left,y,width,height),Color("95734c"),false,1.3)
 draw_rect(Rect2(left,y,4,66),GOLD)
 fitted(57,y+43,node.label,321,28,GOLD)
 fitted(380,y+42,node.hint,120,18,Color("98aebe"),HORIZONTAL_ALIGNMENT_RIGHT)
 y+=69
 if subtitle:
  fitted(57,y+17,subtitle,442,17,WHITE)
  y+=30
 draw_line(Vector2(56,y),Vector2(502,y),Color("726048"))
 y+=8
 for row in pg.rows:
  var n=row[1]
  if n.kind==3:
   draw_line(Vector2(56,y+6),Vector2(502,y+6),Color("384c59"))
   y+=13
   continue
  var disabled=bool(n.state&1)
  var ink=Color("acb8c5") if disabled else (Color("ff9578") if n.state&64 else WHITE)
  if row[0]:
   draw_rect(Rect2(55,y+6,30,30),Color("20313e") if disabled else Color("22424b"))
   fitted(55,y+28,str(row[0]),30,19,ink if disabled else ICE,HORIZONTAL_ALIGNMENT_CENTER)
  var right=n.right
  var label=("✓   " if n.state&2 else "")+n.label
  var room=250 if right else 367
  if n.hint:
   var label_width=mini(room-65,ceili(sans.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)+4)
   fitted(99,y+28,label,label_width,21,ink)
   fitted(105+label_width,y+28,n.hint,room-label_width,17,Color("a7bbc6"))
  else:fitted(99,y+28,label,room,21,ink)
  fitted(351,y+28,right,124,18,ink if disabled else GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
  if n.kind==1:text_at(487,y+28,"›",24,ink)
  y+=42
  if n.desc and n.kind==0:
   fitted(99,y+10,n.desc,397,16,Color("a5b7c8"))
   y+=22
 if pg.pages>1:
  var nav="8  Назад      %d / %d      9  Далее"%[pg.number+1,pg.pages] if m.view!=2 else "%d  Далее     %d / %d"%[pg.next,pg.number+1,pg.pages]
  text_at(57,y+23,nav,18,ICE)
  y+=36
 if m.nodes[0].desc:
  fitted(57,y+20,m.nodes[0].desc,440,17,WHITE)
  y+=29
 draw_line(Vector2(56,y+4),Vector2(502,y+4),Color("726048"))
 if m.view!=3:
  var back="Назад" if node.id else (node.close if node.close else "Закрыть")
  text_at(65,y+38,"0     "+back,20,GOLD)
  text_at(405,y+38,"B  /  N",17,Color("98aebe"))

const POWERS=["","Пробитие","Вампиризм","Ускорение","Регенерация","Невидимость","Пулемёт"]
const TINT=["","ff7862","c18aff","5bdaff","67ff9b","d1e8ff","ffb744"]
func draw_buffs():
 var now=Time.get_ticks_msec()
 var y=228
 for kind in game.link.buffs:
  var timer=game.link.buffs[kind]
  var remaining=timer[0]-now
  if remaining<=0:continue
  var color=Color(TINT[kind])
  draw_rect(Rect2(1310,y,254,64),INK)
  var p=Vector2(1529,y+32)
  draw_arc(p,24,0,TAU,48,Color("3c4656"),3,true)
  draw_arc(p,24,-PI*.5,TAU*remaining/timer[1]-PI*.5,48,color,3,true)
  fitted(1325,y+39,POWERS[kind],166,20,color)
  fitted(1509,y+39,str(ceili(remaining*.001)),40,18,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
  y+=70
 var armor=int(game.last_frame.get("armor",0))
 if armor>0:
  draw_rect(Rect2(346,805,160,62),INK)
  fitted(359,845,"БРОНЯ   %d"%armor,137,19,ICE)

func draw_scope():
 var tint=[ICE,GOLD,WHITE,Color("80ff80")][game.settings.values.crosshair]
 var mid=Vector2(800,450)
 var rim=Color("090d15")
 draw_arc(mid,687.,0.,TAU,256,rim,578.,true)
 draw_circle(mid,399.,INK,false,9.,true)
 draw_circle(mid,395.,GOLD,false,1.,true)
 for i in 4:
  var d=Vector2.RIGHT.rotated(i*PI*.5)
  var n=d.orthogonal()
  draw_line(mid+d*6.,mid+d*395.,rim,2.,true)
  draw_line(mid+d*148.,mid+d*395.,rim,6.,true)
  for j in range(1,6):
   var tick=mid+d*(24.*j)
   draw_line(tick-n*5.,tick+n*5.,rim,2.,true)
 for i in 48:
  var d=Vector2.RIGHT.rotated(i*TAU/48.)
  draw_line(mid+d*390.,mid+d*(375. if i%3==0 else 384.),GOLD,1.5,true)
