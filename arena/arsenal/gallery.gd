extends SceneTree
## godot --windowed --resolution 960x540 --script arena/arsenal/gallery.gd -- gallery
func _initialize():call_deferred("run")
func run():
 var arsenal=preload("res://arena/arsenal.gd").new()
 var game=preload("res://arena/arena.tscn").instantiate()
 root.add_child(game)
 game.hud.hide()
 var shots="gallery" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 var ads="ads" in OS.get_cmdline_user_args()
 var sheet=Image.create(5*350,4*240,false,Image.FORMAT_RGBA8)
 var idx=0
 var label=Label.new()
 label.add_theme_font_size_override("font_size",32)
 label.add_theme_constant_override("outline_size",7)
 label.position=Vector2(429,152) if not ads else Vector2(220,35)
 root.add_child(label)
 if shots:
  for i in 12:await process_frame
 assert(not arsenal.supports(0))
 for id in arsenal.NAMES:
  assert(arsenal.supports(id) and not arsenal.title(id).is_empty())
  var gear=arsenal.create(id)
  game.cam.add_child(gear)
  gear.scale=Vector3.ONE*.38
  game.finish_model(gear)
  var parts=gear.find_children("*","MeshInstance3D")
  assert(parts.size()>0)
  for part in parts:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var zoom=ads and id not in [4,29]
  game.cam.fov=47 if zoom else 69
  gear.position=.38*(Vector3(0,-.16,0) if zoom else Vector3(.0 if id==10 else .208,-.259,0))
  label.text=arsenal.title(id)
  if shots:
   for j in 3:await process_frame
   await RenderingServer.frame_post_draw
   var pic=root.get_texture().get_image()
   pic.convert(Image.FORMAT_RGBA8)
   var crop=Rect2i(126,45,700,480) if ads or id in [4,29,10] else Rect2i(246,60,700,480)
   var tile=pic.get_region(crop)
   tile.resize(350,240,Image.INTERPOLATE_LANCZOS)
   sheet.blit_rect(tile,Rect2i(0,0,350,240),Vector2i((idx%5)*350,int(idx/5)*240))
   idx+=1
  gear.free()
 if shots:sheet.save_png("/tmp/relics"+("-ads" if ads else "")+".png")
 print("Relic gallery OK ",arsenal.NAMES.size())
 game.close_game()
