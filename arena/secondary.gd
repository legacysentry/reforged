extends RefCounted
## Mirrors the active item in LegacySentry's client snapshot.
## Local training only has the Sentinel and blade.
const FLAGS={16:1,17:2,22:4,15:16}
var item=-1
var enabled=false
var training_veil=false
var transition=0.
var zoom=1.
var scoped=false
var pending=false
var held=false

func release():
 pending=false
 held=false

func reset():
 release()
 training_veil=false
 sync(-1,0,90)

func sync(id:int,state:int,fov:float):
 var active=bool(state&FLAGS.get(id,0))
 if item!=id:
  transition=0.
  release()
 elif enabled!=active and id in [16,22]:
  transition=1.
 enabled=active
 item=id
 # Retain this game's base vertical FOV while matching the server's magnification.
 zoom=tan(deg_to_rad(fov*.5)) if id in [3,8,18,27] and fov>=1 and fov<90 else 1.
 scoped=id in [3,18] and zoom<1.

func label():
 match item:
  16,22:return "ГЛУШИТЕЛЬ" if enabled else ""
  17:return "ОЧЕРЕДЬ" if enabled else "ОДИНОЧНЫЙ"
  15:return "ОЧЕРЕДЬ" if enabled else "АВТО"
 return ""

func pose(gear:Node3D,dt:float):
 if item not in [16,22]:return
 transition=maxf(transition-dt/.88,0.)
 var ornament=gear.get_node("Veil")
 var blend=smoothstep(.15,.83,1.-transition if enabled else transition)
 ornament.visible=blend>.001
 ornament.scale=Vector3.ONE*(.8 if item==16 else 1.)*maxf(.001,blend)
 ornament.rotation.z=(1.-blend)*TAU
 if transition>0.:
  var roll=sin(transition*PI)
  gear.rotation.z-=.46*roll
  gear.rotation.x+=.12*roll
  gear.position.x-=.024*roll
