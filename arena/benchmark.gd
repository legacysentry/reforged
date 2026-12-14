extends SceneTree
# Offline, fixed workload. Only override settings in memory for this process.
const FRAMES=180

func _initialize():
 if DisplayServer.get_name()=="headless":
  push_error("Для замера нужен графический рендерер.")
  quit(1)
  return
 call_deferred("run")

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 g.args=PackedStringArray()
 g.settings.values.merge({"quality":2,"msaa":0,"vsync":0,"fps":0,"fsr":0,"brightness":100},true)
 root.add_child(g)
 g.music.stop()
 g.hud.hide()
 if not g.valid:
  push_error(g.status)
  quit(1)
  return
 root.grab_focus()
 var rid=root.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 print("Native ",root.size," ",RenderingServer.get_current_rendering_driver_name()," High, MSAA off, FSR off")
 g.cam.position=Vector3(35,1.58,-36)
 g.cam.look_at(Vector3(36,2.4,-57))
 await measure("street",g.cam)
 g.overview()
 await measure("overview",g.cam)
 g.close_game()

func measure(label,cam):
 var yaw=cam.rotation.y
 for i in 90:
  cam.rotation.y=yaw+.12*sin(i*TAU/90.)
  await RenderingServer.frame_post_draw
 var times=PackedInt64Array()
 var gpu=PackedFloat32Array()
 var start=Time.get_ticks_usec()
 var prev=start
 var focused=true
 for i in FRAMES:
  cam.rotation.y=yaw+.12*sin(i*TAU/90.)
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  times.append(now-prev)
  prev=now
  gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
  focused=focused and root.has_focus()
 times.sort()
 gpu.sort()
 print("%s  %.1f FPS  p95 %.2f ms  GPU median %.2f ms  scale %.2f  focused %s" % [
  label,FRAMES*1000000./(prev-start),times[ceili(.95*FRAMES)-1]*.001,gpu[FRAMES/2],root.scaling_3d_scale,focused])
