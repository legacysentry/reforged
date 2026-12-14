extends CanvasLayer
## LegacySentry's server-provided command palette and message history.
signal outgoing(line:String)
signal opened(value:bool)
enum {CLOSED,CHAT,COMMAND,PROMPT}
const GOLD=Color("f3cd88")
const ICE=Color("80f4ec")
const WHITE=Color("f1e8d8")
const MUTED=Color("a4b8c5")
const INK=Color("071321f9")
const RED=Color("ff997e")
const EN="qwertyuiop[]asdfghjkl;'zxcvbnm,."
const RU="йцукенгшщзхъфывапролджэячсмитьбю"
var wire=preload("res://arena/chat_wire.gd").new()
var compact_hidden=false:
 set(value):
  if value!=compact_hidden:panel.queue_redraw()
  compact_hidden=value
var next_expiry=0
var mode=CLOSED
var team=false
var scroll=0
var font=SystemFont.new()
var panel=Control.new()
var field=LineEdit.new()
var rows=[]
var selected=-1
var chosen=""
var buttons=[]
var emojis=[]
var history=[]
var recent=[]
var draft=""
var history_pos=-1
var token=""
var title=""
var limit=0
var error=""
var request_id=0
var request_text=""
var request_at=0
var choices=[]
var current={}
var start=0
var arg_index=-1
var prefix=""
var names=[]

func _ready():
 layer=12
 font.font_names=["Avenir Next","Arial","DejaVu Sans"]
 add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.draw.connect(paint)
 panel.add_child(field)
 field.hide()
 field.add_theme_font_override("font",font)
 field.add_theme_font_size_override("font_size",24)
 field.add_theme_color_override("font_color",WHITE)
 field.add_theme_color_override("caret_color",ICE)
 field.add_theme_color_override("font_placeholder_color",MUTED)
 for style in ["normal","focus"]:field.add_theme_stylebox_override(style,StyleBoxEmpty.new())
 field.context_menu_enabled=false
 field.text_changed.connect(edit)
 wire.ready.connect(func():outgoing.emit("ls2input ready 1"))
 wire.options.connect(func(id,list):
  if mode==COMMAND and id==request_id and request_text==field.text:
   choices=list
   refresh())
 wire.prompt.connect(func(key,label,initial,budget):
  token=key
  title=label
  limit=budget
  begin(PROMPT,initial))
 wire.cancel.connect(func(key):
  if key==token:close(false))
 wire.added.connect(func():
  if scroll:scroll=mini(scroll+1,wire.lines.size()-1))
 var path=preload("res://arena/transport.gd").game_dir()+"/cstrike/gfx/ls2/emoji_names.txt"
 if FileAccess.file_exists(path):
  for line in FileAccess.get_file_as_string(path).split("\n",false):
   var words=line.strip_edges().split(" ",false)
   if words.size()>1 and words[0].is_valid_hex_number(false):
    emojis.append([String.chr(words[0].hex_to_int()),words.slice(1)])

func is_open()->bool:return mode!=CLOSED

func chunk(kind,seq,bytes):
 wire.chunk(kind,seq,bytes)
 if mode==COMMAND and kind==80:refresh()
 panel.queue_redraw()

func reset():
 close(false)
 wire.reset()
 team=false
 history.clear()
 recent.clear()
 names=[]
 panel.queue_redraw()

func dismiss():
 close(true)

func close(notify):
 if not is_open():return
 if notify:
  if token:outgoing.emit("ls2input cancel "+token)
  if wire.registered:outgoing.emit("ls2cmd close")
 token=""
 mode=CLOSED
 scroll=0
 field.release_focus()
 field.hide()
 rows.clear()
 buttons.clear()
 opened.emit(false)
 panel.queue_redraw()

func begin(next,initial=""):
 if not is_open() and next!=PROMPT and wire.registered:outgoing.emit("ls2cmd open")
 mode=next
 history_pos=-1
 scroll=0
 buttons.clear()
 opened.emit(true)
 field.show()
 field.grab_focus()
 set_line(initial)

func set_line(line,caret=-1):
 field.text=line
 field.caret_column=line.length() if caret<0 else caret
 edit(line)

func edit(line):
 error=""
 chosen=""
 request_text=""
 choices.clear()
 if mode==CHAT and line.begins_with("/"):
  mode=COMMAND
  field.text=line.substr(1)
  field.caret_column=field.text.length()
 if mode==COMMAND and field.text.to_utf8_buffer().size()>105:error="Команда длиннее 105 байт"
 if mode==PROMPT and field.text.to_utf8_buffer().size()>limit:error="Максимум %d байт"%limit
 if mode==CHAT and field.text.length()>200:error="Максимум 200 символов"
 refresh()

func _process(_dt):
 if not is_open():
  if next_expiry and Time.get_ticks_msec()>=next_expiry:
   next_expiry=0
   panel.queue_redraw()
  return
 if mode==COMMAND and current and not current.disabled and not error and arg_index>=0 and arg_index<current.args.size() and current.args[arg_index].suggest:
  var now=Time.get_ticks_msec()
  if request_text!=field.text and now>=request_at:
   request_id=(request_id+1)&65535
   request_text=field.text
   request_at=now+100
   outgoing.emit("ls2cmd complete %d %s"%[request_id,field.text])

func handle(ev)->bool:
 if not is_open():
  if not ev is InputEventKey or not ev.pressed or ev.echo or ev.is_command_or_control_pressed() or ev.alt_pressed:return false
  var key=ev.physical_keycode if ev.physical_keycode else ev.keycode
  if key==KEY_SLASH:begin(COMMAND)
  elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_Y,KEY_U]:
   if key in [KEY_Y,KEY_U]:team=key==KEY_U
   begin(CHAT)
  else:return false
  return true
 if ev is InputEventMouseButton and ev.pressed:
  if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   move_selection(-1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1,true)
   return true
  if ev.button_index==MOUSE_BUTTON_LEFT:
   for item in buttons:
    if item[0].has_point(ev.position) and item[1]<rows.size():
     select(item[1])
     submit(true)
     return true
   return not field.get_global_rect().has_point(ev.position)
 if not ev is InputEventKey or not ev.pressed:return false
 var key=ev.keycode if ev.keycode else ev.physical_keycode
 match key:
  KEY_ESCAPE:dismiss()
  KEY_ENTER,KEY_KP_ENTER,KEY_TAB:
   if not ev.echo:submit(key==KEY_TAB)
  KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN:
   move_selection(-1 if key in [KEY_UP,KEY_PAGEUP] else 1,key in [KEY_PAGEUP,KEY_PAGEDOWN])
  KEY_BACKSPACE:
   if mode!=COMMAND or field.caret_column!=0 or field.has_selection():return false
   mode=CHAT
   edit(field.text)
  _:
   if mode==CHAT and field.text.is_empty() and ev.physical_keycode==KEY_SLASH:
    mode=COMMAND
    edit("")
   else:return false
 return true

func select(index):
 selected=index
 chosen=rows[index].name
 panel.queue_redraw()

func move_selection(dir,page):
 if page and mode==CHAT:
  scroll=clampi(scroll-dir*4,0,maxi(0,wire.lines.size()-1))
  panel.queue_redraw()
 elif rows:
  select(posmod(selected+dir,rows.size()))
 elif mode==CHAT and history:
  if history_pos<0:
   if dir>0:return
   draft=field.text
   history_pos=history.size()
  history_pos=maxi(0,history_pos+dir)
  if history_pos>=history.size():
   set_line(draft)
   history_pos=-1
  else:set_line(history[history_pos])

func swap(s):
 var out=""
 for c in s:
  var a=EN.find(c)
  var b=RU.find(c)
  out+=RU[a] if a>=0 else (EN[b] if b>=0 else c)
 return out

func score(c,q):
 if not q:return 0
 var val=0
 for word in [q,swap(q)]:
  var i=0
  for s in [c.name]+c.aliases:
   var name=s.to_lower().replace("ё","е")
   if name==word:val=maxi(val,500 if i==0 else 450)
   elif name.begins_with(word):val=maxi(val,400 if i==0 else 300)
   elif word in name:val=maxi(val,200 if i==0 else 150)
   i+=1
  if word in c.desc.to_lower().replace("ё","е"):val=maxi(val,100)
 return val

func refresh():
 rows=[]
 selected=-1
 current={}
 arg_index=-1
 field.position=Vector2(545,100)
 field.size=Vector2(615,48)
 field.placeholder_text="Введите сообщение или / для команд"
 if mode==COMMAND:
  field.placeholder_text="Поиск по названию или описанию"
  var text=field.text
  var q=text.get_slice(" ",0).to_lower().replace("ё","е")
  for c in wire.commands.values():
   var rank=score(c,q)
   if rank==0 and q:continue
   if rank>=450 and " " in text:
    current=c
    break
   c.rank=rank
   if not q and c.name in recent:c.rank=50-recent.find(c.name)
   rows.append(c)
  if current:
   rows=choices.duplicate()
   var quoted=false
   arg_index=0
   start=text.find(" ")+1
   for i in range(start,text.length()):
    if text[i]=='"':quoted=not quoted
    if text[i]==" " and not quoted:
     if arg_index==current.args.size()-1 and current.args[arg_index].kind==0:break
     if i>start:arg_index+=1
     start=i+1
   prefix=text.substr(start).strip_edges().replace('"',"")
   if arg_index>=current.args.size() or not current.args[arg_index].suggest:rows=[]
  else:
   rows.sort_custom(func(a,b):return a.rank>b.rank)
   # Do not silently run a different match when the exact command is disabled.
   if rows and rows[0].rank>=450 and rows[0].disabled and not chosen:chosen=rows[0].name
 elif mode==CHAT:
  start=field.text.rfind(" ")+1
  var word=field.text.substr(start)
  var q=word.substr(1).to_lower()
  if word.begins_with("@"):
   var people=names.duplicate()
   for line in wire.lines:
    if line.name and line.name not in people:people.append(line.name)
   for name in people:
    if not q or q in name.to_lower() or swap(q) in name.to_lower():rows.append({"name":"@"+name+" ","label":"@"+name,"disabled":false,"tag":""})
    if rows.size()>=6:break
  elif word.begins_with(":") and q.length()>=2:
   for e in emojis:
    for alias in e[1]:
     if q in alias or swap(q) in alias:
      rows.append({"name":e[0],"label":e[0]+"   "+e[1][0],"disabled":false,"tag":""})
      break
    if rows.size()>=6:break
 else:field.placeholder_text="Введите текст"
 for i in rows.size():
  if (chosen and rows[i].name==chosen) or (not chosen and not rows[i].disabled):
   selected=i
   break
 panel.queue_redraw()

func submit(tab):
 if error:return
 var s=field.text.strip_edges()
 var option=rows[selected] if selected>=0 else {}
 if mode==PROMPT:
  if tab:return
  for packet in wire.prompt_packets(token,field.text):outgoing.emit(packet)
  token=""
 elif mode==CHAT:
  if option:
   set_line(field.text.left(start)+option.name)
   return
  if tab:
   team=not team
   panel.queue_redraw()
   return
  if s:
   for packet in wire.chat_packets(s,team):outgoing.emit(packet)
   if history.is_empty() or history[-1]!=s:history.append(s)
   if history.size()>50:history.pop_front()
 elif mode==COMMAND:
  var c=current if current else option
  if not c or c.disabled:return
  if not current:
   if tab or " " in field.text or c.args.any(func(a):return not a.optional):
    set_line(c.name+" "+field.text.substr(field.text.find(" ")+1) if " " in field.text else c.name+" ")
    return
   s=c.name
  else:
   if option and (tab or (prefix!=option.name and (chosen or not prefix or current.args[arg_index].kind==2))):
    var value=option.name.replace('"',"")
    set_line(field.text.left(start)+('"'+value+'"' if " " in value else value)+" ")
    return
   if tab:return
   for i in c.args.size():
    if not c.args[i].optional and (arg_index<i or (arg_index==i and not prefix)):
     error="Укажите «"+c.args[i].name+"»"
     panel.queue_redraw()
     return
   s=c.name+s.substr(s.find(" ")) if " " in s else c.name
  if ("ls2cmd run "+s).to_utf8_buffer().size()>127:return
  recent.erase(c.name)
  recent.push_front(c.name)
  outgoing.emit("ls2cmd run "+s)
 close(true)

func label(x,y,text,color=WHITE,px=18,width=-1,right=false):
 panel.draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT,width,px,color)

func signature(cmd):
 var out=""
 for arg in cmd.args:out+="  "+("["+arg.name+"]" if arg.optional else "‹"+arg.name+"›")
 return out

func paint():
 buttons.clear()
 if not is_open():
  next_expiry=0
  if not compact_hidden:paint_feed(false)
  return
 panel.draw_rect(Rect2(0,0,1600,900),Color("01081266"))
 var accent=GOLD
 var channel="КОМАНДЫ"
 var shortcut="↑ ↓   Выбор       Tab   Дополнить       Enter   Выполнить       Esc   Закрыть"
 if mode==CHAT:
  var target="say_team" if team else "say"
  var info=wire.channels.get(target,["Своим",GOLD] if team else ["Всем",ICE])
  channel=info[0].to_upper()
  accent=info[1]
  shortcut="Tab   Канал       ↑ ↓   История       /   Команды       Enter   Отправить       Esc   Закрыть"
 elif mode==PROMPT:
  channel="ВВОД"
  shortcut="Enter   Подтвердить       Esc   Отмена"
 var first=clampi(selected-3,0,maxi(0,rows.size()-8))
 var count=mini(8,rows.size())
 var tall=mode==COMMAND and not current
 var height=58 if tall else 41
 var y=166
 var extra=46 if current or mode==PROMPT else 0
 var bottom=y+height*count+extra+52
 panel.draw_rect(Rect2(388,86,824,bottom-80),INK)
 panel.draw_rect(Rect2(388,86,824,bottom-80),Color("89734f"),false,1.4)
 panel.draw_rect(Rect2(388,86,5,74),accent)
 panel.draw_rect(Rect2(404,99,124,49),Color(accent,.11))
 label(417,130,channel,accent,16,106)
 label(1164,130,str(field.text.length()) if mode==CHAT else ("/" if mode==COMMAND else ""),MUTED,17,28,true)
 panel.draw_line(Vector2(404,159),Vector2(1196,159),Color("46535b"))
 if current or mode==PROMPT:
  label(416,y+28,"/"+current.name+signature(current) if current else title,GOLD,19,765)
  y+=extra
 for i in range(first,first+count):
  var row=rows[i]
  var rect=Rect2(404,y,790,height-2)
  buttons.append([rect,i])
  var active=selected==i
  if active:
   panel.draw_rect(rect,Color("193845"))
   panel.draw_rect(Rect2(404,y,3,height-2),ICE)
  var tint=MUTED if row.disabled else (ICE if active else WHITE)
  if tall:
   var name="/"+row.name
   label(420,y+22,name+signature(row),tint,19,568)
   var detail=row.reason if row.disabled and row.reason else row.desc
   label(420,y+45,detail,RED if row.disabled else MUTED,16,745)
  else:label(420,y+27,row.label,tint,19,568)
  label(995,y+(22 if tall else 27),row.tag,GOLD if not row.disabled else MUTED,16,181,true)
  y+=height
 if rows.size()>count:
  var span=height*count
  panel.draw_rect(Rect2(1194,y-span+span*first/float(rows.size()),2,span*count/float(rows.size())),GOLD)
 var hint=error
 if not hint and mode==COMMAND:
  if not wire.registered:hint="Ожидание списка команд с сервера"
  elif current and current.disabled:hint=current.reason
  elif selected>=0 and rows[selected].disabled:hint=rows[selected].reason
  elif not rows and not current:hint="Подходящих команд нет"
 label(417,y+32,hint if hint else shortcut,RED if hint else MUTED,16,765)
 if mode==CHAT:paint_feed(true)

func paint_feed(expanded):
 var now=Time.get_ticks_msec()
 var y=732
 var n=0
 var width=808 if expanded else 604
 var x=396 if expanded else 35
 var floor_y=470 if rows else 239
 for i in range(wire.lines.size()-1-scroll,-1,-1):
  var l=wire.lines[i]
  if not expanded and l.until<=now:continue
  if not expanded and (not next_expiry or l.until<next_expiry):next_expiry=l.until
  var prefix_text=""
  if l.flags&4:prefix_text+="[СВОИМ]  "
  if l.badge:prefix_text+="["+l.badge+"]  "
  if l.name:prefix_text+=l.name+"   "
  var tint=WHITE if not l.kind else (RED if l.kind==3 else GOLD)
  var text=prefix_text+l.text+("  ×%d"%l.count if l.count>1 else "")
  var measured=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,width-38,18)
  var h=ceili(measured.y)+13
  if y-h<(floor_y if expanded else 356) and n>0:break
  y-=h
  panel.draw_rect(Rect2(x,y,width,h-1),Color("0c3341f8") if l.flags&1 else Color("071321f0" if expanded else "071321cf"))
  panel.draw_rect(Rect2(x,y,3,h-1),GOLD if l.kind else (l.color if l.badge else ICE))
  panel.draw_multiline_string(font,Vector2(x+16,y+23),text,HORIZONTAL_ALIGNMENT_LEFT,width-38,18,-1,tint)
  n+=1
  if not expanded and n>=8:break
 if expanded:
  panel.draw_rect(Rect2(x,732,width,39),INK)
  label(x+16,758,"КОЛЕСО   История     ·     @   Игроки     ·     :   Эмодзи",MUTED,16)
  label(x+550,758,"↑  %d"%scroll if scroll else "ЧАТ",ICE,16,240,true)
