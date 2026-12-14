extends SceneTree
# Offline fixture. The transcript never goes to the engine or a server.
var chat=preload("res://arena/chat.gd").new()
var transcript=[]
var game
func _initialize():call_deferred("run")

func key(k):
 var ev=InputEventKey.new()
 ev.pressed=true
 ev.keycode=k
 ev.physical_keycode=k
 assert(chat.handle(ev))

func string(s):
 var data=s.to_utf8_buffer()
 return PackedByteArray([data.size()&255,data.size()>>8])+data

func cmd(name,desc,tag="",disabled=false):
 return string(name)+string(desc)+string(tag)+string("")+PackedByteArray([int(disabled)])+string("Недоступно" if disabled else "")+PackedByteArray([0])

func capture(file):
 if "shot" not in OS.get_cmdline_user_args():return
 for i in 12:await process_frame
 root.get_texture().get_image().save_png("/tmp/"+file+".png")

func run():
 if "shot" in OS.get_cmdline_user_args():
  var g=load("res://arena/arena.tscn").instantiate()
  root.add_child(g)
  game=g
  g.hud.hide()
 root.add_child(chat)
 chat.outgoing.connect(func(s):transcript.append(s))
 var list=PackedByteArray([2,4,0])+cmd("menu","Главное меню игрока","Меню")+PackedByteArray([0])
 list+=cmd("laser","Установить лазер","Постройки",true)+PackedByteArray([0])
 list+=cmd("guns","Выбор снаряжения","Меню")+PackedByteArray([0])
 list+=cmd("map","Перейти на карту","Карты")+PackedByteArray([1])+string("карта")+PackedByteArray([2,0])
 chat.chunk(80,255,PackedByteArray([1])+list.slice(0,12))
 chat.chunk(80,0,PackedByteArray([2])+list.slice(12))
 assert(chat.wire.commands.size()==4 and transcript==["ls2input ready 1"])
 var line=PackedByteArray([3,1,2,1])+string("A")+string("VIP")+PackedByteArray([220,156,76])+string("Корвин")+string("У северных ворот есть портал")
 chat.chunk(67,1,line)
 chat.chunk(67,2,line)
 assert(chat.wire.lines[0].count==2)
 chat.chunk(67,3,PackedByteArray([3,3,1])+string("Лазурь захватила флаг")+string(""))
 key(KEY_SLASH)
 await capture("chat-commands")
 chat.set_line("лазер")
 assert(chat.selected==-1)
 chat.set_line("ьутг")
 key(KEY_ENTER)
 assert(transcript[-2]=="ls2cmd run menu")
 key(KEY_U)
 chat.set_line("Привет, @")
 await capture("chat-history")
 key(KEY_TAB)
 assert(chat.field.text=="Привет, @Корвин ")
 key(KEY_ENTER)
 assert(transcript[-2]=="ls2say team 1 1 Привет, @Корвин")
 key(KEY_Y)
 chat.set_line("/map ")
 await create_timer(.2).timeout
 assert(transcript[-1].begins_with("ls2cmd complete "))
 var options=PackedByteArray([3,5,chat.request_id,0,1,0])+string("forest")+string("Сумрачный лес")+string("")
 chat.chunk(80,1,options)
 key(KEY_TAB)
 assert(chat.field.text=="map forest ")
 key(KEY_ENTER)
 assert(transcript[-2]=="ls2cmd run map forest")
 chat.chunk(80,2,PackedByteArray([3,6,9,0,0,0,0,0,0,0])+string("Имя")+string("Q")+PackedByteArray([50,0]))
 assert(chat.is_open())
 key(KEY_ENTER)
 assert(transcript[-2]=="ls2input 9 0 1 UQ")
 var joined=""
 for packet in chat.wire.chat_packets("ю".repeat(200),false):
  assert(packet.to_utf8_buffer().size()<=127)
  joined+=packet.split(" ",false,4)[4]
 assert(joined=="ю".repeat(200))
 chat.reset()
 assert(chat.wire.lines.is_empty() and not chat.is_open())
 print("Chat and palette OK")
 if game:game.close_game()
 else:quit()
