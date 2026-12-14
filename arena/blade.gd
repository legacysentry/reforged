extends RefCounted
# Xash knife_e animation ids. All movement is in camera-local space.
var elapsed=0.
var duration=0.
var side=1.
var thrust=false

func reset():
 duration=0.
 elapsed=0.

func play(sequence):
 if sequence not in [1,2,4,5,6,7]:return
 thrust=sequence in [4,5]
 side=1. if sequence in [1,6] else -1.
 duration=.76 if thrust else .37
 elapsed=0.

func apply(gear,dt):
 if elapsed>=duration:return
 elapsed=minf(elapsed+dt,duration)
 var t=elapsed/duration
 var wind=smoothstep(0.,.16,t)*(1.-smoothstep(.16,.42,t))
 var swing=smoothstep(.15,.43,t)*(1.-smoothstep(.48,1.,t))
 var sweep=sin(PI*smoothstep(.12,.59,t))
 var wrist=Vector3(.015,-.084,-.413)*.38
 var rot:Vector3
 var shift:Vector3
 if thrust:
  rot=Vector3(-.26*swing,.11*swing,-.28*wind-.48*swing)
  shift=Vector3(-.13*swing,.07*swing-.04*wind,.085*wind-.32*swing)
 else:
  var across=(swing-.48*wind) if side>0. else (.72*wind-.22*swing)
  rot=Vector3(.20*wind-.14*swing,.72*across,-.20*swing+.09*wind)
  shift=Vector3(-.23*across-.11*sweep,.085*wind+.075*sweep+.035*swing,.015*wind-.09*sweep)
 var rotation=Basis.from_euler(rot)
 gear.position+=shift*.38+wrist-rotation*wrist
 gear.rotation+=rot
