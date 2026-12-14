"""Blender -b --factory-startup -P arena/ranger.py from the project directory.
Build two original, skinned third-person sentinels. Forward is Blender -Y.
"""
from pathlib import Path
src=Path("hero_asset.py").read_text().split("# Leather-gloved")[0]
# Reuse the same engraved prop, without the first person arms.
exec(src.split("# Aether body")[0])
prop=src[src.index("# Aether body"):]
cloth='dededeT'
glow='ffffffE'
black='35343a'
rubber='14181d'
shell='484950M'
edge='75695dM'
iron='494749M'

def housing(x,y,z,w,d,h,color,top=1.,cut=.24):
 # Bevelled, clipped corners. Dimensions are full extents.
 start=len(verts)
 lip=min(.009,min(w,d,h)*.18)
 for j,(height,scale) in enumerate([(0,.9),(lip,1),(h-lip,top),(h,.9*top)]):
  a=w*.5*scale
  b=d*.5*scale
  c=min(a,b)*cut
  for i,(dx,dy) in enumerate([(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),
                              (a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]):
   verts.append(V((x+dx,y+dy,z+height-h*.5)))
   if j:
    m=start+j*8+i
    n=start+j*8+(i+1)%8
    face([m-8,n-8,n,m],color,[0,.64,1,1.42][j])
 face(list(range(start,start+8))[::-1],color,.6)
 face(list(range(start+24,start+32)),color,1.08)
 groups.setdefault(bone,[]).extend(range(start,start+32))

def generate(red):
 global bone,fine
 reset()
 r.seed(458+red)
 bones={}
 armor='693437M' if red else '3b516cM'
 markings={}
 def panel(start,rect,project):
  # Atlas rectangles come from the supplied 1536x1024 turnaround.
  x0,y0,x1,y1=rect
  for i in range(start,len(verts)):
   a,b=project(verts[i])
   px=x0+(x1-x0)*max(0,min(1,a))
   py=y0+(y1-y0)*max(0,min(1,b))
   markings[i]=(px/1536,1-py/1024)
 def bolt(x,y,z,w=.006):
  rock(x,y,z-w,w,2*w,edge,7,.01)
 def joint(name,p,parent=''):
  global bone
  bone=name
  bones[name]=(p,parent)
 def band(a,b,r,c,t,w=.08):
  rod(V(a).lerp(V(b),t),V(a).lerp(V(b),t+w),r,c,.99,12)
 def seam(points,w,c):
  tube(points,[w]*len(points),c,8,0)
 def port(p,q,w):
  # Locking ring, gasket and central cap.
  for t,radius,col in [(1,w,shell),(.48,w*.81,edge),(.16,w*.64,rubber)]:
   rod(V(q).lerp(V(p),t),V(q).lerp(V(p),t-.4),radius,col,1,14)
 joint("hips",(0,0,.89))
 ring(0,0,0,[(.77,.16),(.9,.202),(.99,.165)],black,16,.01,.77)
 ring(0,0,.89,[(0,.209),(.092,.205)],rubber,16,.01,.8)
 housing(0,-.17,.933,.12,.042,.071,edge)
 housing(0,-.194,.933,.083,.012,.046,shell)
 for s in (-1,1):
  for j in range(3):
   angle=(j+.55)*.49
   housing(s*.195*sin(angle),.155*cos(angle),.926,.078,.073,.116,black)
   housing(s*.195*sin(angle),.155*cos(angle)+.035,.95,.073,.022,.051,shell)
   bolt(s*.195*sin(angle),.155*cos(angle)+.048,.935)
  for j in range(3):
   x=s*(.096+j*.052)
   y=-.157+.045*j
   housing(x,y,.904,.066,.059,.131,black)
   housing(x,y-.027,.936,.067,.027,.055,shell)
   housing(x,y-.044,.923,.022,.009,.025,edge)
 joint("spine",(0,0,1.02),"hips")
 ring(0,0,0,[(.932,.161),(1.06,.165),(1.315,.264),(1.426,.245),(1.482,.121)],black,22,.012,.76)
 for j in range(4):
  w=.174+j*.018
  ring(0,0,1.+j*.064,[(-.037,w),(-.012,w+.015),(.055,w+.006)],shell,18,.01,.78)
 start=len(verts)
 housing(0,-.145,1.31,.375,.138,.258,shell,1.13,.68)
 panel(start,(1161,615,1236,658) if red else (1162,113,1237,157),
       lambda v:(.5+v.x*2.35,(1.44-v.z)*3.84))
 for s in (-1,1):
  seam([(s*.143,.12,1.39),(s*.186,0,1.468),(s*.156,-.177,1.415),
        (s*.112,-.222,1.24),(s*.13,-.126,1.08)],.027,rubber)
  housing(s*.144,-.219,1.354,.062,.032,.078,edge)
  housing(s*.144,-.237,1.354,.041,.013,.048,black)
  for j in range(3):
   housing(s*(.19-j*.012),-.062,1.115+j*.043,.054,.123,.032,shell)
 # The dorsal unit has a raised central hatch and two recessed side latches.
 housing(0,.188,1.281,.351,.156,.356,black,.94,.46)
 start=len(verts)
 housing(0,.248,1.286,.314,.108,.303,shell,.94,.5)
 panel(start,(690,561,740,639) if red else (688,82,741,153),
       lambda v:(.5+v.x*3.18,(1.436-v.z)*3.29))
 housing(0,.304,1.278,.156,.036,.159,rubber)
 for i in (-1,0,1):
  housing(i*.042,.327,1.27,.012,.014,.101,glow)
 for s in (-1,1):
  x=s*.127
  housing(x,.302,1.282,.077,.068,.226,iron,.91,.56)
  housing(x,.335,1.285,.047,.015,.112,black)
  for z in [1.209,1.359]:bolt(x,.336,z)
  housing(s*.151,.202,1.399,.076,.133,.107,armor,.81)
  for j in range(3):housing(s*.187,.211,1.366+j*.028,.014,.078,.009,rubber)
  # Crossed retention straps.
  seam([(s*.173,-.154,1.415),(s*.058,-.239,1.305),(-s*.158,-.167,1.153)],.024,black)
  for j in range(3):bolt(s*(.087+j*.023),-.243+j*.017,1.33+j*.023)
 rod((-.108,.274,1.405),(.108,.274,1.405),.061,shell,1,16)
 for x in [-.087,.087]:
  rod((x-.009,.274,1.405),(x+.009,.274,1.405),.065,edge,1,14)
 housing(.137,.177,1.458,.089,.092,.184,black)
 for j in range(4):housing(.137,.223,1.45+j*.019,.066,.015,.009,edge)
 rod((.137,.177,1.535),(.137,.177,1.709),.008,shell,.69)
 # Layered scarf folds slope towards the chin.
 for j in range(4):
  start=len(verts)
  ring(0,-.021,1.414+j*.033,[(0,.176),(.019,.202-j*.009),(.049,.188-j*.007)],cloth,28,.045,.93)
  for v in verts[start:]:v.z+=v.y*.21+v.x*(.12 if j%2 else -.09)
 joint("veil",(0,.14,.95),"hips")
 for side in (-1,1):
  start=len(verts)
  for j in range(6):
   for i in range(17):
    t=i/16
    drop=.062 if red else .048
    z=.92-drop*j+(.10*abs(t-.42)+.026*sin(i*2.7) if j==5 else 0)
    verts.append(V(((t-.5)*.216-.005*j,side*(.161+.009*j+.011*cos(i*1.25)),z)))
    m=len(verts)-1
    if i and j:face([m-18,m-17,m,m-1],cloth,.55+.26*cos(i*1.25))
  groups.setdefault(bone,[]).extend(range(start,len(verts)))
 joint("helm",(0,0,1.503),"spine")
 # Low dome over a recessed face seal and sculpted lower face plate.
 ring(0,-.022,1.5,[(0,.073),(.046,.108),(.132,.12),(.168,.116),
      (.207,.098),(.235,.066),(.247,.018)],shell,28,.002,1.17)
 ring(0,-.071,1.526,[(0,.076),(.072,.103),(.14,.109),(.161,.091)],rubber,24,.002,1.11)
 def visor(t,z,depth):
  return (.114*sin(t),-.049-depth*cos(t),z+.025*abs(t)**1.4)
 for z,w,col,depth in [(1.638,.014,rubber,.145),(1.631,.005,glow,.159),
                       (1.66,.012,armor,.151),(1.614,.008,edge,.152)]:
  seam([visor(t*.135,z,depth) for t in range(-9,10)],w,col)
 for s in (-1,1):
  # Separate cheek plates and concentric comms couplers.
  seam([(s*.092,-.088,1.587),(s*.074,-.143,1.549),(s*.041,-.174,1.535)],.019,shell)
  port((s*.092,-.026,1.628),(s*.122,-.026,1.628),.041)
  seam([(s*.105,-.061,1.651),(s*.077,-.087,1.703),(s*.043,-.043,1.741),
        (s*.042,.028,1.734),(s*.065,.078,1.695)],.006,edge)
  seam([(s*.11,-.023,1.642),(s*.105,.044,1.658),(s*.055,.102,1.647)],.011,armor)
  for j in range(3):
   bolt(s*(.081-j*.018),-.143-j*.012,1.59-j*.009,.004)
 housing(0,-.155,1.565,.107,.079,.094,shell,1.29,.8)
 for j in range(3):housing(0,-.195,1.553+j*.012,.047+j*.006,.006,.005,rubber)
 housing(0,.097,1.61,.12,.038,.057,black,.84)
 joint("aim",(0,0,1.408),"spine")
 for s in [-1,1]:
  start=V((s*.248,0,1.393))
  elbow=V((s*.318,-.148,1.116) if s<0 else (s*.212,-.246,1.166))
  hand=V((-.121,-.305,1.325) if s<0 else (-.059,-.515,1.382))
  joint("upper"+str(s),start,"aim")
  rod(start,elbow,.103,black,.8,14)
  for k in range(3):
   band(start,elbow,.097-k*.005,armor if k!=1 else cloth,.4+.14*k,.153)
  x=s*.264
  # Curved shoulder cap. Map the original insignia onto the lateral faces.
  ring(x,-.034,1.27,[(0,.108),(.061,.119),(.122,.108)],black,18,.006,1.06)
  start=len(verts)
  ring(x,-.034,1.292,[(0,.133),(.03,.138),(.109,.13),(.16,.109),
       (.194,.073),(.21,.024)],armor,28,.005,1.05)
  for v in verts[start:]:
   v.z-=(v.x-x)*s*.19
   if v.z<1.34:v.z+=.029*abs((v.y+.034)/.14)
  # UV patch from the side views, centred over the painted eagle.
  for i in range(start,len(verts)):
   v=verts[i]
   if (v.x-x)*s>.045:
    px=(343 if red else 344)+(v.y+.034)*175
    py=(589 if red else 102)-(v.z-1.383)*223
    markings[i]=(px/1536,1-py/1024)
  def cap(t,z,radius):
   return (x+s*radius*cos(t),-.034+radius*1.05*sin(t),z-.19*radius*cos(t)+.028*abs(sin(t)))
  seam([cap(i*pi/16,1.302,.137) for i in range(-16,17)],.006,edge)
  for i in range(-3,4):bolt(*cap(i*.44,1.326,.139),.005)
  for t in [-1.12,1.12]:
   seam([cap(t,1.31,.138),cap(t,1.39,.128),cap(t,1.428,.10),cap(t,1.473,.033)],.005,edge)
  joint("lower"+str(s),elbow,"upper"+str(s))
  tube([elbow,elbow.lerp(hand,.36),hand],[.078,.081,.052],black,12,.017)
  start=len(verts)
  tube([elbow.lerp(hand,t) for t in [.14,.27,.68,.78]],[.082,.091,.069,.061],shell,10,.01)
  axis=(hand-elbow).normalized()
  across=axis.cross(V((0,0,1))).normalized()
  panel(start,(1093,655,1115,691) if red else (1107,166,1126,200),
        lambda v:(.5+(v-elbow).dot(across)*5,((v-elbow).dot(axis)/(hand-elbow).length-.14)/.64))
  for t,w in [(.15,.089),(.71,.073),(.82,.065)]:band(elbow,hand,w,edge if t==.71 else rubber,t,.044)
  for j in (-1,1):
   seam([elbow.lerp(hand,t)+V((j*.031,-.032,d)) for t,d in [(.23,.073),(.41,.069),(.72,.049)]],.008,armor)
  rock(hand.x,hand.y,hand.z-.056,.067,.129,black,12,.054)
  for j in range(4):
   knuckle=hand+V((.053*s,.034-.021*j,.017))
   rock(*knuckle,.014,.025,shell,7,.01)
  for i in range(4):
   pos=hand+V((-.031,.043-i*.026,.006) if s>0 else (.025,-.03,.04-.024*i))
   rod(pos,pos+V((-.079,0,.058) if s>0 else (.041,.038,.002)),.017,black,.9)
  joint("thigh"+str(s),(s*.113,0,.89),"hips")
  x=s*.113
  ring(x,0,.486,[(0,.079),(.068,.093),(.29,.101),(.41,.097)],black,16)
  for z in [.592,.732]:
   ring(x,0,z,[(0,.108),(.033,.107)],rubber,14,.01)
  housing(x+s*.082,-.024,.706,.087,.134,.192,black,.96)
  housing(x+s*.122,-.024,.747,.03,.146,.069,shell)
  housing(x+s*.141,-.024,.722,.014,.033,.068,edge)
  start=len(verts)
  housing(x,-.079,.685,.137,.071,.188,shell,1.14,.58)
  panel(start,(1166,709,1191,771) if red else (1160,209,1185,267),
        lambda v:(.5+(v.x-x)*6,(.779-v.z)*5.32))
  for v in [-1,1]:
   seam([(x+v*.046,-.112,.616),(x+v*.051,-.114,.698),(x+v*.058,-.113,.756)],.006,edge)
   bolt(x+v*.043,-.117,.737)
  joint("shin"+str(s),(x,0,.49),"thigh"+str(s))
  ring(x,0,.09,[(0,.072),(.095,.076),(.247,.094),(.407,.079)],black,16,.02)
  port((x+s*.067,0,.482),(x+s*.101,0,.482),.049)
  port((x+s*.061,0,.13),(x+s*.092,0,.13),.04)
  # Tapered polygonal shin guards and floating, hinged kneecaps.
  start=len(verts)
  ring(x,-.008,.124,[(0,.081),(.059,.073),(.183,.099),(.238,.106),(.284,.083)],shell,10,.006,1.15)
  panel(start,(1127,833,1158,918) if red else (1131,329,1162,405),
        lambda v:(.5+(v.x-x)*4.5,(.408-v.z)*3.52))
  ring(x,-.076,.392,[(0,.045),(.049,.085),(.122,.092),(.159,.066)],shell,8,.004,.88)
  housing(x,-.144,.479,.098,.029,.11,armor,1.22,.68)
  for v in [-1,1]:
   seam([(x+v*.021,-.088,.155),(x+v*.054,-.109,.319),
         (x+v*.054,-.113,.369),(x+v*.022,-.102,.404)],.007,edge)
   bolt(x+v*.052,-.119,.354)
   bolt(x+v*.04,-.16,.511,.004)
  housing(x,-.116,.342,.065,.037,.111,armor,.79,.64)
  for z,w in [(.151,.082),(.38,.103)]:ring(x,0,z,[(0,w),(.014,w)],edge,12,.01,1.14)
  joint("foot"+str(s),(x,0,.09),"shin"+str(s))
  housing(x,-.047,.031,.177,.307,.056,rubber,.98,.45)
  housing(x,-.043,.078,.172,.291,.081,black,.84,.54)
  ring(x,-.138,.046,[(0,.084),(.035,.081),(.068,.056)],shell,14,.01,.84)
  for j in range(5):housing(x,-.169+.055*j,.024,.18,.029,.036,black)
  for v in [-1,1]:
   seam([(x+v*.056,-.173,.094),(x+v*.076,-.073,.111),(x+v*.068,.018,.128)],.006,edge)
  for j in range(3):
   housing(x,-.089+.041*j,.116+.009*j,.157,.025,.02,edge if j==1 else rubber)
 joint("sentinel",(-.10,-.18,1.432),"aim")
 begin=len(verts)
 fine=False
 exec(prop,globals())
 for i in range(begin,len(verts)):
  x,y,z=verts[i]
  verts[i]=V((-.10-.94*x,-.015-y*.96,1.432+z*.94))
 joint("flash",(-.10,-.92,1.432),"sentinel")
 for j in range(8):
  a=j*tau/8
  tube([(-.10,-.912,1.432),(-.10+.037*cos(a),-.976,1.432+.037*sin(a)),(-.10+.13*cos(a),-1.10-u(0,.15),1.432+.13*sin(a))],[.016,.031,.001],"ffe990F",6,.01)
 fine=True
 # Fit the plates and bind pivots together. Keep the handheld prop rigid.
 def fit(name,p):
  x,y,z=p
  if name in ('hips','veil'):return V((x*.84,y*.84,z))
  if name.startswith(('foot','shin','thigh')):return V(p)
  if name=='helm':return V((x*.837,y*.86,z-.113))
  if name in ('sentinel','flash'):return V((-.10+(x+.10)*.78,-.18+(y+.18)*.78,1.336+(z-1.432)*.78))
  return V((x*.81,y if name.startswith(('upper','lower')) else y*.79,.89+(z-.89)*.815))
 for name,ids in groups.items():
  for i in ids:verts[i]=fit(name,verts[i])
 for name,(pt,parent) in bones.items():bones[name]=(fit(name,pt),parent)
 ob=mesh('Ranger')
 # Bind-space wear on UV, local atlas patches on UV2. Blender initializes
 # new layers from the active UVs, so clear all unpainted corners explicitly.
 grain=ob.data.uv_layers.new(name='Wear')
 pts=np.asarray(verts)
 coords=np.column_stack((pts[:,0]+.68*pts[:,1],pts[:,2]-.51*pts[:,1]))
 indices=np.empty(len(grain.data),dtype=np.int32)
 ob.data.loops.foreach_get('vertex_index',indices)
 grain.data.foreach_set('uv',coords[indices].astype('f').ravel())
 uv=ob.data.uv_layers.new(name='SuitAtlas')
 uv.data.foreach_set('uv',np.zeros(2*len(uv.data),dtype='f'))
 for poly in ob.data.polygons:
  if all(i in markings for i in poly.vertices):
   for j in poly.loop_indices:
    uv.data[j].uv=markings[ob.data.loops[j].vertex_index]
 b.ops.object.armature_add(enter_editmode=True)
 arm=b.context.object
 ed=arm.data.edit_bones
 ed.remove(ed[0])
 for name,(pt,parent) in bones.items():
  g=ed.new(name);g.head=pt;g.tail=V(pt)+V((0,0,.11))
  if parent:g.parent=ed[parent]
 b.ops.object.mode_set(mode='OBJECT')
 ob.modifiers.new('rig','ARMATURE').object=arm
 ob.parent=arm
 save('arena/ranger_'+('red' if red else 'blue'))
for red in [True,False]: generate(red)
