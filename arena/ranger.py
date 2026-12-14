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
black='191926'
silver='9cabbcM'
brass='cc9553M'
def generate(red):
 global bone,fine
 reset()
 r.seed(458+red)
 bones={}
 armor='592937M' if red else '354966M'
 def joint(name,p,parent=''):
  global bone
  bone=name
  bones[name]=(p,parent)
 def band(a,b,r,c,t,w=.08):
  rod(V(a).lerp(V(b),t),V(a).lerp(V(b),t+w),r,c,.99,12)
 def gem(x,y,z,w,c=glow):
  ring(x,y,z,[(-1.6*w,.001),(-.12*w,w),(.21*w,w),(1.6*w,.001)],c,5,.01,.58)
 def polar(s,t,h,w):
  return (s*sin(t)*w,-cos(t)*w*.73,h)
 joint("hips",(0,0,.89))
 ring(0,0,0,[(.79,.179),(.9,.197),(.996,.165)],black,16,.01,.77)
 for j in range(12):
  t=j*tau/12
  for h,rad,col in [(.87,.194,bronze),(.91,.194,leather),(.951,.184,gold)]:
   tube([polar(1,t+k*.17,h,rad) for k in range(4)],[.028]*4,col,6,.01)
 gem(0,-.17,.92,.043,brass)
 joint("spine",(0,0,1.02),"hips")
 ring(0,0,0,[(.932,.161),(1.06,.165),(1.315,.264),(1.426,.245),(1.482,.121)],armor,22,.012,.76)
 for j in range(4):
  h=1.+j*.068
  w=.174+j*.018
  ring(0,0,h,[(-.037,w),(-.015,w+.012),(.007,w+.015),(.064,w+.006)],ink if j%2 else steel,18,.02,.78)
  ring(0,0,h,[(-.018,w+.016),(-.006,w+.018)],bronze,18,.01,.78)
 for s in [-1,1]:
  for j in range(3):
   h=1.19+j*.072
   tube([(0,-.174,h),(s*.121,-.15,h+.039),(s*.22,-.087,h+.091)],[.027,.049,.026],brass if j==2 else armor,8,.01)
  # Mantle, side satchels and trailing cloth.
  tube([(s*.182,.05,1.435),(s*.135,.198,1.26),(s*.08,.181,1.075)],[.075,.062,.032],cloth,10,.012,.6)
  ring(s*.191,.051,.77,[(0,.054),(.054,.078),(.126,.071),(.174,.064)],leather,8,.015,1.1)
  ring(s*.191,.051,.864,[(0,.079),(.022,.079)],brass,8,.02,1.1)
 gem(0,-.197,1.306,.046)
 ring(0,0,1.434,[(0,.14),(.032,.19),(.084,.153),(.119,.165)],cloth,22,.015,.90)
 for z in [1.459,1.516]:
  ring(0,0,z,[(0,.18),(.008,.181)],brass,16,.01,.88)
 joint("veil",(0,.14,.95),"hips")
 for s in [-1,1]:
  tube([(s*.084,.115,.94),(s*.092,.163,.78),(s*.101,.21,.56),(s*.12,.24,.47 if red else .546)],[.096,.114,.092,.017],cloth,10,.01,.35)
  rod((s*.173,.18,.78),(s*.176,.25,.5),.011,gold)
 joint("helm",(0,0,1.503),"spine")
 ring(0,-.04,1.5,[(0,.078),(.052,.126),(.143,.146),(.235,.129),(.284,.073),(.296,.008)],armor,20,.02,1.06)
 ring(0,-.069,1.5,[(.02,.051),(.081,.109),(.147,.135),(.182,.117)],ink,16,.012,1.18)
 for s in [-1,1]:
  tube([(s*.016,-.228,1.626),(s*.061,-.212,1.638),(s*.11,-.179,1.647)],[.009,.014,.006],glow,6,.01)
  tube([(0,-.213,1.655),(s*.076,-.182,1.681),(s*.13,-.116,1.698),(s*.134,-.026,1.714)],[.02,.028,.017,.007],gold)
  tube([(s*.14,-.048,1.65),(s*.118,-.142,1.565),(s*.054,-.168,1.502)],[.04,.031,.009],silver if not red else brass)
  for j in range(3):
   rod((s*(.026+.022*j),-.216+j*.009,1.603),(s*(.026+.017*j),-.184+j*.009,1.543),.008,bronze)
  if red:
   tube([(s*.102,-.043,1.704),(s*.184,-.024,1.73),(s*.213,-.021,1.81),(s*.185,-.04,1.892)],[.049,.042,.024,.002],bronze,11,.03)
  else:
   for j in range(3):
    tube([(s*.113,-.038,1.596+j*.032),(s*.155,.008,1.649+j*.035),(s*.17,.125,1.721+j*.059)],[.031,.034,.002],silver if j==1 else brass)
 tube([(0,-.226,1.58),(0,-.217,1.675),(0,-.15,1.769),(0,0,1.8),(0,.111,1.69)],[.006,.023,.024,.019,.005],brass)
 gem(0,-.195,1.707,.023)
 joint("aim",(0,0,1.408),"spine")
 for s in [-1,1]:
  start=V((s*.248,0,1.393))
  elbow=V((s*.318,-.148,1.116) if s<0 else (s*.212,-.246,1.166))
  hand=V((-.121,-.338,1.325) if s<0 else (-.046,-.609,1.382))
  joint("upper"+str(s),start,"aim")
  rod(start,elbow,.103,leather,.8,14)
  for k in range(3):
   band(start,elbow,.097-k*.005,armor if k!=1 else cloth,.4+.14*k,.153)
  for i in range(3):
   h=1.294+i*.059;w=.16-.015*i
   ring(s*.264,-.034,h,[(0,w-.016),(.029,w),(.084,w-.017),(.105,w-.057)],armor if i<2 else cloth,16,.012,1.08)
   ring(s*.264,-.034,h+.021,[(0,w),(.015,w+.002)],brass,16,.01,1.08)
  gem(s*.399,-.049,1.397,.034)
  joint("lower"+str(s),elbow,"upper"+str(s))
  tube([elbow,elbow.lerp(hand,.36),hand],[.082,.085,.052],steel,12,.017)
  for i in range(4):
   band(elbow,hand,.091-.007*i,brass if i in (0,3) else armor,.17+.18*i,.121)
  rock(hand.x,hand.y,hand.z-.061,.072,.135,leather,12,.054)
  for i in range(4):
   pos=hand+V((-.031,.043-i*.026,.006) if s>0 else (.025,-.03,.04-.024*i))
   rod(pos,pos+V((-.079,0,.058) if s>0 else (.041,.038,.002)),.017,leather,.9)
  joint("thigh"+str(s),(s*.113,0,.89),"hips")
  ring(s*.113,0,.486,[(0,.079),(.068,.102),(.29,.118),(.41,.104)],black,16)
  for i in range(3):
   h=.637+i*.063
   ring(s*.12,0,h,[(0,.117),(.024,.121),(.072,.11)],armor if i!=2 else cloth,14,.01)
   ring(s*.12,0,h,[(0,.119),(.011,.122)],bronze,14,.01)
  joint("shin"+str(s),(s*.113,0,.49),"thigh"+str(s))
  ring(s*.113,0,.09,[(0,.075),(.095,.076),(.309,.099),(.407,.091)],steel,16,.02)
  rock(s*.113,-.084,.398,.087,.179,armor,11,.024,.66)
  gem(s*.113,-.137,.488,.025,brass)
  rod((s*.113,-.076,.144),(s*.113,-.106,.394),.017,brass)
  for h,w in [(.15,.081),(.204,.083),(.376,.105)]:
   ring(s*.113,0,h,[(0,w),(.025,w)],bronze,16,.02)
  joint("foot"+str(s),(s*.113,0,.09),"shin"+str(s))
  ring(s*.113,-.049,0,[(.003,.086),(.03,.094),(.079,.091),(.128,.067)],ink,16,.023,1.66)
  ring(s*.113,-.113,.023,[(0,.09),(.033,.087),(.061,.067)],armor,16,.016)
  ring(s*.113,-.049,.024,[(0,.094),(.01,.095)],bronze,16,.023,1.66)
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
 ob=mesh('Ranger')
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
