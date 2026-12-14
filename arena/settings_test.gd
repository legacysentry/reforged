extends SceneTree
const Options=preload("res://arena/settings.gd")
func _initialize():
 var path="user://arena-settings-%d.cfg"%OS.get_process_id()
 var a=Options.new(path)
 assert(a.window_size(Vector2i(3456,2104),0)==Vector2i(2928,1647))
 assert(a.window_size(Vector2i(3456,2104),2)==Vector2i(1600,900))
 assert(a.window_size(Vector2i(1366,699),4)==Vector2i(1232,693))
 var keys=a.binds.duplicate()
 for key in keys.values():assert(a.allowed(key),str(key))
 assert(a.rebind(keys,"jump",KEY_W))
 assert(keys.forward==KEY_SPACE and a.binds.forward==KEY_W)
 assert(not a.rebind(keys,"jump",KEY_ESCAPE))
 assert(a.rebind(keys,"alt",-1) and keys.fire==-2)
 var v=a.values.duplicate()
 v.sensitivity=138
 assert(a.commit(v,keys))
 var b=Options.new(path)
 assert(b.values==v and b.binds==keys)
 var ev=InputEventKey.new()
 ev.physical_keycode=KEY_W
 assert(b.mapped(ev)==KEY_SPACE)
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 assert(b.mapped(click)==-2)
 keys.jump=keys.forward
 assert(not b.commit(v,keys))
 assert(b.commit(b.DEFAULTS,b.KEYS))
 assert(Options.new(path).binds==a.KEYS)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("Settings storage, validation, key and mouse swaps OK")
 quit()
