extends Node

# Use viewport GPU timestamps so a CPU stall or a frame limiter cannot blur the scene.
const SAMPLE_COUNT=30
const MIN_SCALE=.55
var samples:=PackedFloat32Array()
var spare_windows:=0
var skip:=15
var last_size:=Vector2i.ZERO

static func next_scale(scale:float,height:int,gpu_ms:float,target:float,allow_raise:bool)->float:
 var floor_scale=clampf(900./maxi(1,height),MIN_SCALE,1.)
 var load_ratio=gpu_ms*target/1000.
 if load_ratio>1.02:
  return maxf(floor_scale,floorf(scale*sqrt(.88/load_ratio)*20.)/20.)
 if allow_raise and load_ratio>0. and load_ratio<.72:
  return clampf(scale+.05,floor_scale,1.)
 return maxf(scale,floor_scale)

func _ready():
 RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)

func _exit_tree():
 var vp=get_viewport()
 RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),false)
 vp.scaling_3d_scale=1.
 vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR

func _process(_delta):
 var window=get_window()
 if not window.has_focus():return
 if last_size!=window.size:
  last_size=window.size
  samples.clear()
  skip=15
  spare_windows=0
 if skip>0:
  skip-=1
  return
 var gpu_ms=RenderingServer.viewport_get_measured_render_time_gpu(window.get_viewport_rid())
 if gpu_ms<=0.:return
 samples.append(gpu_ms)
 if samples.size()<SAMPLE_COUNT:return
 samples.sort()
 var median=samples[SAMPLE_COUNT/2]
 samples.clear()
 var refresh=DisplayServer.screen_get_refresh_rate(window.current_screen)
 var target=refresh if refresh>0. else 60.
 if Engine.max_fps>0:target=minf(target,Engine.max_fps)
 # Reallocation is expensive. Recover detail only after sustained headroom.
 spare_windows=spare_windows+1 if median*target<720. else 0
 var scale=next_scale(window.scaling_3d_scale,window.size.y,median,target,spare_windows>=6)
 if is_equal_approx(scale,window.scaling_3d_scale):return
 window.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if scale<.999 else Viewport.SCALING_3D_MODE_BILINEAR
 window.scaling_3d_scale=scale
 spare_windows=0
 skip=15
