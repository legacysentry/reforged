"""Blender -b --factory-startup -P arena/buildings.py -- iris"""

def heraldic_iris():
    # Draw in front elevation. Blender Z becomes the outward local Y in Godot.
    soot, steel, plate = '18151aM','39373dM','50494aM'
    edge, gilt, wine = '986141M','dba763M','78282bM'
    def point(x,y,z):
        return V((x,y,z))*.001

    def finish(name):
        emit(name)
        for poly in b.data.objects[name].data.polygons:
            poly.use_smooth=False

    def relief(outline,back,front,color,bevel=0,rim=edge):
        if sum(x*v-y*u for (x,y),(u,v) in zip(outline,outline[1:]+outline[:1]))<0:
            outline=outline[::-1]
        n=len(outline)
        start=len(verts)
        for z in [back,front-bevel]:
            verts.extend(point(x,y,z) for x,y in outline)
        face(list(range(start,start+n))[::-1],color,.6)
        for i in range(n):
            j=(i+1)%n
            face([start+i,start+j,start+j+n,start+i+n],color,.76)
        top=start+n
        if bevel:
            for i,(x,y) in enumerate(outline):
                p=V((x,y))
                a=(p-V(outline[i-1])).normalized()
                d=(V(outline[(i+1)%n])-p).normalized()
                v=(a+d)*bevel/max(.35,1+a.dot(d))
                verts.append(point(x-v.y,y+v.x,front))
                j=(i+1)%n
                face([top+i,top+j,top+j+n,top+i+n],rim,u(.73,1.08))
            top+=n
        face(list(range(top,top+n)),color,1.)

    def block(x,y,w,h,cut,z0,z1,color,bev=2,rim=edge):
        l,r=x-w/2,x+w/2
        t,k=y+h/2,y-h/2
        relief([(l+cut,k),(r-cut,k),(r,k+cut),(r,t-cut),(r-cut,t),
                (l+cut,t),(l,t-cut),(l,k+cut)],z0,z1,color,bev,rim)

    def stud(x,y,z,w=4):
        for size,h,c in [(w*1.35,1,soot),(w,2.7,edge),(w*.48,2.9,soot)]:
            ring(x*.001,y*.001,z*.001,[(0,size*.001),(h*.001,size*.00091)],c,6,0)

    def band(inner,outer,back,front,c,lo=0,hi=tau,n=40,lip=edge):
        start=len(verts)
        bevel=min(1.6,(outer-inner)*.28)
        for i in range(n+1):
            a=lo+(hi-lo)*i/n
            for radius,z in [(outer,back),(outer,front-bevel),(outer-bevel,front),
                             (inner+bevel,front),(inner,front-bevel),(inner,back)]:
                verts.append(point(radius*cos(a),radius*sin(a),z))
            k=start+6*i
            if i:
                for j,col in enumerate([c,lip,c,lip,soot]):
                    face([k+j-6,k+j,k+j+1,k+j-5],col,1.)
        if hi-lo<tau:
            face(list(range(start,start+6)),c,.7)
            face(list(range(k,k+6))[::-1],c,.7)

    block(0,0,254,248,35,-103,-79,soot,4,steel)
    for s in (-1,1):
        for t in (-1,1):
            block(s*112,t*110,64,69,13,-104,-72,steel,4)
            stud(s*119,t*120,-72,8)
    block(0,0,258,227,48,-82,35,soot,6,steel)
    for z in (-64,-45,-26):
        block(0,0,266,233,46,z,z+9,steel,2,plate)
    block(0,0,270,240,46,-7,42,steel,4)
    block(0,0,258,228,48,42,46,soot,2,plate)
    for s in (-1,1):
        block(s*137,0,39,86,8,-51,38,plate,3)
        block(s*139,0,26,65,4,38,42,soot,1,steel)
        for y in (-18,0,18):
            block(s*139,y,20,11,2,42,44,wine,1,steel)
        for y in (-36,36):
            stud(s*137,y,38,2.6)
        # Broken shoulders and a raised crown.
        relief([(s*x,y) for x,y in [(13,86),(46,62),(68,41),(99,41),(124,64),
               (82,111),(21,111)]],43,60,plate,3)
        stud(s*80,92,60)
        stud(s*105,67,60)
        block(s*84,-80,70,53,14,39,58,steel,3)
        stud(s*102,-79,58)
        for y in (-25,-9,7,23):
            block(s*102,y,37,10,3,46,50,plate,1,steel)
    block(0,116,111,34,10,-54,32,steel,3)
    block(0,106,100,30,7,32,57,plate,3)
    block(0,106,74,14,4,57,59,soot,1,steel)
    block(0,-95,127,57,16,41,66,plate,3)
    for s in (-1,1):
        stud(s*48,-95,66)
    relief([(-16,-107),(0,-79),(16,-107)],66,67,gilt)
    relief([(-11,-104),(0,-85),(11,-104)],67,68,soot)
    relief([(-2,-93),(2,-93),(0,-100)],68,69,gilt)
    # Oxblood escutcheon with a gilt, winged heraldic beast.
    shield=[(-130,78),(-116,92),(-68,92),(-55,79),(-55,-25),(-111,-83),(-130,-83)]
    relief(shield,48,74,steel,4)
    relief([(-125,76),(-114,86),(-70,86),(-61,76),(-61,-23),(-113,-77),(-125,-77)],74,76,wine,1.6)
    for x,y in [(-116,76),(-70,76),(-116,-66),(-70,-18)]:
        stud(x,y,76,3)
    def crest(points):
        relief([(x-93,y+15) for x,y in points],76,77.4,gilt)
    for s in (-1,1):
        crest([(s*x,y) for x,y in [(1,10),(15,25),(26,48),(25,29),(19,19),
               (27,29),(24,17),(14,9),(24,14),(20,6),(7,0)]])
        crest([(s*x,y) for x,y in [(2,0),(16,-9),(23,-4),(20,-13),(13,-14),(0,-6)]])
    crest([(-6,4),(-2,17),(-6,29),(-16,28),(-12,35),(-4,37),(3,43),(1,35),
           (8,31),(4,29),(9,20),(5,18),(10,9),(6,-6),(0,-14),(-6,-19),
           (-5,-28),(-13,-36),(-10,-29),(-13,-20),(-8,-9)])
    crest([(-6,-8),(5,-16),(13,-16),(10,-24),(-2,-21),(-11,-13)])
    crest([(-5,-6),(-16,-17),(-23,-16),(-26,-9),(-23,-3),(-20,-8),(-22,-12),(-18,-14),(-7,-3)])
    band(49,75,46,64,soot,lip=plate)
    band(47,64,64,73,steel)
    band(22,48,62,75,soot,lip=steel)
    band(19,31,75,88,wine,lip=edge)
    band(14,22,82,91,steel)
    finish('Socket')
    for i in range(12):
        a=i*tau/12
        band(49,65,72,83,plate if i%3 else steel,a+.019,a+tau/12-.019,5)
        if i%3==0:
            stud(57*cos(a+.26),57*sin(a+.26),83,2.6)
    finish('Bezel')
    ring(0,0,0,[(.084,.015),(.092,.014),(.097,.009),(.099,.002)],fire,32,0)
    band(33,35,75,76,fire,lip=fire)
    finish('Iris')
    for i in range(3):
        for s in (-1,1):
            block(s*139,18-i*18,16,7,2,44,46,fire,1,fire)
        block(20*(i-1),106,15,7,2,59,61,fire,1,fire)
        finish('Lamp'+str(i))
    save('arena/building_iris')

heraldic_iris()
