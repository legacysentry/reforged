"""Blender -b --factory-startup -P arena/buildings.py from the project root."""
from pathlib import Path
exec(Path("forge.py").read_text().split('if "watcher"')[0])
fine=True
brass='a65b2aM'; silver='a9c5d6M'; onyx='22263cM'; enamel='365978M'
def emit(name):
 global faces,cols,verts,mats
 mesh(name)
 faces=[];cols=[];verts=[];mats={}
def trim(h,w,c=gold,t=.013,x=0):
 ring(x,0,h,[(-t,w*.95),(-t*.65,w),(t*.65,w),(t,w*.95)],c,28,.002)
def pol(a,d,h):
 return (sin(a)*d,-cos(a)*d,h)
def gem(x,y,h,w,c=cyan):
 ring(x,y,h,[(-1.63*w,.002),(-.39*w,w),(.31*w,w),(1.6*w,.002)],c,7,0)
def arc(x,z,radius,thick,c,lo=0,hi=tau):
 for i in range(6):
  pts=[(x+radius*sin(a),0,z+radius*cos(a)) for a in [lo+(hi-lo)*(6*i+j)/36 for j in range(7)]]
  tube(pts,[thick]*7,c,8,0)
def feet(radius,count):
 for i in range(count):
  a=tau*(i+.5)/count
  tube([pol(a,d*radius,h) for d,h in [(1,.01),(.94,.13),(.67,.26),(.64,.36)]],[.085,.08,.058,.031],brass,9)
  gem(*pol(a,radius,.14),.034)
  rod(pol(a,radius*1.12,.025),pol(a,radius*.79,.28),.024,gold)
# The wall-mounted iris. Local up points out of the surface.
ring(0,0,0,[(-.105,.097),(-.076,.125),(-.036,.123),(.005,.102),(.041,.105),(.066,.065)],iron,28,.003)
for h,w,c,t in [(-.073,.126,brass,.012),(-.026,.117,gold,.009),(-.008,.105,cyan,.005),(.026,.111,brass,.012),(.053,.091,gold,.007),(.066,.069,onyx,.009)]:
 trim(h,w,c,t)
for i in range(8):
 a=tau*i/8
 tube([pol(a,d,h) for d,h in [(.126,-.08),(.127,-.043),(.113,.023),(.086,.045)]],[.02,.022,.012,.006],gold,7)
 gem(*pol(a+pi/8,.109,.024),.008)
emit('Socket')
ring(0,0,0,[(.061,.057),(.079,.058),(.094,.034),(.099,.009)],cyan,14,0)
emit('Iris')
save('arena/building_iris')
# Restoration well: cloisonné vessel, cross on both faces, paired ampoules.
ring(0,0,0,[(-.045,.381),(.06,.434),(.13,.402),(.22,.31),(.31,.345),(.64,.353),(.75,.402),(.83,.378),(.89,.253),(.91,.238)],onyx,32,.01)
for h,w,c,t in [(.065,.44,brass,.037),(.145,.398,gold,.018),(.223,.337,cyan,.014),(.279,.36,brass,.032),(.332,.361,gold,.012),(.629,.364,gold,.015),(.683,.387,brass,.026),(.737,.41,cyan,.018),(.812,.418,gold,.032),(.868,.336,brass,.025),(.907,.27,gold,.017)]:
 trim(h,w,c,t)
feet(.422,6)
for i in range(8):
 a=tau*(i+.5)/8
 tube([pol(a,d,h) for d,h in [(.305,.17),(.381,.339),(.393,.57),(.431,.812),(.301,.9)]],[.034,.046,.039,.036,.012],brass,8)
 rod(pol(a,.424,.80),pol(a,.495,.998),.041,gold,.025)
 gem(*pol(a,.406,.56),.029)
for s in [-1,1]:
 y=s*.373
 tube([(0,s*.305,.485),(0,y,.485),(0,y+s*.017,.485)],[.201,.19,.172],gold,12,0)
 tube([(0,y+s*.015,.485),(0,y+s*.028,.485)],[.164,.162],enamel,12,0)
 for dx,dz in [(.124,0),(0,.124)]:
  tube([(-dx,y+s*.031,.485-dz),(dx,y+s*.031,.485+dz)],[.054,.054],cyan,4,0,1,pi/4)
emit("Well")
for s in [-1,1]:
 x=s*.48
 ring(x,0,0,[(.16,.071),(.24,.131),(.63,.128),(.735,.074),(.82,.078)],iron,16)
 ring(x,0,0,[(.317,.133),(.583,.133)],cyan,16,.003)
 for h,w,c in [(.238,.14,brass),(.294,.142,gold),(.605,.142,gold),(.667,.126,brass),(.786,.089,gold)]:
  trim(h,w,c,.027,x)
 for i in range(6):
  a=tau*i/6
  rod((x+.134*cos(a),.134*sin(a),.314),(x+.134*cos(a),.134*sin(a),.59),.014,brass,1)
emit("Ampoules")
gem(0,0,.977,.083)
emit("Drop")
for i in range(6):
 a=tau*i/6
 tube([pol(a,d,h) for d,h in [(.238,.865),(.271,1.012),(.189,1.16),(.167,1.309)]],[.05,.043,.039,.002],gold,9)
 gem(*pol(a,.25,1.087),.033)
trim(1.014,.236,iron,.021)
emit("Chalice")
for s in [-1,1]:
 for j in range(4):
  tube([(s*.27,.045,.838),(s*(.383+j*.047),.045,.952),(s*(.466+j*.052),.08,1.274-j*.081)],[.045,.063,.002],silver if j%2 else gold,8)
emit("Pinions")
save("arena/building_well")
# Oracle. Four-footed observatory and a suspended sidereal wheel.
ring(0,0,0,[(-.035,.304),(.077,.371),(.145,.323),(.274,.215),(.36,.249),(.63,.232),(.74,.298),(.827,.233),(.955,.101),(1.25,.098),(1.338,.208),(1.42,.127)],iron,24,.007)
feet(.345,4)
for h,w,c,t in [(.082,.374,brass,.031),(.137,.343,gold,.013),(.314,.258,brass,.032),(.378,.246,cyan,.017),(.62,.251,gold,.019),(.736,.305,brass,.026),(.805,.272,cyan,.017),(.858,.213,gold,.031),(.976,.135,brass,.028),(1.23,.14,gold,.031),(1.33,.217,brass,.032)]:
 trim(h,w,c,t)
for i in range(6):
 a=tau*i/6
 tube([pol(a,d,h) for d,h in [(.191,.341),(.288,.526),(.282,.796),(.12,1.01),(.124,1.243),(.197,1.358)]],[.031,.055,.042,.019,.016,.029],gold,8)
 gem(*pol(a+pi/6,.245,.521),.047)
emit("Mast")
for i in range(3):
 for s in [-1,1]:
  a=tau*i/6+(0 if s==1 else pi)
  tube([pol(a,.267,.191),pol(a,.344,.409),pol(a,.32,.622),pol(a,.376,.9)],[.078,.097,.063,.005],enamel,8)
  gem(*pol(a,.421,.412),.04)
 emit("Rune"+str(i))
arc(0,1.569,.263,.022,gold)
arc(0,1.569,.194,.013,brass)
gem(0,0,1.569,.104)
for s in [-1,1]:
 tube([(s*.15,0,1.52),(s*.356,0,1.49),(s*.565,0,1.548),(s*.69,0,1.723)],[.06,.062,.043,.001],gold,10)
 for j in range(4):
  x=.285+j*.094
  tube([(s*x,0,1.526),(s*(x+.035),0,1.575),(s*(x+.095),0,1.764-j*.037)],[.038,.052,.001],silver,8)
  gem(s*x,-.048,1.529,.024)
for i in range(12):
 a=tau*i/12
 gem(.268*sin(a),0,1.569+.268*cos(a),.024)
emit("Orrery")
save("arena/building_oracle")
