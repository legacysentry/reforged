extends SceneTree
# Drive the actual GTML controls and the gameplay input path. Never write the player's profile.
func _initialize():call_deferred("run")

func click(button):
 var pos=button.get_global_rect().get_center()
 assert(button.is_visible_in_tree() and pos.x<1600 and pos.y<900)
 var move=InputEventMouseMotion.new()
 move.position=pos
 root.push_input(move,true)
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.position=pos
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=down
  root.push_input(event,true)
 for i in 3:await process_frame

func key(code,down=true):
 var event=InputEventKey.new()
 event.physical_keycode=code
 event.keycode=code
 event.pressed=down
 root.push_input(event,true)

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 var path="user://options-test-%d.cfg"%OS.get_process_id()
 g.settings=preload("res://arena/settings.gd").new(path)
 root.add_child(g)
 var f=g.front
 for i in 10:await process_frame
 assert(f.visible and f.ready_ui)
 await click(f.menu.get_element_by_id("options"))
 assert(f.tab=="video")
 var video=f.form.get_element_by_id("quality")
 assert(video is OptionButton and video.item_count==3)
 video.select(0)
 video.item_selected.emit(0)
 await click(f.form.get_element_by_id("mouse"))
 f.form.get_element_by_id("sensitivity").value=150
 f.form.get_element_by_id("fov").value=80
 await click(f.form.get_element_by_id("keys"))
 await click(f.form.get_element_by_id("bind4"))
 assert(f.binding=="jump")
 key(KEY_J)
 key(KEY_J,false)
 assert(f.binds.jump==KEY_J and not f.binding)
 await click(f.form.get_element_by_id("apply"))
 assert(not f.tab and g.settings.binds.jump==KEY_J and not g.cam.environment.ssao_enabled)
 var saved=load("res://arena/settings.gd").new(path)
 assert(saved.values.sensitivity==150 and saved.binds.jump==KEY_J)
 await click(f.menu.get_element_by_id("options"))
 await click(f.form.get_element_by_id("reset"))
 await click(f.form.get_element_by_id("cancel"))
 assert(g.settings.binds.jump==KEY_J)
 await click(f.menu.get_element_by_id("local"))
 assert(g.mode==g.TRAIN and not g.menu and not f.visible)
 assert(is_equal_approx(g.cam.fov,80.))
 key(KEY_SPACE)
 assert(not g.read_move()&2)
 key(KEY_SPACE,false)
 key(KEY_J)
 assert(g.read_move()&2)
 key(KEY_J,false)
 key(KEY_ESCAPE)
 assert(g.menu and f.visible)
 await click(f.menu.get_element_by_id("local"))
 assert(g.mode==0 and g.menu)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("GTML menu clicks, tabs, apply, cancel, pause and live remapping OK")
 g.close_game()
