extends SceneTree
# Exercise real input routing without starting the native client.
func _initialize():call_deferred("run")

func press(key,unicode=0):
 var ev=InputEventKey.new()
 ev.pressed=true
 ev.physical_keycode=key
 ev.keycode=key
 ev.unicode=unicode
 Input.parse_input_event(ev)
 ev=ev.duplicate()
 ev.pressed=false
 Input.parse_input_event(ev)
 Input.flush_buffered_events()

func tab(down):
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_TAB
 ev.keycode=KEY_TAB
 ev.pressed=down
 root.push_input(ev,true)

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.mode=g.ONLINE
 g.team=1
 g.set_menu(false)
 var chat=g.chat
 var net=g.link
 await process_frame
 tab(true)
 assert(g.show_scores and g.get_buttons()&32768)
 tab(false)
 assert(not g.show_scores and not (g.get_buttons()&32768))
 tab(true)
 press(KEY_U)
 await process_frame
 assert(chat.is_open() and chat.team and chat.visible and not g.show_scores)
 tab(false)
 tab(true)
 assert(not g.show_scores and not (g.get_buttons()&32768))
 tab(false)
 press(KEY_B,98)
 press(KEY_SPACE,32)
 press(KEY_3,51)
 await process_frame
 assert(chat.field.text=="b 3" and g.get_buttons()==0 and g.jump_edges.is_empty())
 assert(net.actions.is_empty())
 press(KEY_ESCAPE)
 assert(not chat.is_open() and not g.menu)
 press(KEY_SLASH)
 assert(chat.mode==chat.COMMAND)
 press(KEY_ESCAPE)
 press(KEY_B)
 assert(net.actions==[10])
 net.actions.clear()
 net.send_line("disconnect")
 net.send_line("ls2cmd run menu\nquit")
 net.send_line("ls2cmd run "+"я".repeat(90))
 assert(net.actions.is_empty())
 net.send_line("ls2cmd run menu")
 assert(net.actions==["22 ls2cmd run menu"])
 var buf=PackedByteArray()
 buf.resize(33)
 buf.append_array(PackedByteArray([7,2,255,255,9,0,45,0,4]))
 buf.append_array("Ия".to_utf8_buffer())
 net.read_roster(buf)
 assert(net.names==["Ия"])
 assert(net.roster==[{"id":7,"team":2,"name":"Ия","score":-1,"deaths":9,"ping":45}])
 net.read_roster(buf.slice(0,-1))
 assert(net.roster.size()==1)
 buf.resize(33)
 for id in range(1,33):
  buf.append_array(PackedByteArray([id,id%3,6,0,9,0,57,0,1,65]))
 net.read_roster(buf)
 g.last_frame={"id":7}
 tab(true)
 await process_frame
 await process_frame
 assert(g.show_scores and net.roster.size()==32)
 g.set_menu(true)
 assert(not g.show_scores)
 tab(false)
 net.read_roster(buf.slice(0,33))
 assert(net.roster.is_empty() and net.names.is_empty())
 g.disconnect_session()
 assert(not chat.visible and not chat.is_open() and net.actions.is_empty())
 print("Chat focus, Tab scoreboard, full roster and protocol routing OK")
 quit()
