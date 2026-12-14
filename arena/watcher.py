# Blender: -b --factory-startup -P forge.py -- watcher
# Local front -Y maps to Godot +Z. All head parts share the server pivot.
fine=False
iron='56535aM'
plate='68656aM'
coal='2c2a30M'
black='140f16'
bronze='8f633fM'
brass='cc9960M'
edge='958675M'
heraldry='a33a32T'
oxblood='9d3e2eM'

def part(name):
 global verts,faces,cols,mats
 ob=mesh(name)
 for p in ob.data.polygons:p.use_smooth=False
 verts=[];faces=[];cols=[];mats={}

def profile(center,axis,outline,layers,color):
 # Build chamfered shells with scuffed bevels; retain hard seams between plates.
 p=V(center);n=V(axis).normalized()
 x=V((1,0,0)) if abs(n.x)<.001 else V((0,0,1)).cross(n).normalized()
 y=n.cross(x)
 start=len(verts);count=len(outline)
 for j,(d,s) in enumerate(layers):
  for i,(a,h) in enumerate(outline):
   verts.append(p+n*d+(x*a+y*h)*s)
   k=start+j*count+i;l=start+j*count+(i+1)%count
   if j:
    bevel=layers[j-1][1]!=s and abs(d-layers[j-1][0])<.009
    tint=r.choice([edge,bronze,color]) if bevel and color in (iron,plate) else color
    face([k-count,l-count,l,k],tint,u(.87,1.08) if not bevel else u(.9,1.4))
 face(list(range(start,start+count))[::-1],color,.75)
 face(list(range(len(verts)-count,len(verts))),color,1.)

def panel(p,axis,w,h,depth,c,clip=.2,lip=.08):
 a=w*.5;b=h*.5;k=min(a,b)*clip
 outline=[(-a+k,-b),(a-k,-b),(a,-b+k),(a,b-k),(a-k,b),(-a+k,b),(-a,b-k),(-a,-b+k)]
 d=depth*.5;t=min(.006,d*.4)
 profile(p,axis,outline,[(-d,1-lip),(-d+t,1),(d-t,1),(d,1-lip)],c)

def disk(p,axis,radius,length,c,n=16):
 pos=V(p);direction=V(axis)
 t=min(.004,length*.28)
 tube([pos+direction*z for z in [0,t,length-t,length]],[radius*.91,radius,radius,radius*.91],c,n,0)
def stud(p,axis,radius=.011):
 pos=V(p);d=V(axis)
 tube([pos,pos+d*radius*.4,pos+d*radius*.7],[radius,radius,radius*.62],bronze,6,0)
def circle(i,n):
 a=tau*i/n
 return V((sin(a),-cos(a),0))

front=(0,-1,0)
up=(0,0,1)
# Fluted stone-iron pedestal. Low, wide feet read independently from the shaft.
ring(0,0,0,[(-.007,.345),(.006,.368),(.061,.368),(.078,.33),(.079,.258),(.121,.258),(.131,.23),(.141,.15),(.37,.121),(.392,.178),(.425,.178)],iron,16,0)
for z,width,h,c in [(.053,.368,.011,coal),(.08,.27,.012,bronze),(.125,.211,.014,coal),
                    (.36,.157,.021,bronze),(.39,.219,.027,coal),(.408,.286,.07,iron),
                    (.415,.288,.008,bronze),(.475,.266,.018,plate),(.49,.185,.028,coal)]:
 disk((0,0,z),up,width,h,c,24)
for i in range(8):
 d=circle(i,8)
 # Stepped radial buttresses
 profile(d*.123,up,[(-.037,-.045),(.037,-.045),(.037,.045),(-.037,.045)],
         [(.115,1.4),(.15,1.3),(.338,.73),(.392,1.2)],plate)
 panel(d*.182+V((0,0,.149)),d,.078,.069,.026,iron)
 stud(d*.196+V((0,0,.15)),d,.009)
 stud(d*.283+V((0,0,.448)),d,.012)
 if i%2==0:
  panel(d*.404+V((0,0,.014)),d,.171,.048,.161,plate)
  profile((0,0,0),d,[(-.07,0),(.07,0),(.07,.105),(-.07,.105)],
          [(.201,1.26),(.281,1.23),(.36,.98),(.45,.32)],iron)
  for s in (-1,1):
   stud(d*.407+V((-d.y,d.x,0))*.052+V((0,0,.039)),up)
part('Plinth')
for i in range(8):
 d=circle(i,8)
 panel(d*.169+V((0,0,.26)),d,.134,.236,.043,plate,.4)
 panel(d*.194+V((0,0,.26)),d,.072,.149,.011,heraldry,.38)
 for h in [.185,.335]:stud(d*.201+V((0,0,h)),d,.009)
for h in [.155,.352]:disk((0,0,h),up,.216,.019,bronze)
part('Armour')

# Relief on the painted escutcheons. The raised wings, tail and crown are
# separate silhouettes so the crest remains legible from either side.
def eagle(p,d):
 def stamp(poly):
  pts=[(.001*a,.001*h) for a,h in poly]
  if sum(a*k-b*h for (a,h),(b,k) in zip(pts,pts[1:]+pts[:1]))<0:pts.reverse()
  profile(p,d,pts,[(0,1),(.002,1)],brass)
 stamp([(-10,-28),(-20,5),(-10,30),(-20,39),(-7,48),(9,45),(20,38),(11,34),(7,23),(17,0),(8,-28),(26,-53),(7,-47),(0,-64),(-8,-47),(-27,-53)])
 for s in (-1,1):
  stamp([(s*a,h) for a,h in [(8,16),(40,32),(74,62),(68,36),(47,19),(68,29),(61,10),(40,2),(59,6),(49,-8),(32,-11),(44,-16),(29,-26),(10,-10)]])
  stamp([(s*a,h) for a,h in [(4,-18),(32,-35),(48,-31),(56,-42),(41,-39),(30,-45),(5,-28)]])
 stamp([(-11,52),(-16,66),(-5,59),(0,70),(6,59),(16,66),(10,52)])

panel((0,.027,0),front,.466,.391,.504,coal,.46)
panel((0,.013,.067),front,.495,.303,.451,plate,.44)
panel((0,.033,.212),up,.273,.365,.036,iron,.32)
panel((0,.287,0),(0,1,0),.389,.287,.09,iron,.4)
for i in range(5):
 panel(((i-2)*.054,.334,0),(0,1,0),.029,.167,.009,black)
for s in (-1,1):
 d=(s,0,0)
 panel((s*.214,.067,-.019),d,.509,.322,.127,iron,.51)
 panel((s*.278,.019,-.012),d,.379,.297,.035,bronze,.47)
 panel((s*.298,.019,-.012),d,.34,.264,.018,coal,.47)
 panel((s*.307,.019,-.012),d,.312,.238,.006,heraldry,.46)
 eagle((s*.311,.019,-.012),d)
 for y in [-.123,.164]:
  for z in [-.109,.086]:stud((s*.294,y,z),d,.01)
 for z in [-.097,.071]:stud((s*.211,-.186,z),front)
# Recessed front rosette and contrasting ridges.
for y,w,h,c in [(-.185,.169,.103,iron),(-.279,.152,.025,bronze),(-.301,.132,.029,coal)]:
 disk((0,y,0),front,w,h,c,12)
# Hooded eye
panel((0,-.078,.283),front,.191,.117,.219,coal,.43)
panel((0,-.073,.333),up,.206,.246,.024,plate,.35)
disk((0,-.182,.28),front,.053,.025,bronze)
disk((0,-.202,.28),front,.044,.017,black)
part('Mask')
for i in range(5):
 a=tau*i/5;x=.068*sin(a);z=.068*cos(a)
 disk((x,-.306,z),front,.036,.275,plate,12)
 disk((x,-.574,z),front,.029,.009,black,12)
for y,w,h,c in [(-.369,.111,.022,iron),(-.516,.115,.017,bronze),(-.538,.112,.036,iron)]:
 disk((0,y,0),front,w,h,c,20)
disk((0,-.572,0),front,.023,.013,bronze,8)
part('Rotor')

disk((0,-.216,.28),front,.032,.011,cyan)
part('Iris')

# Second tier: layered shoulder armour and reinforced rear casing.
for s in (-1,1):
 d=(s,0,0)
 panel((s*.271,.234,.006),d,.173,.317,.116,plate,.5)
 panel((s*.328,.234,.006),d,.066,.291,.024,bronze,.43)
 for z in [-.092,.106]:stud((s*.341,.234,z),d)
 panel((s*.259,-.018,.155),d,.373,.092,.122,iron,.42)
 for y in [-.157,.112]:stud((s*.32,y,.155),d)
 panel((s*.236,.268,-.122),front,.159,.219,.222,coal,.55)
 panel((s*.305,.176,-.116),d,.177,.154,.118,plate,.47)
 for z in [-.142,-.091]:
  panel((s*.368,.176,z),d,.091,.013,.008,cyan)
part('Wings')

# Third tier: additional sculpted housings with dark inset medallions.
for s in (-1,1):
 panel((s*.276,.148,.221),front,.113,.211,.128,bronze,.31)
 panel((s*.31,.096,.337),front,.295,.212,.352,iron,.34)
 panel((s*.31,-.083,.337),front,.273,.19,.015,bronze,.35)
 panel((s*.31,-.092,.337),front,.252,.175,.012,black,.33)
 for x in [-.075,0,.075]:
  for z in [-.039,.039]:
   disk((s*.31+x,-.094,.337+z),front,.036,.021,plate,10)
   disk((s*.31+x,-.113,.337+z),front,.028,.004,coal,10)
 for y in [-.034,.211]:
  panel((s*.458,y,.337),(s,0,0),.046,.18,.018,bronze)
  for z in [.282,.393]:stud((s*.467,y,z),(s,0,0),.009)
part('Mantle')

# The inherited spinning ornament stays concentric with the pivot.
for i in range(10):
 a=tau*i/10
 stud((.119*sin(a),-.33,.119*cos(a)),front,.008)
part('Halo')

# Fourth tier: warm enamel points and a second tier of gilded cheek plates.
for s in (-1,1):
 for x in [-.075,0,.075]:
  for z in [-.039,.039]:
   p=V((s*.31+x,-.115,.337+z))
   tube([p+V(front)*t for t in (0,.025,.06,.079)],[.026,.028,.014,.002],oxblood,12,0)
 panel((s*.453,.091,.337),(s,0,0),.175,.143,.024,heraldry,.56)
 stud((s*.467,.091,.337),(s,0,0),.027)
 panel((s*.242,-.199,.004),front,.119,.243,.058,bronze,.42)
 panel((s*.242,-.231,.004),front,.09,.199,.015,heraldry,.53)
 for z in [-.062,.07]:stud((s*.242,-.24,z),front)
 panel((s*.247,-.139,.429),front,.083,.059,.128,bronze,.4)
 disk((s*.247,-.204,.429),front,.017,.007,cyan)
part('Crown')

# Optional server body groups are independent from each other.
for s in [-1,1]:
 d=(s,0,0)
 panel((s*.317,.336,-.014),d,.211,.308,.21,coal,.37)
 panel((s*.423,.336,-.014),d,.184,.284,.026,plate,.37)
 for h in [-.099,.071]:
  panel((s*.324,.336,h),d,.222,.033,.242,bronze,.52)
 panel((s*.439,.336,-.014),d,.109,.095,.013,heraldry)
part('Panniers')
panel((0,-.196,.368),front,.243,.107,.18,iron,.31)
for s in [-1,1]:
 disk((s*.06,-.282,.366),front,.042,.024,bronze)
 disk((s*.06,-.305,.366),front,.028,.012,cyan)
part('Optics')
panel((0,.241,.237),up,.315,.248,.085,plate)
disk((0,.241,.279),up,.117,.017,bronze,12)
disk((0,.241,.295),up,.096,.008,coal,12)
part('Dock')
disk((0,.241,.298),up,.095,.114,iron,10)
disk((0,.241,.409),up,.075,.033,bronze,10)
disk((0,.145,.361),front,.031,.011,cyan)
for s in [-1,1]:
 panel((s*.093,.241,.385),up,.092,.172,.07,heraldry,.47)
 disk((s*.104,.241,.421),up,.034,.016,bronze,10)
for s in [-1,1]:
 panel((s*.128,.244,.382),up,.078,.213,.042,plate,.41)
 for y in [.167,.321]:
  disk((s*.128,y,.341),up,.028,.031,bronze,10)
  disk((s*.128,y,.337),up,.019,.005,cyan,8)
# Rotate the airborne model around its own centre.
verts=[V(v)-V((0,.241,.361)) for v in verts]
part('Drone')
save("arena/watcher")
