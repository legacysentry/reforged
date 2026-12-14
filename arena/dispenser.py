"""Generate the riveted infirmary. Blender -b --factory-startup -P arena/dispenser.py"""
from pathlib import Path
exec(Path("forge.py").read_text().split('if "watcher"')[0])
from mathutils import Matrix

steel='59524dM'
iron='413c39M'
rim='938070M'
bronze='865c40M'
brass='b38957M'
ivory='d9bf92M'
shadow='18171c'
glass='26414cM'
team='ffcca1E'
enamel='692621T'

def emit(name):
    global faces,cols,verts,mats
    ob=mesh(name)
    for p in ob.data.polygons:p.use_smooth=False
    faces=[];cols=[];verts=[];mats={}

def orient(start,rot):
    for i in range(start,len(verts)):verts[i]=rot @ verts[i]

# Extrude clipped polygons with a worn arris on the two lips.
def plate(points,z,h,c,bevel=.008,edge=rim):
    center=sum((V(p) for p in points),V((0.,0.)))/len(points)
    width=min((V(p)-center).length for p in points)
    n=len(points)
    start=len(verts)
    for i,(depth,inset) in enumerate([(0,bevel),(bevel,0),(h-bevel,0),(h,bevel)]):
        for j,p in enumerate(points):
            q=V(p).lerp(center,inset/width)
            verts.append(V((q.x,q.y,z+depth)))
            a=start+n*i+j
            d=start+n*i+(j+1)%n
            if i:face([a-n,d-n,d,a],edge if i in (1,3) else c,u(.82,1.08))
    face(list(range(start,start+n))[::-1],c,.78)
    face(list(range(start+3*n,start+4*n)),c,1.)

def block(x,y,z,w,d,h,c,cut=.025,lip=.006,edge=rim):
    a,b=w/2,d/2
    pts=[(-a+cut,-b),(a-cut,-b),(a,-b+cut),(a,b-cut),(a-cut,b),(-a+cut,b),(-a,b-cut),(-a,-b+cut)]
    plate([(x+p,y+q) for p,q in pts],z,h,c,lip,edge)

def stud(x,y,z,t=.012):
    ring(x,y,z,[(-.003,t),(.004,t),(.008,t*.72)],brass,6,0)

def collar(x,z,radius,h,c):
    ring(x,0,z,[(0,radius-.006),(.006,radius),(h-.006,radius),(h,radius-.006)],c,16,0)

def pipe(points,radius,c):
    for p,q in zip(points,points[1:]):tube([p,q],[radius,radius],c,10,0)

# Upper floors telescope out of the bolted stone shoe.
block(0,0,-.015,.82,.71,.12,iron,.105,.014)
block(0,0,.088,.77,.65,.065,steel,.09,.009,bronze)
block(0,0,.14,.63,.54,.18,shadow,.07)
for k in range(4):
    a=pi*.25+k*pi*.5
    start=len(verts)
    block(0,-.411,.004,.205,.251,.084,steel,.032,.011)
    plate([(-.096,-.49),(.096,-.49),(.071,-.293),(-.071,-.293)],.074,.095,iron,.01)
    block(0,-.343,.138,.152,.162,.083,bronze,.031,.009)
    for x in [-.058,.058]:stud(x,-.45,.17)
    orient(start,Matrix.Rotation(a,3,'Z'))
emit('Shoe')

block(0,0,.18,.72,.624,.62,iron,.101,.017)
for z,w,d,h,c in [(.195,.78,.676,.063,bronze),(.26,.766,.656,.049,steel),(.725,.777,.661,.066,steel),(.795,.815,.698,.077,iron),(.877,.77,.645,.05,bronze)]:
    block(0,0,z,w,d,h,c,.102,.008)
for x in [-.291,.291]:
    for y in [-.247,.247]:
        block(x,y,.294,.133,.154,.438,steel,.034,.013,bronze)
        for z in [.298,.655]:block(x,y,z,.151,.166,.074,bronze,.031,.008)
        stud(x,y,.927,.021)
for i in range(2):
    start=len(verts)
    # Heraldic heater shield, front and back, above a recessed louver.
    block(0,.248,.339,.398,.086,.016,shadow,.02,.004,iron)
    for y in [.229,.254,.279]:block(0,y,.352,.367,.009,.012,rim,.003,.002)
    shield=[(-.213,.707),(-.21,.468),(-.173,.411),(0,.328),(.173,.411),(.21,.468),(.213,.707),(0,.765)]
    for scale,z,c in [(1.,.317,steel),(.918,.349,brass),(.85,.369,enamel)]:
        plate([(x*scale,.56+(y-.56)*scale) for x,y in shield],z,.028,c,.005,bronze)
    for x,y in [(-.175,.679),(.175,.679),(-.169,.469),(.169,.469),(0,.39),(0,.721)]:
        stud(x,y,.396,.011)
    # Raised ivory cross set over a dark socket.
    for scale,z,c in [(1.,.395,bronze),(.84,.414,ivory)]:
        cross=[(-1,-3),(1,-3),(1,-1),(3,-1),(3,1),(1,1),(1,3),(-1,3),(-1,1),(-3,1),(-3,-1),(-1,-1)]
        plate([(x*.045*scale,.561+y*.045*scale) for x,y in cross],z,.018,c,.004,brass)
    ring(0,.561,.432,[(0,.033),(.008,.029),(.016,.022)],team,8,0)
    for x in [-.285,.285]:
        for y in [.33,.693,.83]:stud(x,y,.346,.016)
    for x in [-.196,-.098,0,.098,.196]:stud(x,.835,.349)
    orient(start,Matrix.Rotation(i*pi,3,'Z') @ Matrix.Rotation(pi/2,3,'X'))
    start=len(verts)
    block(0,.523,.355,.338,.365,.035,steel,.042,.006,bronze)
    for h in range(6):
        block(0,.389+h*.051,.385,.24,.031,.014,shadow,.012,.003,iron)
    orient(start,Matrix.Rotation(pi*(i+.5),3,'Z') @ Matrix.Rotation(pi/2,3,'X'))
collar(0,.919,.268,.056,iron)
collar(0,.972,.224,.042,brass)
collar(0,1.012,.179,.023,shadow)
for i in range(10):stud(.244*sin(i*tau/10),.244*cos(i*tau/10),.976,.013)
emit('Coffer')

# Separately driven pump rotor and a faceted beacon inside its cage.
collar(0,1.026,.156,.036,bronze)
for i in range(6):
    start=len(verts)
    block(0,.133,1.054,.043,.048,.061,steel,.009,.005,brass)
    orient(start,Matrix.Rotation(i*tau/6,3,'Z'))
emit('Rotor')
ring(0,0,0,[(-.112,.012),(-.045,.082),(.018,.087),(.112,.006)],team,8,0)
collar(0,-.036,.094,.022,brass)
emit('Drop')

# Adjacent reservoir pairs extend independently from the chassis.
for side,name in [(-1,'Ampoules'),(1,'Reservoir')]:
    x=.489*side
    block(.39*side,0,.197,.267,.314,.095,iron,.033,.011)
    collar(x,.26,.124,.497,glass)
    for z,rad,h,c in [(.237,.134,.069,iron),(.303,.136,.041,brass),(.361,.13,.021,bronze),(.644,.13,.024,bronze),(.676,.136,.043,brass),(.716,.133,.058,steel),(.77,.103,.071,bronze),(.832,.065,.046,steel)]:
        collar(x,z,rad,h,c)
    for i in range(8):
        a=tau*i/8
        xp=x+.124*sin(a)
        yp=.124*cos(a)
        ring(xp,yp,.343,[(0,.014),(.333,.014)],bronze,6,0)
    for z in [.411,.492,.573]:collar(x,z,.126,.024,team)
    pipe([(x,0,.865),(x,0,.949),(.422*side,0,1.002),(.319*side,0,1.002),(.28*side,0,.96),(.28*side,0,.918)],.027,brass)
    emit(name)

# Level III gains a four-rib reliquary, level IV a winged crest.
collar(0,.945,.29,.042,steel)
for i in range(4):
    start=len(verts)
    plate([(.199,.968),(.291,.968),(.264,1.17),(.134,1.322),(.041,1.341),(.052,1.3),(.113,1.278),(.202,1.143)],-.033,.066,bronze,.007,brass)
    stud(.234,1.135,.033,.019)
    orient(start,Matrix.Rotation(pi/4+i*pi/2,3,'Z') @ Matrix.Rotation(pi/2,3,'X'))
collar(0,1.3,.118,.053,steel)
collar(0,1.35,.082,.022,brass)
emit('Chalice')
for i in range(2):
    start=len(verts)
    plate([(.293,.887),(.43,.861),(.508,1.045),(.313,1.102)],-.054,.108,steel,.01,brass)
    for j in range(4):
        x=.296+j*.072
        z=1.417-.067*j
        plate([(x-.043,1.029-j*.015),(x+.032,1.003-j*.018),(x+.077,z-.045),(x+.09,z+.026),(x+.01,z-.019)],-.033,.066,steel,.009,brass)
        for sign in [-1,1]:
            first=len(verts)
            stud(x+.01,1.061,.034)
            stud(x+.043,z-.055,.034,.009)
            if sign==-1:
                for v in verts[first:]: v.z=-v.z
    orient(start,Matrix.Rotation(i*pi,3,'Z') @ Matrix.Rotation(pi/2,3,'X'))
ring(0,0,1.363,[(0,.027),(.041,.062),(.119,.003)],brass,8,0)
emit('Pinions')
save('arena/dispenser')
