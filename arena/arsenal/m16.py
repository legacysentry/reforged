"""Generate the first-person M16 'Страж' artwork.
Blender -b --factory-startup --python-exit-code 1 -P arena/arsenal/m16.py
"""
from pathlib import Path
src = Path("hero_asset.py").read_text()
exec(src.split("# Aether body")[0])
r.seed(22)
steel, ink, azure = "45494bM", "202428M", "333939M"
gold, bronze, bright = "555452M", "343436M", "6d7172M"
silver = "626568M"
leather, rune = "282727", "16191aM"

def part(name, origin=(0,0,0)):
    # Keep pivots local to each animated piece when exporting to Godot.
    ob = mesh(name)
    ob.location = origin
    for v in ob.data.vertices:
        v.co -= V(origin)
    for p in ob.data.polygons:
        p.use_smooth = False
    verts.clear()
    faces.clear()
    cols.clear()
    mats.clear()

def panel(x, w, profile, c, bevel=.002):
    """Chamfer both faces of an extruded side profile."""
    start = len(verts)
    n = len(profile)
    cy, cz = (sum(axis)/n for axis in zip(*profile))
    bevel = min(w*.7, bevel)
    for offset, inset in [(-w,bevel),(-w+bevel,0),(w-bevel,0),(w,bevel)]:
        for y,z in profile:
            v = V((0,cy-y,cz-z)).normalized()
            verts.append(V((x+offset,y,z))+v*inset*1.6)
    face(list(range(start,start+n))[::-1],c,1)
    face(list(range(start+3*n,start+4*n)),c,1)
    for j in range(3):
        for i in range(n):
            a = start+j*n+i
            d = start+j*n+(i+1)%n
            face([a,d,d+n,a+n],c,1.42 if j!=1 else .91)

def bar(x,w,y0,y1,z0,z1,c,cut=.004):
    cut = min(cut,(y1-y0)*.35,(z1-z0)*.35)
    panel(x,w,[(y0+cut,z0),(y1-cut,z0),(y1,z0+cut),(y1,z1-cut),
               (y1-cut,z1),(y0+cut,z1),(y0,z1-cut),(y0,z0+cut)],c)

def pin(x,y,z,radius):
    side = 1 if x>0 else -1
    for dx,size,col in [(0,1,ink),(.002,.77,bright),(.003,.39,ink)]:
        tube([(x+side*(dx-.003),y,z),(x+side*dx,y,z)],[radius*size]*2,col,8,0)

# Local coordinates for chased metalwork on the different faces of the casing.
def relief(origin, u_axis, v_axis):
    origin, ux, vy = V(origin), V(u_axis).normalized(), V(v_axis).normalized()
    normal = ux.cross(vy).normalized()
    def point(u,v,h):
        return origin+ux*u+vy*v+normal*h
    def casting(profile, z0, z1, color, bevel=.00065):
        first = len(verts)
        n = len(profile)
        center = V((sum(p[0] for p in profile)/n,sum(p[1] for p in profile)/n))
        bevel = min(bevel,(z1-z0)*.7)
        for h, inset in [(z0,0),(z1-bevel,0),(z1,bevel)]:
            for a,d in profile:
                delta = (center-V((a,d))).normalized()*inset*1.35
                verts.append(point(a+delta.x,d+delta.y,h))
        for layer in range(2):
            for i in range(n):
                a = first+layer*n+i
                d = first+layer*n+(i+1)%n
                face([a,d,d+n,a+n],color,.61 if not layer else 1.48)
        face(list(range(first+2*n,first+3*n)),color,1)
    return point, casting

def octagon(x,y,w,h,cut):
    return [(x+dx,y+dy) for dx,dy in [(-w,-h+cut),(-w+cut,-h),(w-cut,-h),(w,-h+cut),
            (w,h-cut),(w-cut,h),(-w+cut,h),(-w,h-cut)]]

def disk(point,x,y,rows,c,n=18):
    first=len(verts)
    for k,(h,radius) in enumerate(rows):
        for i in range(n):
            a=tau*i/n
            verts.append(point(x+radius*cos(a),y+radius*sin(a),h))
            if k:
                a=first+n*(k-1)+i
                d=first+n*(k-1)+(i+1)%n
                face([a,d,d+n,a+n],c,1.26 if k%2==0 else .78)
    face(list(range(len(verts)-n,len(verts))),c,1)

def stud(point,x,y,h,radius):
    disk(point,x,y,[(h-.001,radius),(h+.00055,radius),(h+.001,radius*.79)],bronze,14)
    disk(point,x,y,[(h+.001,radius*.7),(h+.00175,radius*.64)],silver,12)
    disk(point,x,y,[(h+.00176,radius*.35),(h+.0019,radius*.29)],ink,6)

# Recesses with bevels on the faces seen from the camera.
def archwork(side):
    point,cast=relief((side*.036,.268,.065),(1,0,0),(0,.048,.075))
    cast(octagon(0,.044,.0104,.046,.0035),-.002,.002,bronze)
    cast(octagon(0,.044,.0089,.0439,.003),.001,.0026,ink)
    cast(octagon(0,.044,.0074,.042,.002),.0025,.0031,steel)
    cast(octagon(0,.044,.0054,.032,.004),.003,.0036,ink)
    for k in [-1,1]:
        stud(point,0,.044+k*.036,.0032,.0038)
    for j in [-1,0,1]:
        cast(octagon(0,.044+j*.012,.004,.003,.001),.0037,.0043,steel)
    # Knurled polished drum and engraved concentric sockets.
    point,cast=relief((side*.031,.309,.156),(1,0,0),(0,0,1))
    disk(point,0,0,[(-.006,.014),(.002,.014),(.003,.0127)],steel,28)
    disk(point,0,0,[(.003,.0116),(.004,.0116),(.005,.0106)],bronze,28)
    disk(point,0,0,[(.005,.0096),(.006,.0096),(.007,.0085)],ink,28)
    disk(point,0,0,[(.007,.0065),(.008,.0053)],bronze,16)
    disk(point,0,0,[(.008,.0029),(.0095,.0024)],rune,12)
    for i in range(16):
        a=tau*i/16
        rod(point(.013*cos(a),.013*sin(a),-.004),point(.013*cos(a),.013*sin(a),.002),.00145,bronze,.92)

def side_panel(side):
    point,cast=relief((side*.069,.364,0),(0,side,0),(0,0,1))
    cast(octagon(0,0,.064,.021,.005),-.001,.002,ink)
    cast(octagon(0,0,.061,.018,.004),.002,.0034,steel)
    cast(octagon(0,0,.048,.015,.003),.0034,.004,bronze)
    for x in [-.054,.054]:
        stud(point,x,0,.0034,.0047)
    for j in range(7):
        x=j*.012-.036
        cast(octagon(x,0,.003,.012,.002),.004,.005,ink)

# Stepped armour, long tapered fluted nose and a vaulted bridge.
panel(0,.054,[(.095,-.076),(.31,-.069),(.345,-.09),(.51,-.08),(.54,-.055),
              (.54,.045),(.5,.065),(.225,.065),(.184,.044),(.095,.03)],ink,.009)
bar(0,.06,.182,.519,-.039,.044,steel,.016)
bar(0,.062,.197,.505,.042,.054,bronze)
bar(0,.048,.215,.5,.054,.072,ink)
bar(0,.031,.233,.38,-.171,-.047,leather)
along(0,0,[(.48,.052),(.57,.059),(.77,.042),(.792,.032),(.932,.023),(.954,.027)],ink,16)
for y,w,c in [(.528,.067,bronze),(.546,.067,steel),(.762,.051,bronze),
              (.783,.05,steel),(.858,.028,bronze),(.916,.038,steel),(.938,.036,gold)]:
    bracelet(0,0,y,w,c)
for i in range(10):
    a = tau*i/10
    def radial(y,w):return (w*cos(a),y,w*sin(a))
    tube([radial(.541,.052),radial(.567,.055),radial(.735,.041),radial(.76,.041)],
         [.011,.018,.014,.006],azure if i%2 else steel,7,0)
for i in range(8):
    bracelet(0,0,.565+i*.024,.071-i*.0021,ink)
for side in [-1,1]:
    def plate(x,w,profile,c):
        panel(side*x,w,profile,c)
    # Satin inset panel.
    plate(.061,.005,[(.221,-.032),(.46,-.032),(.493,.033),(.233,.033)],gold)
    plate(.066,.003,[(.227,-.028),(.456,-.028),(.485,.029),(.237,.029)],azure)
    side_panel(side)
    archwork(side)
    for y,z in [(.203,.021),(.23,-.047),(.457,-.02),(.492,.016),(.513,-.029)]:
        pin(.068*side,y,z,.007)
    for i in range(6):
        y=.243+i*.009
        plate(.071,.003,[(y,-.017),(y+.004,-.017),(y+.012,.018),(y+.008,.018)],ink)
    # The stone arch is open through the middle.
    plate(.036,.011,[(.268,.065),(.3,.065),(.343,.118),(.449,.118),(.479,.064),
                     (.516,.064),(.477,.14),(.316,.14)],steel)
    plate(.047,.002,[(.281,.068),(.289,.068),(.333,.127),(.462,.127),(.491,.068),
                     (.499,.068),(.47,.134),(.327,.134)],gold)
    for y in [.321,.469]:
        pin(.051*side,y,.132,.006)
    point,cast=relief((side*.049,.39,.127),(0,side,0),(0,0,1))
    for j in [-1,1]:
        stud(point,j*.039,0,.0001,.0035)
    # Forked tip silhouette.
    plate(.019,.007,[(.712,.035),(.745,.035),(.764,.095),(.766,.14),
                     (.756,.134),(.748,.105)],ink)
    bar(.019*side,.007,.749,.76,.105,.115,gold)
bar(0,.047,.315,.478,.128,.145,ink)
bar(0,.04,.327,.464,.145,.15,bronze)
bar(0,.026,.338,.453,.149,.153,azure)
for i in range(7):
    bar(0,.033,.345+i*.015,.353+i*.015,.153,.157,steel)
for side in [-1,1]:
    bar(side*.031,.01,.309,.345,.142,.169,steel)
    bar(side*.031,.006,.308,.311,.154,.16,rune)
bar(0,.024,.725,.761,.039,.096,steel)
bar(0,.025,.731,.76,.081,.088,bronze)
bar(0,.005,.748,.758,.082,.135,bronze)
bar(0,.004,.747,.759,.133,.141,rune)
# Inlaid top spine and two rows of fine rivets.
for side in [-1,1]:
    bar(side*.044,.004,.166,.286,.048,.059,gold)
    for j in range(5):
        rock(side*.044,.18+j*.019,.058,.003,.003,bright,6,.01)
# Deeply stepped rim on the narrow, camera-facing surfaces.
point,cast=relief((0,.315,.135),(1,0,0),(0,0,1))
cast(octagon(0,0,.026,.008,.003),-.003,.002,bronze)
cast(octagon(0,0,.025,.0068,.002),.002,.003,steel)
cast(octagon(0,0,.022,.005,.002),.003,.0036,ink)
for x in [-.018,.018]:
    stud(point,x,0,.0036,.003)
for side in [-1,1]:
    # Stepped edges along the underside of the arch.
    bar(side*.053,.006,.224,.506,.053,.063,steel)
    bar(side*.055,.002,.224,.506,.063,.065,silver)
    bar(side*.049,.0015,.225,.502,.063,.065,bronze)
    point,cast=relief((side*.043,.39,.072),(1,0,0),(0,1,0))
    for j in range(6):
        stud(point,side*.009,(j-2.5)*.041,-.007,.0031)
    bar(side*.034,.005,.293,.48,.071,.075,bronze)
    bar(side*.034,.003,.302,.47,.074,.076,steel)
    bar(side*.023,.001,.293,.478,.072,.074,gold)
# Bevels wrap the exposed rear plate when the model rolls sideways.
point,cast=relief((0,.095,-.022),(1,0,0),(0,0,1))
cast(octagon(0,0,.052,.054,.009),-.009,.003,steel,.003)
cast(octagon(0,0,.047,.05,.009),.003,.004,bronze)
cast(octagon(0,0,.044,.047,.008),.004,.006,ink)
for side in [-1,1]:
    for j in [-1,1]:
        stud(point,.036*side,.039*j,.006,.0044)
    for j in range(6):
        x=side*(.004+j*.006)
        cast(octagon(x,0,.0024,.042-j*.002,.002),.006,.008,steel)
    point_side,cast_side=relief((.054*side,.15,-.012),(0,side,0),(0,0,1))
    cast_side(octagon(0,0,.054,.048,.009),-.006,.002,steel,.003)
    cast_side(octagon(0,0,.05,.043,.007),.002,.003,bronze)
    cast_side(octagon(0,0,.048,.041,.007),.003,.005,ink)
    for j in range(-4,5):
        x=j*.009
        cast_side([(x-.004,-.026),(x+.002,-.026),(x+.008,.026),(x+.002,.026)],.005,.007,steel)
    for j in [-1,1]:
        for k in [-1,1]:
            stud(point_side,.04*j,.033*k,.005,.004)
part("Bastion")

# Recessed sliding top plate.
bar(0,.039,.159,.295,.042,.066,ink)
bar(0,.036,.165,.29,.065,.07,steel)
point,cast=relief((0,.16,.052),(1,0,0),(0,0,1))
cast(octagon(0,0,.042,.016,.005),-.004,.0035,bronze)
cast(octagon(0,0,.041,.014,.004),.0035,.005,steel)
cast(octagon(0,0,.038,.011,.003),.005,.0064,ink)
for k in [-1,1]:
    stud(point,k*.031,0,.0065,.005)
    bar(k*.035,.0018,.161,.287,.069,.072,ink)
point,cast=relief((0,.21,.07),(1,0,0),(0,1,0))
for k in [-1,1]:
    for y in [-.034,.061]:stud(point,k*.027,y,0,.0036)
cast(octagon(0,.045,.026,.016,.003),0,.002,ink)
for i in range(5):
    cast(octagon(0,.034+i*.005,.024,.0017,.001),.002,.003,steel)
part("Crest")
disk(point,0,0,[(0,.017),(.003,.017),(.004,.015)],ink,32)
disk(point,0,0,[(.004,.013),(.006,.011)],steel,24)
disk(point,0,0,[(.006,.006),(.0064,.005)],rune,6)
part("Cap", (0,.21,.08))

# Separate artwork for the M16 only. The shared Veil stays unchanged.
along(0,0,[(-.018,.042),(.009,.058),(.051,.059),(.057,.055),(.295,.055),(.317,.053),(.325,.048)],ink,48)
along(0,0,[(.058,.055),(.062,.056),(.273,.056),(.276,.055)],azure,48)
for j in range(36):
    a=tau*j/36
    dx,dz=.058*cos(a),.058*sin(a)
    tube([(dx,.016,dz),(dx,.048,dz)],[.0019,.0019],steel,5,0)
part("Veil")

bar(0,.038,.391,.49,-.231,-.059,steel)
bar(0,.041,.388,.494,-.224,-.206,bronze)
for side in [-1,1]:
    for i in range(4):
        y=.401+i*.022
        bar(.039*side,.003,y,y+.011,-.2,-.091,ink)
    bar(.039*side,.003,.399,.484,-.092,-.085,rune)
    point,cast=relief((.042*side,.44,-.149),(0,side,0),(0,0,1))
    for j in range(4):
        x=-.033+j*.022
        cast(octagon(x,0,.004,.046,.003),-.0007,.0014,steel)
    for k in [-1,1]:
        bar(.039*side,.0035,.394,.487,-.15+.052*k,-.146+.052*k,bronze)
        for j in [-1,1]:
            stud(point,.036*j,.052*k,.0006,.0032)
    cast(octagon(0,0,.027,.02,.006),.0014,.003,bronze)
    cast(octagon(0,0,.025,.018,.006),.003,.004,ink)
point,cast=relief((0,.391,-.145),(1,0,0),(0,0,1))
cast(octagon(0,0,.034,.057,.006),-.002,.002,bronze)
cast(octagon(0,0,.031,.054,.006),.002,.003,ink)
for j in range(-3,4):
    x=.008*j
    cast(octagon(x,0,.003,.049-abs(j)*.002,.002),.003,.005,steel)
part("Cell")
# Split the inherited glove animation into fabric, palm and curled fingers.
# Blender coordinates: the camera looks along +Y. All hand meshes use the
# common origin, so the wrist and knuckle pivots stay in animation space.
cloth, leather = "303332", "222121"

def soft_part(name):
    obj = mesh(name)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    verts.clear()
    faces.clear()
    cols.clear()
    mats.clear()

def skin(rows, count, sample):
    """Sweep a closed surface with continuous normals across its long seam."""
    first = len(verts)
    for row in range(rows):
        for j in range(count):
            vertex, color, shade = sample(row, tau*j/count)
            verts.append(vertex)
            if row:
                a = first + count*(row-1)+j
                b = first + count*(row-1)+(j+1)%count
                face([a,b,b+count,a+count],color,shade)
    face(list(range(first,first+count))[::-1],color,.64)
    face(list(range(len(verts)-count,len(verts))),color,.64)

def sleeve(elbow,wrist):
    # Slanted compression folds end on the inside of the elbow. Their crests
    # and valleys die away across the fabric instead of encircling the arm.
    axis = (wrist-elbow).normalized()
    v = axis.cross(V((1,0,0))).normalized()
    u = v.cross(axis)
    folds = [(.24,1.58,.11,.015,.045),(.38,2.1,-.12,.012,.042),
             (.49,1.26,.105,.013,.046),(.61,2.54,-.078,.011,.036),
             (.68,1.12,-.093,.012,.032),(.78,1.98,.079,.011,.027),
             (.84,2.76,-.062,.009,.028),(.89,1.18,.042,.007,.021),
             (.45,-1.7,-.14,.013,.063),(.72,-.3,.092,.012,.044)]
    def sample(i,a):
        t=i/80
        radius=.108-.039*t+.009*sin(pi*t)
        radius+=.003*sin(5*a+3*t)+.0022*sin(9*a-4*t)+.002*cos(3*a+9*t)
        shade=1.
        for center,angle,slope,height,width in folds:
            d=(t-center-slope*sin(a-angle))/width
            strength=math.exp(2.6*(cos(a-angle)-1))
            valley=strength*math.exp(-d*d)
            crest=strength*math.exp(-.6*(d-1.42)**2)
            radius+=height*(crest-valley)
            shade+=.075*crest-.28*valley
        # A pressed longitudinal seam in the same fabric.
        seam=abs(a-2.37-.13*sin(3*t))
        radius+=.0019*math.exp(-((seam-.071)/.043)**2)
        shade-=.22*math.exp(-(seam/.043)**2)
        if i>=78:
            radius-=(0,.004,.014)[i-78]
        pos=elbow.lerp(wrist,t*(.949+.011*sin(3*a)))-axis*.003
        return pos+radius*(u*cos(a)+v*.91*sin(a)),cloth,shade
    skin(81,64,sample)

# Keep the original Sentinel glove proportions and finger placement from
# hero_asset.py. The sleeve replaces the original plated forearm only.
for side in [-1,1]:
    start=V((side*.43,.065,-.318))
    wrist=V((-.133,.594,-.099) if side<0 else (.067,.278,-.149))
    palm=V((-.069,.625,-.059) if side<0 else (.029,.332,-.097))
    sleeve(start,wrist)
    if side<0:
        soft_part("Gauntlet")
    tube([start.lerp(wrist,.87),wrist,palm],[.048,.060,.061],leather,15,.07)
    tube([wrist,palm,palm+V((.022,.025,.014))],[.067,.07,.054],leather,14)
    if side<0:
        tube([(-.106,.565,-.074),(-.086,.558,-.018),(-.067,.584,.016),(-.048,.593,.043)],
             [.026,.026,.023,.013],leather)
        rod((-.082,.558,-.015),(-.071,.573,.005),.025,"191a1b",.96)
        soft_part("Palm")
        for j in range(4):
            y=.564+j*.03
            tube([(-.094,y,-.089),(-.052,y,-.099),(.028,y,-.082),(.062,y,-.048)],
                 [.016,.017,.016,.012],leather)
            rod((-.084,y,-.087),(-.058,y,-.092),.017,"191a1b",.96)
        soft_part("Fingers")
    else:
        for j in range(4):
            z=-.084-j*.024
            tube([(.053,.302,z),(.041,.359,z),(-.017,.362,z),(-.038,.329,z)],
                 [.016,.017,.016,.013],leather)
        tube([(.047,.285,-.13),(.057,.289,-.046),(.065,.359,-.02)],[.024,.027,.014],leather)
        soft_part("Grip")
save("arena/arsenal/22")
