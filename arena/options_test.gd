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
 var fsr=f.form.get_element_by_id("fsr")
 assert(fsr is OptionButton and fsr.selected==0 and fsr.item_count==2)
 assert(f.form.get_element_by_id("brightness").get_global_rect().end.y<f.form.get_element_by_id("apply").get_global_rect().position.y)
 var show_fps=f.form.get_element_by_id("show_fps")
 assert(show_fps.selected==0 and not g.hud.fps_label.visible)
 show_fps.select(1)
 show_fps.item_selected.emit(1)
 assert(not g.hud.fps_label.visible)
 fsr.select(1)
 fsr.item_selected.emit(1)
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
 assert(saved.values.fsr==1)
 assert(saved.values.show_fps==1 and g.hud.fps_label.is_visible_in_tree())
 assert(g.hud.fps_label.text.ends_with(" FPS"))
 saved.apply_scaling(g)
 var active=saved.scaler
 saved.apply_scaling(g)
 assert(is_instance_valid(active) and saved.scaler==active)
 root.scaling_3d_scale=.75
 saved.values.fsr=0
 saved.apply_scaling(g)
 assert(not is_instance_valid(active) and root.scaling_3d_scale==1.)
 assert(saved.values.sensitivity==150 and saved.binds.jump==KEY_J)
 await click(f.menu.get_element_by_id("options"))
 await click(f.form.get_element_by_id("reset"))
 assert(f.form.get_element_by_id("fsr").selected==0)
 await click(f.form.get_element_by_id("cancel"))
 assert(g.settings.values.fsr==1 and g.hud.fps_label.visible)
 assert(g.settings.binds.jump==KEY_J)
 # Exercise the live input path without starting the adapter.
 g.mode=g.ONLINE
 g.team=2
 g.last_frame={"team_menu":false}
 g.set_menu(false)
 await process_frame
 assert(not g.menu and not f.visible)
 assert(is_equal_approx(g.cam.fov,80.))
 key(KEY_SPACE)
 assert(not g.read_move()&2)
 key(KEY_SPACE,false)
 key(KEY_J)
 assert(g.read_move()&2)
 key(KEY_J,false)
 key(KEY_ESCAPE)
 assert(g.menu and f.visible)
 await process_frame
 await click(f.menu.get_element_by_id("leave"))
 assert(g.mode==0 and g.menu)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("GTML menu clicks, tabs, apply, cancel, pause and live remapping OK")
 g.close_game()
