extends SceneTree
# Exercise GTML controls, capture, draft cancellation and return to match.
func _initialize():call_deferred("run")

func key(code):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.physical_keycode=code
 ev.pressed=true
 Input.parse_input_event(ev)
 var up=ev.duplicate()
 up.pressed=false
 Input.parse_input_event(up)
 Input.flush_buffered_events()

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 var ui=g.front
 var storage="user://front-test-%d.cfg"%OS.get_process_id()
 g.settings.path=storage
 for i in 5:await process_frame
 assert(ui.ready_ui and ui.stage.is_visible_in_tree())
 assert(not ui.menu.get_element_by_id("leave").is_visible_in_tree())
 assert(ui.menu.get_element_by_id("start").text=="Войти на сервер")
 var start=ui.menu.get_element_by_id("start").get_global_rect()
 var options=ui.menu.get_element_by_id("options").get_global_rect()
 var exit_button=ui.menu.get_element_by_id("exit").get_global_rect()
 assert(is_equal_approx(options.position.y-start.end.y,exit_button.position.y-options.end.y))
 g.hud.hide()
 assert(not ui.stage.is_visible_in_tree())
 g.hud.show()
 assert(ui.stage.is_visible_in_tree())
 ui.menu.get_element_by_id("options").pressed.emit()
 assert(ui.tab=="video" and ui.form.visible)
 var display=ui.form.get_element_by_id("window")
 display.item_selected.emit(1)
 assert(ui.values.window==1 and ui.form.get_element_by_id("resolution").disabled)
 ui.form.get_element_by_id("mouse").pressed.emit()
 ui.form.get_element_by_id("sensitivity").value=163.
 assert(ui.values.sensitivity==163)
 ui.form.get_element_by_id("keys").pressed.emit()
 ui.form.get_element_by_id("bind4").pressed.emit()
 key(KEY_ESCAPE)
 assert(not ui.binding and ui.tab=="keys")
 ui.form.get_element_by_id("bind4").pressed.emit()
 key(KEY_W)
 assert(ui.binds.jump==KEY_W)
 ui.form.get_element_by_id("next").pressed.emit()
 assert(ui.page==1)
 ui.form.get_element_by_id("cancel").pressed.emit()
 assert(not ui.tab and not FileAccess.file_exists(storage))
 ui.menu.get_element_by_id("options").pressed.emit()
 ui.form.get_element_by_id("reset").pressed.emit()
 ui.form.get_element_by_id("keys").pressed.emit()
 ui.form.get_element_by_id("bind4").pressed.emit()
 key(KEY_W)
 ui.form.get_element_by_id("apply").pressed.emit()
 assert(not ui.tab and g.settings.binds.jump==KEY_W)
 assert(FileAccess.file_exists(storage))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(storage))
 # Simulate the pause menu without starting a network connection.
 g.mode=g.ONLINE
 g.team=2
 g.set_menu(false)
 assert(not ui.visible and not ui.stage)
 key(KEY_ESCAPE)
 assert(ui.visible and not ui.stage)
 assert(ui.menu.get_element_by_id("leave").is_visible_in_tree())
 assert(ui.menu.get_element_by_id("start").text=="Продолжить")
 ui.menu.get_element_by_id("options").pressed.emit()
 key(KEY_ESCAPE)
 assert(g.menu and not ui.tab)
 key(KEY_ESCAPE)
 assert(not g.menu)
 key(KEY_ESCAPE)
 ui.menu.get_element_by_id("leave").pressed.emit()
 assert(g.mode==0 and ui.stage and ui.visible)
 assert(not ui.menu.get_element_by_id("leave").is_visible_in_tree())
 print("GTML menu, draft controls, key capture and match pause OK")
 g.close_game()
