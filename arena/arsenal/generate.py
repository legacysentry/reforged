"""Blender -b --factory-startup --python-exit-code 1 -P arena/arsenal/generate.py
Procedural first person relics. All silhouettes are ornamental fantasy props.
"""
from pathlib import Path
src=Path('hero_asset.py').read_text()
exec(src.split('# Aether body')[0])
hands=src[src.index('for side in [-1,1]:',src.index('# Leather-gloved')):src.index('mesh("Sentinel")')]
# menu id: body, lining, filigree, gem, length, breadth, frame, ornament
designs={
 28:('823123','48211d','dd8540','ff4314',1.09,.076,'horn','dragon'),
 15:('245791','231f39','ccd3ff','68cfff',.87,.083,'spire','tower'),
 14:('757342','452e23','f5bc64','dddd42',.97,.077,'arch','ram'),
 18:('462265','1e1433','d8a4ff','ec60ff',1.32,.08,'lens','moon'),
 19:('327266','26343a','81aaac','4aff98',.76,.062,'half','ivy'),
 30:('79452f','422233','f9bf51','ff9214',.81,.095,'crest','bird'),
 8:('315222','19352c','c2cf9a','a4ff4e',.94,.085,'leaf','willow'),
 27:('9c2343','37142e','f4bca7','ff246c',1.04,.07,'star','thorn'),
 3:('3e5a89','1d2645','afffff','92eaff',1.21,.059,'ice','shard'),
 20:('75422a','252639','ffce66','ffa226',1.14,.097,'fort','sun'),
 16:('25574e','273049','9dd9cb','54ffe9',.61,.053,'half','ram'),
 17:('414870','272037','feb267','ff7422',.54,.059,'crest','tower'),
 26:('a36627','47212c','ffdb7f','ffe84e',.68,.072,'horn','bird'),
 1:('652d52','2f203c','dca9e9','e347e4',.56,.058,'star','thorn'),
 10:('343f67','1f1834','f7a94b','ff5361',.58,.056,'leaf','ivy'),
 11:('476dbd','1f2949','ded7ff','69aaff',.64,.053,'spire','shard'),
}
def crystal(pt,w,h,c,tilt=0):
 x,y,z=pt
 tube([(x-tilt,y,z-h),(x,y,z-h*.15),(x+tilt*.3,y,z+h*.26),(x+tilt,y,z+h)],[.0007,w,w*.86,.0007],c,6,.02,.68)
def curve(points,w,c):
 tube(points,[w]*len(points),c,7,.01)
def relic(i):
 global rune,gold,azure,ink
 base,shadow,trim,glow,L,W,style,motif=designs[i]
 short=i in [1,10,11,16,17,26]
 azure,ink,gold,rune=base+'M',shadow+'M',trim+'M',glow+'E'
 begin=.25 if short else .154
 d=.392 if short else .447
 e=.31 if short else .25
 def point(a,y,w):return (w*cos(a),y,w*sin(a))
 along(0,0,[(begin,W*.88),(begin+.02,W),(e+.04,W*.99),(.42,W*.97),(L-.07,W*.77),(L-.03,W*.86),(L,W*.76)],ink,10,1.04)
 along(0,0,[(begin+.022,W*.91),(begin+.056,W*1.03),(.419,W*1.01),(.444,W*.85)],azure,10)
 for y,m in [(begin+.022,1.06),(.325,1.064),(.426,1.04),(L-.056,.90),(L-.017,.91)]: bracelet(0,0,y,W*m,gold)
 for j in range(10):
  a=tau*j/10
  curve([point(a+k*.052,begin+.045+(.305-begin)*k/7,W*1.024) for k in range(8)],.0027,gold)
  tube([point(a,y,W*q) for y,q in [(.428,1.01),(.46,1.),(L-.086,.89),(L-.02,.85)]],[.003,.009,.006,.003],gold if j%2==0 else azure,6)
  curve([point(a+.12,y,W*q) for y,q in [(.434,.97),(.49,.95),(L-.058,.851)]],.003,rune)
  for y in [begin+.025,.326,.426]:
   rock(*point(a,y,W*1.065),.005,.006,bright,6,.01)
 # A gem clasp close to the camera.
 for w,z,c in [(.03,.003,gold),(.024,.009,ink),(.015,.014,rune)]:
  tube([(0,e-.048,W+z),(0,e,W+.006+z),(0,e+.048,W+z)],[.001,w,.001],c,5,.016,.32)
 for side in (-1,1):
  x=side*W
  for k in range(3 if short else 6):
   y=begin+.055+k*(.02 if short else .037)
   tube([(x*.54,y,.05),(x,y+.018,.025),(x*1.12,y+.03,-.014),(x*.95,y+.054,-.035)],[.003,.016,.014,.001],gold if (k%3==0) else azure)
  offset=.018 if short else .0
  if motif in ['bird','shard','dragon','thorn']:
   for j in range({'bird':5,'shard':3,'dragon':4,'thorn':3}[motif]):
    y=d+.018*j
    tip={'bird':.173,'dragon':.14,'shard':.13,'thorn':.101}[motif] -offset
    h={'bird':.126,'dragon':.207,'shard':.188,'thorn':.24}[motif]
    pts=[(x*.84,y-.041,.0),(x*1.14,y,.055),(side*tip*.81,y+.05,.073+.022*j),(side*(tip-.012*j),y+.08-.043*j,h-.033*j)]
    tube(pts,[.018,.024,.016,.0004],gold if j%2==0 else azure,7,.01,.46)
    curve([(q[0],q[1]-.009,q[2]) for q in pts[1:]],.0026,rune if j==0 else gold)
  if motif in ['ivy','willow','moon','ram']:
   for strand in range(2 if motif=='ram' else 1):
    pts=[]
    for j in range(28):
     a=j*.185
     rad=(.062-j*.00135)*(1-.16*strand)
     pts.append((side*(W+.041-rad*cos(a)),d+.076+.025*strand-j*.003,.063+rad*sin(a)))
    tube(pts,[.015-.00049*j for j in range(28)],gold,9,.01)
    crystal((side*(W+.041),d-.01,.063),.013,.028,rune)
   if motif in ['ivy','willow']:
    for j in range(5):
     y=d+.024*j
     tube([(x,y,0),(side*(.109+.011*j),y+.04,.066),(side*(.124+.013*j),y+.112,.14-.018*j)],[.002,.027,.001],azure,7,.01,.4)
     rod((x,y,.007),(side*(.126+.012*j),y+.112,.14-.018*j),.0035,gold)
  if motif in ['tower','sun']:
   for j in range(3):
    q=(.089+.025*j)*side
    ring(q,d+.036*j,.006,[(-.032,.024),(.078,.021),(.083,.03),(.091,.027),(.109,.019),(.127,.001)],bronze,10,.01)
    crystal((q,d+.036*j,.145),.015,.043,rune)
  if motif in ['moon','sun']:
   for j in range(3):
    q=x*(1+j*.35)
    along(q,-.031,[(.29+.031*j,.025),(.37,.043),(.56,.044),(L*.83,.029),(L,.009)],azure,12)
    bracelet(q,-.031,.368,.043,gold)
    bracelet(q,-.031,.447,.05,gold)
    crystal((q,.311+.024*j,-.025),.012,.03,rune)
 # Gem-lined apertures. All frames share the same screen-space center.
 R=(.047 if short else .076)
 if style=='lens':R=.094
 if short and style in ['half','crest','leaf']:R=.043
 cy=.16 if i!=10 else .112
 def shape(t,y,s):
  ca,sa=cos(t),sin(t)
  power={'spire':.57,'fort':.45,'crest':.63,'leaf':1.54,'ice':1.36}.get(style,1.)
  dx=math.copysign(abs(ca)**power,ca)
  dz=math.copysign(abs(sa)**power,sa)
  p=1+({'star':.17,'ice':.09,'arch':.05}.get(style,0))*cos(8*t)
  if style=='arch':dz+=.15*max(0,sa)**8
  if style=='horn':dx*=1.12
  if style=='leaf':dz*=1.22
  return (s*R*dx*p,y,cy+s*R*dz*p)
 start,span=(pi*.89,pi*1.22) if style in ['half','horn','crest'] else (0,tau)
 for offset,scale,w,c in [(0,1,.012,ink),(-.012,1.05,.0045,gold),(-.011,.86,.0025,rune),(.013,1,.004,gold)]:
  for seg in range(6):
   curve([shape(start+span*(seg*8+j)/48,d+offset,scale) for j in range(9)],w*(.74 if short else 1.),c)
 for s in [-1,1]:
  tube([(s*.035,d-.04,.036),(s*R*.72,d,.096),(s*R,d,cy)],[.023,.014,.005],gold)
  if style in ['horn','crest','half']:
   crystal((s*R,d,cy+.011),.009,.033 if style=='horn' else .019,rune,s*.005)
 if style in ['lens','ice','fort','arch']:
  for j in range(16):
   a=tau*j/16
   rod(shape(a,d-.013,.98),shape(a,d-.013,1.23 if j%4 else 1.4),.004,gold,.42)
  for j in range(8):crystal(shape(tau*j/8,d-.017,1.12),.005,.008,rune)
 if style=='lens':
  for k in range(2):
   for j in range(8):
    curve([shape(tau*(j*6+p)/48,d+.116+.02*k,1.06) for p in range(7)],.009,gold if k else azure)
  for j in range(8):
   a=tau*j/8
   rod(shape(a,d,.994),shape(a,d+.132,1.045),.009,azure,1)
def glove(short=False,dual=False):
 before=len(verts)
 exec(hands.replace('for side in [-1,1]:','for side in [1]:') if dual else hands,globals())
 if short and not dual:
  for i in range(before,len(verts)):
   x,y,z=verts[i]
   if x<0 and y>.365:
    verts[i]=V((x,y-(y-.365)*.70,z-.032))
orb_only="--orb-only" in __import__("sys").argv
for id in ([] if orb_only else designs):
 reset()
 r.seed(id*313)
 relic(id)
 glove(id in (1,11,16,17,26),id==10)
 if id==10:
  for i,p in enumerate(verts):verts[i]=p+V((.231,.043,0))
  count=len(verts)
  verts.extend([V((-x,y,z)) for x,y,z in verts[:count]])
  faces.extend([[count+i for i in reversed(f)] for f in faces[:]])
  cols.extend([(s,((.13,.77,1.,1.) if s=='E' else c)) for s,c in cols[:]])
 mesh('Relic')
 save('arena/arsenal/'+str(id))
reset()
gold="e4ac52M";ink="232238M";azure="28589bM"
def offset_prop():
 for i,v in enumerate(verts):verts[i]=v+V((-.052,.135,.065))
r.seed(1252)
glove(dual=True)
offset_prop()
mesh('Gauntlet')
verts=[];faces=[];cols=[];mats={}
# A bound spirit orb, surrounded by rune-capped ribs.
for j in range(9):
 a=tau*j/9
 pts=[(.094*sin(pi*k/14)*cos(a),.325+.094*sin(pi*k/14)*sin(a),-.064+.19*k/14) for k in range(15)]
 curve(pts,.007,gold)
 crystal(pts[7],.008,.014,cyan)
ring(0,.325,.031,[(.088*sin(j*pi/20),.088*cos(j*pi/20)) for j in range(-10,11)],azure,30,.02)
for z in [.003,.06]:
 ring(0,.325,z,[(-.007,.085),(-.004,.095),(.005,.095),(.009,.087)],cyan,32,.01)
crystal((0,.325,.156),.032,.052,cyan)
for j in range(10):
 a=tau*j/10
 tube([(x*cos(a),.325+x*sin(a),h) for x,h in [(.059,.08),(.077,.102),(.066,.121),(.04,.152)]],[.007,.013,.008,.001],gold,7)
 crystal((.089*cos(a),.325+.089*sin(a),.032),.008,.022,cyan)
ring(0,.325,.117,[(0,.043),(.016,.038),(.018,.04),(.022,.035)],gold,16,.01)
offset_prop()
mesh('Spark')
save('arena/arsenal/4')
if orb_only:__import__('sys').exit(0)
glove(dual=True)
# Crescent talisman with a translucent-looking core.
ring(.01,.33,-.073,[(-.085,.024),(-.063,.036),(.051,.035),(.064,.046),(.078,.021)],ink,12)
for side in [-1,1]:
 tube([(.01,.33,-.003),(.01+side*.082,.34,.026),(.01+side*.13,.387,.093)],[.036,.022,.002],gold,9)
for w,dy,c in [(.059,0,bright),(.036,-.02,ink),(.012,-.025,cyan)]:
 tube([(.01,.33+dy,.012),(.011,.379+dy,.081),(.01,.511+dy,.154),(.01,.705+dy,.21),(.01,.86+dy,.297)],[w*.73,w,w*.88,w*.6,.001],c,6,.01,.41)
crystal((.01,.291,.026),.019,.044,cyan)
for side in [-1,1]:
 curve([(.01+side*x,d,h) for x,d,h in [(.037,.323,.016),(.06,.375,.08),(.045,.509,.158),(.028,.705,.22),(.002,.856,.296)]],.004,gold)
 for j in range(4):
  y=.375+j*.055
  z=.072+j*.028
  tube([(.01,y-.027,z),(.01+side*.033,y-.018,z+.021),(.01+side*.032,y+.026,z+.033)],[.001,.005,.001],gold,6)
 crystal((.01+side*.063,.307,.045),.013,.028,cyan,side*.012)
ring(.01,.33,.007,[(-.021,.052),(.005,.068),(.016,.059),(.026,.05)],gold,16,.01)
offset_prop()
mesh('Crescent')
save('arena/arsenal/29')
