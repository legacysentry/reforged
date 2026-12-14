extends RefCounted
## Pure presentation. Both timelines are sampled directly so a missed render
## frame cannot skip a handoff or leave props behind after a weapon change.
const RELOAD_SECONDS=3.05
const SUPPORT=Vector3(0,0,-.625)
const WRIST=Vector3(-.133,-.099,-.594)
const ELBOW=Vector3(-.43,-.318,-.065)
const CELL=Vector3(0,-.145,-.44)
const SOCKET=Vector3(0,0,-.94)
const HOLD=Vector3(0,0,-.128)
var elapsed=0.

func reset():
 elapsed=0.

func pulse(t,a,b,c):
 return smoothstep(a,b,t)-smoothstep(b,c,t)

func pivot(point:Vector3,target:Vector3,rotation:Basis)->Transform3D:
 return Transform3D(rotation,target-rotation*point)

func grip(gear,target,rotation,open,weight):
 var palm=pivot(SUPPORT,target,rotation)
 gear.get_node("Palm").transform=palm
 var knuckle=Vector3(-.094,-.089,-.615)
 gear.get_node("Fingers").transform=palm*pivot(knuckle,knuckle,Basis(Vector3.BACK,-.62*open))
 # Aim the forearm back out of frame, keeping its cuff on the wrist. The
 # elbow follows only part of the wrist's rotation and lateral travel.
 var wrist=palm*WRIST
 var elbow=gear.transform.affine_inverse()*Vector3(-.116,-.206,-.078)
 var direction=(wrist-elbow).normalized()
 var rest=WRIST-ELBOW
 var turn=Quaternion(rest.normalized(),direction)
 var bend=Basis(Quaternion.IDENTITY.slerp(turn,weight))
 var stretch=clampf(wrist.distance_to(elbow)/rest.length(),1.,1.48)
 var axis=rest.normalized()
 var lengthen=Basis.IDENTITY
 for i in 3:lengthen[i]+=axis*(axis[i]*(stretch-1.)*weight)
 gear.get_node("Gauntlet").transform=pivot(WRIST,wrist,bend*lengthen)

func reload_pose(gear,cell,spent,t):
 var tilt=smoothstep(.01,.19,t)-smoothstep(.76,.985,t)
 var lift=pulse(t,.0,.155,.38)
 var tug=pulse(t,.206,.265,.36)
 var seat=pulse(t,.56,.63,.675)
 var tap=pulse(t,.67,.71,.752)
 var release=pulse(t,.73,.798,.863)
 var settle=pulse(t,.90,.964,1.)
 gear.rotation+=Vector3(.158*tilt-.076*tug+.065*seat+.033*tap-.042*release,
  -.245*tilt+.085*lift+.046*release,-.82*tilt-.15*lift+.09*tug+.064*seat+.036*settle)
 gear.position+=.38*Vector3(-.044*tilt+.03*tug,.104*tilt+.027*lift-.027*tug+.023*seat+.01*tap,
  .044*tilt+.027*tug-.021*seat+.03*release)
 # The spent prop leaves on its own arc. The replacement arrives from
 # below the frame, on a different path, with a brief settling motion.
 var pull=smoothstep(.204,.32,t)
 var fall=maxf(0.,t-.305)*RELOAD_SECONDS
 var drift=Vector3(-.026*pull,-.215*pull,.025*pull)
 drift+=gear.basis.inverse()*Vector3(-.94*fall,-1.03*fall-3.8*fall*fall,-.31*fall)
 var old_basis=Basis.from_euler(Vector3(.09*pull+fall*2.7,-.12*pull-fall*2.,-.05*pull-fall*4.))
 spent.visible=t>=.2 and t<.49
 spent.transform=pivot(CELL,CELL+drift,old_basis)
 cell.visible=t<.2 or t>=.37
 var bring=smoothstep(.37,.566,t)
 var align=smoothstep(.47,.59,t)
 var press=smoothstep(.555,.628,t)
 var offset=Vector3(-.26,-.75,.17).lerp(Vector3(-.01,-.154,.013),bring)
 offset+=Vector3(-.065,0.,.042)*sin(PI*bring)
 offset=offset.lerp(Vector3.ZERO,press)+Vector3.UP*(.009*seat-.008*pulse(t,.63,.655,.69)+.004*tap)
 var fresh_basis=Basis.from_euler(Vector3(-.31,.38,.29)*(1.-align))
 cell.transform=pivot(CELL,CELL+offset,fresh_basis) if t>=.37 else Transform3D.IDENTITY
 var reach=smoothstep(.054,.194,t)-smoothstep(.755,.934,t)
 var swing=pulse(t,.054,.121,.194)+pulse(t,.755,.833,.934)
 var contact=CELL+Vector3(0,.026,0)
 var grasp=spent.transform*contact
 var angle=old_basis
 if t>.305:
  var transfer=smoothstep(.305,.387,t)
  grasp=grasp.lerp(cell.transform*contact if t>=.37 else contact+Vector3(-.26,-.75,.17),transfer)
  angle=angle.slerp(fresh_basis,transfer)
 var target=SUPPORT.lerp(grasp,reach)+Vector3(-.092,-.069,.013)*swing
 target+=Vector3.DOWN*.039*pulse(t,.647,.676,.71)
 var opening=swing+pulse(t,.29,.344,.44)+.55*pulse(t,.64,.676,.72)
 grip(gear,target,Basis.IDENTITY.slerp(angle,reach)*Basis(Vector3.BACK,.36*reach),opening,tilt)
 return release

func veil_pose(gear,t):
 var veil=gear.get_node("Veil")
 var tilt=smoothstep(0.,.22,t)-smoothstep(.78,1.,t)
 var reach=smoothstep(.035,.21,t)-smoothstep(.742,.946,t)
 var lift=smoothstep(.21,.455,t)
 var align=smoothstep(.31,.49,t)
 var meet=smoothstep(.462,.526,t)
 var turn1=smoothstep(.516,.594,t)
 var turn2=smoothstep(.623,.707,t)
 var twist=turn1+turn2
 var pressure=pulse(t,.486,.528,.567)+.6*pulse(t,.614,.697,.737)
 gear.rotation+=Vector3(.149*tilt-.028*pressure,.31*tilt+.04*sin(PI*lift),-.39*tilt+.036*pressure)
 gear.position+=.38*Vector3(.067*tilt,.036*tilt,.103*tilt+.021*pressure)
 # The ornament keeps its true size, entering with the hand. The two
 # wrist accents have a relaxed interval where the fingers change pose.
 var arc=Vector3(-.39,-.89,.23).lerp(Vector3(-.015,.008,-.138),lift)
 arc+=Vector3(-.162,.018,-.19)*sin(PI*lift)
 var pos=SOCKET+arc.lerp(Vector3(0,0,-.029),meet)+Vector3.BACK*.0145*twist
 var axis=Basis.from_euler(Vector3(-.61,.39,-.21)*(1.-align))
 veil.visible=t>.21
 veil.transform=Transform3D(axis*Basis(Vector3.BACK,1.43*(twist-2.)),pos)
 var target=SUPPORT.lerp(pos+axis*HOLD,reach)
 target+=Vector3(-.09,-.146,.035)*(pulse(t,.035,.126,.21)+pulse(t,.742,.834,.946))
 var roll=.48*(turn1-smoothstep(.59,.626,t)+turn2-smoothstep(.71,.79,t))
 var opening=pulse(t,.04,.113,.2)+pulse(t,.58,.61,.64)+pulse(t,.71,.79,.927)
 grip(gear,target,Basis.IDENTITY.slerp(axis,reach)*Basis(Vector3.BACK,roll),opening,tilt)

func pose(gear:Node3D,dt:float,reloading:bool,kick:float,draw:float,phase:float,transition:float,enabled:bool):
 elapsed=minf(RELOAD_SECONDS,elapsed+dt) if reloading else 0.
 var settle=sin(PI*smoothstep(0.,1.,draw))
 gear.position+=.38*Vector3(.026*settle,.016,-.117)
 gear.rotation+=Vector3(.032*settle,.05*settle,.019*sin(phase*.5)+.028*kick)
 var cell=gear.get_node("Cell")
 var spent=gear.get_node_or_null("Spent")
 if not spent:
  spent=cell.duplicate()
  spent.name="Spent"
  gear.add_child(spent)
  spent.set_instance_shader_parameter("first_person",cell.get_instance_shader_parameter("first_person"))
 spent.hide()
 cell.show()
 cell.transform=Transform3D.IDENTITY
 var veil=gear.get_node("Veil")
 veil.visible=enabled
 veil.transform=Transform3D(Basis.IDENTITY,SOCKET)
 var t=elapsed/RELOAD_SECONDS
 var surge=0.
 if reloading:surge=reload_pose(gear,cell,spent,t)
 elif transition>0.:veil_pose(gear,1.-transition if enabled else transition)
 else:grip(gear,SUPPORT,Basis.IDENTITY,0.,0.)
 var crest=gear.get_node("Crest")
 var cap=gear.get_node("Cap")
 crest.position.z=.052*kick+.054*surge+.023*settle
 cap.position.z=-.21+crest.position.z
 cap.rotation.y=.07*kick+.18*surge
