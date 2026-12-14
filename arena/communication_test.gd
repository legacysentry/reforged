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

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.mode=g.ONLINE
 g.team=1
 g.set_menu(false)
 var chat=g.chat
 var net=g.link
 await process_frame
 press(KEY_U)
 await process_frame
 assert(chat.is_open() and chat.team and chat.visible)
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
 buf.append(4)
 buf.append_array("Ия".to_utf8_buffer())
 net.read_names(buf)
 assert(net.names==["Ия"])
 g.disconnect_session()
 assert(not chat.visible and not chat.is_open() and net.actions.is_empty())
 print("Chat focus, input isolation and protocol routing OK")
 quit()
