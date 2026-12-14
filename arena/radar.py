"""Generate the radar in Blender with -b --factory-startup -P arena/radar.py."""
from pathlib import Path
exec(Path("forge.py").read_text().split('if "watcher"')[0])

steel='60575aM'
cast='45434eM'
rim='aca197M'
coal='272534M'
bronze='a4744bM'
brass='d5a862M'
red='953331'
blue='534d54M'
up=V((0,0,1))
front=V((0,-1,0))

def part(name):
 global faces,cols,verts,mats
 ob=mesh(name)
 for p in ob.data.polygons:p.use_smooth=False
 faces=[];cols=[];verts=[];mats={}

def polar(i,n):
 return V((sin(i*tau/n),-cos(i*tau/n),0))

def shell(pos,direction,shape,layers,c):
 # Cut profiles on a local bench, with brighter edges on the machined bevels.
 p=V(pos);d=V(direction).normalized()
 x=up.cross(d).normalized() if abs(d.z)<.99 else V((1,0,0))
 y=d.cross(x);n=len(shape);start=len(verts)
 for j,(z,s) in enumerate(layers):
  for i,(a,h) in enumerate(shape):
   verts.append(p+d*z+(x*a+y*h)*s)
   if j:
    k=start+j*n+i;l=start+j*n+(i+1)%n
    bevel=layers[j-1][1]!=s
    edge=r.choice([rim,c,bronze]) if bevel and c in [steel,cast] else c
    face([k-n,l-n,l,k],edge,u(.8,1.14))
 face(list(range(start,start+n))[::-1],c,.72)
 face(list(range(len(verts)-n,len(verts))),c,1.0)

def plate(p,d,w,h,t,c):
 a=w*.5;b=h*.5;k=min(a,b)*.24
 shape=[(-a+k,-b),(a-k,-b),(a,-b+k),(a,b-k),(a-k,b),(-a+k,b),(-a,b-k),(-a,-b+k)]
 v=t*.5
 shell(p,d,shape,[(-v,.91),(-v*.65,1),(v*.65,1),(v,.92)],c)

def cap(p,d,w,h,c,n=12):
 t=min(.006,h*.24)
 tube([V(p)+V(d)*z for z in [0,t,h-t,h]],[w*.93,w,w,w*.89],c,n,0)

def bolt(p,d,w=.011):
 tube([p,p+d*w*.58,p+d*w*.91],[w,w,w*.72],bronze,6,0)

def eagle(p,d):
 # Embossed relief on the red pennants.
 def stamp(poly):
  points=[(.00125*x,.00125*y) for x,y in poly]
  if sum(a*k-b*h for (a,h),(b,k) in zip(points,points[1:]+points[:1]))<0:points.reverse()
  shell(p,d,points,[(0,1),(.003,1)],'d6b98cM')
 stamp([(-10,-28),(-20,5),(-10,30),(-20,39),(-7,48),(9,45),(20,38),(11,34),(7,23),(17,0),(8,-28),(26,-53),(7,-47),(0,-64),(-8,-47),(-27,-53)])
 for s in (-1,1):
  stamp([(s*a,h) for a,h in [(8,16),(40,32),(74,62),(68,36),(47,19),(68,29),(61,10),(40,2),(59,6),(49,-8),(32,-11),(44,-16),(29,-26),(10,-10)]])
  stamp([(s*a,h) for a,h in [(4,-18),(32,-35),(48,-31),(56,-42),(41,-39),(30,-45),(5,-28)]])
 stamp([(-11,52),(-16,66),(-5,59),(0,70),(6,59),(16,66),(10,52)])

# Flared control cabinet, with deep inset vents, binding plates and rivets.
ring(0,0,0,[(-.012,.331),(.016,.365),(.256,.365),(.30,.321),(.382,.258),
 (.424,.18),(.663,.15),(.72,.188),(.798,.135)],cast,12,0)
for z,w,h,c in [(.05,.367,.014,bronze),(.263,.37,.025,coal),(.304,.322,.038,steel),
 (.382,.236,.031,bronze),(.663,.197,.028,coal),(.686,.24,.085,steel),
 (.767,.24,.014,bronze),(.781,.18,.027,coal)]:
 cap(up*z,up,w,h,c,12)
for i in range(8):
 d=polar(i,8);x=up.cross(d)
 plate(d*.231+up*.731,d,.115,.056,.025,bronze)
 for sign in (-1,1):bolt(d*.245+x*sign*.036+up*.731,d,.009)
 shell(up*.41+d*.166,up,[(-.035,-.028),(.035,-.028),(.035,.028),(-.035,.028)],
       [(0,1.4),(.05,1.2),(.215,.71),(.27,.98)],steel)
 if i%2:
  plate(d*.366+up*.052,d,.17,.115,.207,steel)
  shell(up*.039,d,[(-.076,0),(.076,0),(.076,.29),(-.076,.29)],
        [(.211,1.26),(.332,1.19),(.409,.78),(.45,.25)],cast)
  for s in [-1,1]:bolt(d*.457+x*.046*s+up*.071,d,.014)
  bolt(d*.404+up*.252,d,.013)
  bolt(d*.351+up*.365,d,.013)
 else:
  plate(d*.333+up*.168,d,.278,.222,.085,steel)
  plate(d*.377+up*.168,d,.214,.15,.014,bronze)
  plate(d*.385+up*.168,d,.195,.127,.013,coal)
  for k in range(3):plate(d*.395+up*(.128+k*.04),d,.167,.019,.02,steel)
  for s in [-1,1]:
   for k in [-1,1]:bolt(d*.376+up*(.168+k*.08)+x*s*.117,d,.008)
part("Tower")
for d in [front,-front]:
 x=up.cross(d)
 p=d*.247+up*.545
 shell(p,d,[(0,-.17),(.047,-.097),(.062,-.105),(.109,-.061),(.114,.141),
             (-.114,.141),(-.109,-.072),(-.078,-.059),(-.05,-.112)],[(0,1),(.008,1)],red)
 eagle(p+d*.009,d)
 tube([p+up*.143+x*.13,p+up*.143-x*.13],[.015,.015],bronze,8,0)
 for s in [-1,1]:bolt(p+up*.118+x*s*.089+d*.01,d,.01)
part("Pennant")

# Separate rotating yoke, with gearbox, conduit and a hinged dish.
cap((0,0,.794),up,.137,.085,cast)
cap((0,0,.849),up,.139,.018,bronze)
plate((0,.042,.92),front,.16,.13,.241,cast)
for s in [-1,1]:
 shell((s*.128,0,.87),(s,0,0),[(-.057,0),(.143,0),(.238,.11),(.238,.36),(.142,.36),(.142,.148),(.077,.092),(-.057,.092)],
       [(-.041,.96),(-.032,1),(.032,1),(.041,.95)],steel)
 d=V((s,0,0));p=V((s*.139,.19,1.204))
 plate(p,d,.202,.174,.134,cast)
 plate(p+d*.067,d,.17,.139,.023,bronze)
 plate(p+d*.079,d,.149,.124,.021,steel)
 for h in [-.032,0,.032]:plate(p+d*.091+up*h,d,.079,.014,.006,coal)
 for h in [-.046,.046]:
  for w in [-.059,.059]:bolt(p+d*.092+up*h+front*w,d,.007)
 pts=[(s*.18,.26,1.164),(s*.205,.314,1.105),(s*.215,.326,.994),(s*.181,.314,.93),
      (s*.123,.247,.887),(s*.064,.09,.861)]
 tube(pts,[.017]*len(pts),coal,10,0)
 for a,v in zip(pts,pts[1:]):
  for j in range(3):
   q=V(a).lerp(V(v),j/3)
   cap(q,(V(v)-V(a)).normalized(),.019,.006,cast,8)
part("Yoke")

# The reflector is built about its trunnion. A curved panel is split from
# its neighbours by supporting brass ribs and a two-piece rolled outer lip.
def dish(a,t):
 return V((.437*sin(a)*t,.05-.212*t*t,.437*cos(a)*t))
def arc(t,depth,w,c):
 for i in range(8):
  pts=[dish(tau*(i*6+j)/48,t)+front*depth for j in range(7)]
  tube(pts,[w]*7,c,6,0)
for i in range(16):
 a=tau*i/16
 for j in range(3):
  a0=a+j*tau/48;a1=a0+tau/48
  for k in range(4):
   t=.16+.21*k
   q=len(verts)
   for offset in [0,-.021]:
    for at,v in [(a0,t),(a1,t),(a1,t+.21),(a0,t+.21)]:
     verts.append(dish(at,v)+front*offset)
   face([q,q+1,q+2,q+3],blue if i%2 else steel,.69+.1*k)
   face([q+7,q+6,q+5,q+4],cast if i%2 else steel,.79+.07*k)
   if k==3:face([q+2,q+6,q+7,q+3],bronze,1)
 for z in [0,-.021]:
  pts=[dish(a,.16+.21*k)+front*z for k in range(5)]
  tube(pts,[.014,.012,.008,.008,.011],bronze if i%2==0 else cast,6,0)
 bolt(dish(a,.941)+front*.006,front,.008)
 if i%2==0:
  plate(dish(a,1)-front*.01,front,.053,.054,.072,bronze)
  bolt(dish(a,1)+front*.027,front,.008)
arc(1,-.01,.021,cast)
arc(.99,.009,.009,brass)
arc(.446,.004,.008,bronze)
arc(.616,-.021,.009,cast)
for dy,w,h,c in [(.207,.082,.105,bronze),(.118,.126,.055,steel),(.081,.15,.06,cast),(.03,.095,.045,bronze),
 (-.015,.071,.036,coal),(-.05,.037,.119,steel),(-.166,.072,.054,bronze),(-.216,.056,.016,coal)]:
 cap((0,dy,0),front,w,h,c,16)
tube([front*.23,front*.242,front*.256],[.046,.042,.022],cyan,12,0)
part("Orrery")

# Module 1: a bank of exposed, insulated coils on both flanks.
for sign in [-1,1]:
 d=V((sign,0,0))
 p=d*.394+up*.191
 plate(p,d,.302,.277,.102,cast)
 plate(p+d*.055,d,.261,.219,.026,coal)
 for z in [-.119,.119]:
  plate(p+d*.07+up*z,d,.29,.042,.081,bronze)
  for j in [-1,1]:bolt(p+d*.112+up*z+front*j*.104,d)
 for j in [-1,0,1]:
  q=p+d*.078+front*(j*.078)
  tube([q-up*.098,q+up*.098],[.021,.021],cyan,8,0)
  for k in range(7):
   cap(q+up*((k-3)*.027-.005),up,.029,.01,cast,8)
part("Rune0")

# Module 2: overlapping armoured corners, each with a separate sloped cover.
for i in range(4):
 d=polar(i+.5,4);x=up.cross(d)
 p=d*.407+up*.19
 shell(p,d,[(-.091,-.162),(.091,-.162),(.119,.11),(.079,.184),(-.079,.184),(-.119,.11)],
       [(-.095,.94),(-.067,1),(.041,1),(.066,.88)],steel)
 plate(p+d*.068,d,.172,.252,.047,cast)
 plate(p+d*.094,d,.15,.217,.015,steel)
 for j in [-1,1]:
  for k in [-1,1]:bolt(p+d*.103+up*j*.082+x*k*.054,d,.012)
part("Rune1")

# Module 3: boxed annunciator, contacts, aerials and a hooded beacon.
p=front*.385+up*.163
plate(p,front,.301,.256,.139,cast)
plate(p+front*.074,front,.224,.177,.021,bronze)
plate(p+front*.089,front,.192,.15,.012,coal)
for k in range(3):
 plate(p+front*.097+up*(k-1)*.04,front,.165,.016,.009,cyan)
for x in [-.114,.114]:
 for z in [-.094,.094]:bolt(p+front*.072+V((x,0,z)),front,.011)
for x in [-.104,-.055]:
 cap((x,-.4,.285),up,.022,.054,bronze,8)
 cap((x,-.4,.331),up,.009,.114,cast,8)
cap((.076,-.407,.281),up,.047,.036,bronze)
ring(.076,-.407,0,[(.317,.033),(.373,.033),(.388,.026),(.394,.014)],cyan,12,0)
part("Rune2")
save("arena/radar")
