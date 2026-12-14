"""Gothic game prop for inventory slot 28.
Blender -b --factory-startup --python-exit-code 1 -P arena/arsenal/ak47.py
"""
from pathlib import Path
exec(Path("forge.py").read_text().split('if "watcher"')[0])
r.seed(28)
black, steel, plate, edge = "17191cM", "303237M", "44474aM", "7c7970M"
brass, bronze, oxblood = "be9050M", "80502cM", "522220M"
wood, leather = "522a1a", "301c16"


def part(name):
    obj = mesh(name)
    for p in obj.data.polygons:
        p.use_smooth = False
    verts.clear()
    faces.clear()
    cols.clear()
    mats.clear()


def silhouette(x, w, shape, color, bevel=.002):
    """Chamfered, closed side relief, mirrored on both cheeks."""
    if sum(a*d-b*c for (a,b),(c,d) in zip(shape, shape[1:]+shape[:1])) < 0:
        shape = shape[::-1]
    n = len(shape)
    k = len(verts)
    t = min(bevel, w*.8)
    for offset, inset in [(-w,t),(-w+t,0),(w-t,0),(w,t)]:
        for i, p in enumerate(shape):
            a = (V(p)-V(shape[i-1])).normalized()
            b = (V(shape[(i+1)%n])-V(p)).normalized()
            v = (a+b)*inset/max(.5, 1+a.dot(b))
            verts.append(V((x+offset,p[0]-v.y,p[1]+v.x)))
    face(list(range(k,k+n))[::-1],color,1)
    for _ in range(3):
        for i in range(n):
            a,b = k+i,k+(i+1)%n
            face([a,b,b+n,a+n],color,.79 if _==1 else 1.48)
        k += n
    face(list(range(k,k+n)),color,1)


def sweep(pts,w,c,n=10):
    tube(pts,w,c,n,0)


def slab(x,w,y,z,length,height,c,cut=.009,bevel=.003):
    a,b=y-length/2,y+length/2
    low,high=z-height/2,z+height/2
    t=min(cut,length*.42,height*.42)
    silhouette(x,w,[(a+t,low),(b-t,low),(b,low+t),(b,high-t),
                    (b-t,high),(a+t,high),(a,high-t),(a,low+t)],c,bevel)


def pin(s,x,y,z,size=.006):
    for h,rad,col,count in [(.001,size*1.32,black,12),(.003,size,edge,8),(.0034,size*.47,black,6)]:
        sweep([(s*x,y,z),(s*(x+h),y,z)],[rad,rad*.91],col,count)


def molding(y0,y1,z,width,c,n=8):
    t=min((y1-y0)*.22,.005)
    tube([(0,d,z) for d in (y0,y0+t,y1-t,y1)],
         [width*.89,width,width,width*.89],c,n,0,1,pi/n)


# A broad walnut heel with a scalloped underside and dark leather binding.
silhouette(0,.044,[(.012,.025),(.032,.048),(.224,.04),(.289,.017),
    (.29,-.055),(.203,-.051),(.138,-.077),(.088,-.138),(.018,-.146)],wood,.011)
slab(0,.049,.023,-.05,.037,.208,steel,.014,.006)
slab(0,.048,.12,.028,.169,.049,leather,.016,.008)
for s in (-1,1):
    for i in range(32):
        y=u(.045,.15)
        z=u(-.06,.008)
        pts=[(s*.044,y+j*.012,z+.003*sin(j*.7+i)+.001*j) for j in range(7)]
        sweep(pts,[.00012,.0004,.00056,.00061,.00045,.0003,.0001],
              r.choice(["341a12","78402b","462113"]),5)
    for y in (.057,.192):
        pin(s,.044,y,-.023)
slab(0,.057,.228,-.006,.049,.134,steel,.012,.005)
silhouette(0,.035,[(.273,-.062),(.356,-.065),(.316,-.209),(.237,-.203)],leather,.009)
for i in range(6):
    d=.279+i*.005
    slab(0,.036,d,-.185+i*.017,.075,.016,leather,.005,.002)
slab(0,.043,.276,-.207,.099,.028,steel,.008)
part("Walnut")

# Heavy stepped casting, broken into overlapping plates with a high spine.
slab(0,.065,.445,-.006,.398,.165,black,.023,.009)
slab(0,.072,.414,.01,.32,.153,steel,.023,.008)
slab(0,.067,.41,.078,.297,.046,plate,.016,.006)
slab(0,.037,.414,.105,.254,.024,black,.01,.004)
slab(0,.024,.412,.117,.23,.012,steel,.005)
for i in range(5):
    slab(0,.044,.337+i*.036,.119,.022,.018,plate,.006,.003)
for y in (.294,.541):
    slab(0,.079,y,.024,.041,.164,plate,.012,.005)
    for s in (-1,1):
        pin(s,.079,y,.071)
        pin(s,.079,y,-.028)
        slab(s*.05,.019,y,.111,.04,.05,steel,.009,.005)
        slab(s*.05,.013,y,.135,.022,.008,bronze,.003,.001)
for s in (-1,1):
    slab(s*.073,.004,.416,.011,.197,.128,oxblood,.016,.003)
    for y in (.335,.496):
        for z in (-.034,.057):
            pin(s,.077,y,z,.004)
    # Recessed lancets and a small compass rose in worn brass.
    for j in (-2,-1,1,2):
        y=.416+j*.031
        h=.055-abs(j)*.011
        silhouette(s*.078,.0017,[(y-.01,-.028),(y+.01,-.028),(y+.01,h),
            (y,h+.013),(y-.01,h)],black,.0012)
        sweep([(s*.08,y-.01,-.028),(s*.08,y-.01,h),(s*.08,y,h+.013),
               (s*.08,y+.01,h),(s*.08,y+.01,-.028)],[.0014]*5,bronze,6)
    star=[]
    for i in range(16):
        a=i*pi/8
        rad=.009 if i%2 else (.033 if i%4==0 else .019)
        star.append((.416+sin(a)*rad*.71,.016+cos(a)*rad*1.45))
    silhouette(s*.079,.002,star,brass,.0009)
    pin(s,.081,.416,.016,.004)
# Worn facets around the raised spine, visible in the close camera.
for s in (-1,1):
    for y in (.294,.541):
        for radius,depth,c in [(.011,.002,black),(.008,.003,bronze),(.004,.004,black)]:
            sweep([(s*.05,y-.020,.113),(s*.05,y-.020-depth,.113)],
                  [radius,radius*.92],c,8)
    for i in range(5):
        d=.337+i*.036
        ring(s*.031,d,.127,[(0,.005),(.002,.004)],black,8,0)
        ring(s*.031,d,.129,[(0,.003),(.001,.0025)],edge,8,0)
    for i in range(22):
        d=u(.322,.51)
        z=r.choice([-.05,.071])+u(-.001,.001)
        sweep([(s*.077,d,z),(s*.077,d+u(.002,.012),z+u(-.001,.001))],
              [u(.0002,.0012),.00015],edge,5)
    sweep([(s*.058,.32,.101),(s*.058,.503,.101)], [.003,.003],steel,8)
slab(0,.028,.271,.077,.029,.031,black,.006,.003)
for i in range(-2,3):
    x=i*.009
    sweep([(x,.255,.072),(x,.255,.086 if i==0 else .079)],[.0014,.0014],brass,6)
part("Mantle")

# Deep, iron-bound lower coffer, with a sloping silhouette.
silhouette(0,.055,[(.432,-.07),(.573,-.063),(.61,-.208),(.582,-.237),
                   (.47,-.237),(.45,-.206)],steel,.009)
slab(0,.062,.507,-.082,.175,.057,plate,.012,.004)
slab(0,.061,.536,-.228,.158,.036,black,.01,.004)
for s in (-1,1):
    for i in range(4):
        y=.46+i*.029
        silhouette(s*.055,.004,[(y,-.116),(y+.014,-.116),(y+.034,-.205),
                   (y+.019,-.205)],plate,.002)
    for y in (.45,.562):
        pin(s,.062,y,-.081)
part("Coffer")

# Fluted ironwork and a broad castellated brow.
molding(.567,.89,.011,.068,black,12)
slab(0,.076,.691,.005,.192,.149,steel,.018,.008)
slab(0,.055,.69,.072,.202,.04,plate,.012,.005)
for s in (-1,1):
    slab(s*.075,.007,.69,.004,.173,.119,wood,.019,.005)
    for i in range(6):
        y=.628+.025*i
        slab(s*.082,.002,y,.014,.015,.057,black,.007,.0015)
        slab(s*.084,.002,y,.01,.008,.044,bronze,.003,.001)
    for y in (.61,.77):
        pin(s,.082,y,-.032,.004)
for y in (.59,.795):
    slab(0,.086,y,.009,.031,.18,plate,.01,.005)
    for s in (-1,1):
        pin(s,.086,y,.048)
        pin(s,.086,y,-.033)
        slab(s*.046,.016,y,.108,.031,.047,steel,.008,.004)
for y0,y1,w,c in [(.81,.833,.075,black),(.833,.852,.072,bronze),
                  (.852,.881,.069,steel),(.88,.975,.082,plate),
                  (.975,.99,.085,steel),(.99,.994,.065,black)]:
    molding(y0,y1,.011,w,c)
for s in (-1,1):
    for i in range(3):
        slab(s*.076,.002,.901+i*.025,.011,.014,.044,black,.005,.001)
part("Crown")
save("arena/arsenal/28")
