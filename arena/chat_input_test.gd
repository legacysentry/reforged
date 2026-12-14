extends SceneTree
# No network. Simulate keyboard events in the full scene and inspect its offline queue.
func _initialize():call_deferred("run")

func press(code,c=""):
 var ev=InputEventKey.new()
 ev.physical_keycode=code
 ev.keycode=code
 ev.pressed=true
 ev.unicode=c.unicode_at(0) if c else 0
 Input.parse_input_event(ev)
 var release=ev.duplicate()
 release.pressed=false
 Input.parse_input_event(release)

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.mode=g.ONLINE
 g.team=1
 g.set_menu(false)
 press(KEY_Y,"y")
 for frame in 3:await process_frame
 assert(g.chat.is_open() and g.chat.field.has_focus())
 press(KEY_W,"ц")
 press(KEY_SPACE," ")
 press(KEY_B,"b")
 press(KEY_3,"3")
 for frame in 3:await process_frame
 assert(g.chat.field.text=="ц b3")
 assert(g.get_buttons()==0 and g.link.actions.is_empty())
 press(KEY_ENTER)
 for frame in 3:await process_frame
 assert(g.link.actions==["22 ls2say all 1 1 ц b3"])
 assert(not g.chat.is_open())
 press(KEY_SLASH,"/")
 for frame in 3:await process_frame
 assert(g.chat.mode==g.chat.COMMAND and g.chat.field.text=="")
 press(KEY_ESCAPE)
 for frame in 3:await process_frame
 assert(not g.chat.is_open() and not g.menu)
 g.disconnect_session()
 print("Real keyboard and input blocking OK")
 g.close_game()
