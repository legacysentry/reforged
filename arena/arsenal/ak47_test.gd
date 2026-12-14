extends SceneTree
## Exercise the same inventory path as an in-game weapon change.
func _initialize():call_deferred("run")

func run():
 var game=preload("res://arena/arena.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 game.hud.hide()
 game.mode=game.ONLINE
 game.last_frame={"id":1}
 game.team=2
 game.weapon=28
 game.equip(28)
 game._process(.3)
 var prop=game.gear
 assert(prop.visible and not game.models[22].visible)
 for name in ["Mantle","Crown","Coffer","Walnut","Gauntlet","Palm","Fingers","Grip"]:
  assert(prop.get_node(name).get_aabb().has_volume())
 assert(prop.get_node("Palm").mesh==game.models[22].get_node("Palm").mesh)
 if "shot" in OS.get_cmdline_user_args():
  root.size=Vector2i(1600,900)
  game.cam.position=Vector3(28,4.9,-70.86)
  game.cam.look_at(Vector3(28,4.8,-67))
  await capture(game,"view")
  for name in ["Gauntlet","Palm","Fingers","Grip"]:prop.get_node(name).hide()
  game.cam.fov=52
  prop.scale=Vector3.ONE
  prop.rotation=Vector3(.17,-1.34,.04)
  prop.position=Vector3(-.46,-.056,-.786)
  await capture(game,"profile")
 game.equip(22)
 game.equip(28)
 assert(game.gear==prop)
 print("Slot 28 equipment and shared gloves OK")
 game.close_game()

func capture(game,label):
 for i in 10:await process_frame
 await RenderingServer.frame_post_draw
 game.save_frame("/tmp/ak47-"+label+".png")
