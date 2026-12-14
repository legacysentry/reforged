import bpy as b, math, random as r,numpy as np
from mathutils import Vector as V
from math import sin,cos,pi,tau
r.seed(34)
u=r.uniform
def reset():
 b.ops.wm.read_factory_settings(use_empty=True)
 global verts,faces,cols,mats,groups,bone
 verts=[];faces=[];cols=[];groups={};bone='';mats={}
reset()
def rgb(c):
 return tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))
def face(ids,c,k):
 faces.append(ids);cols.append((c[6:],tuple(v*k for v in rgb(c))+(1,)))
fine=False
def tube(points,radii,c,n=8,j=.08,flat=1,a=0):
 pts=list(map(V,points));start=len(verts)
 if fine and c[6:]!='E':
  n=max(n,18 if max(radii)>.18 else 10)
  j*=.21
  # support rings roll off the lips of cast pieces
  for i,t in [(0,1),(-1,-2)]:
   w=radii[i]
   if w<.04:continue
   f=min(.18,.022/max(.001,(pts[t]-pts[i]).length))
   mid=pts[i].lerp(pts[t],f)
   radii[i]*=.9
   pts.insert(1 if i==0 else -1,mid)
   radii.insert(1 if i==0 else -1,w)
 elif not fine and max(radii)>.43 and j>.14:
  n=max(n,12)
 d=(pts[-1]-pts[0]).normalized()
 x=V((1,0,0)) if abs(d.x)<.85 else V((0,1,0))
 y=d.cross(x).normalized();x=y.cross(d)
 wob=[u(1-j,1+j) for i in range(n)]
 for h,(p,w) in enumerate(zip(pts,radii)):
  for i in range(n):
   t=tau*i/n+a
   verts.append(p+(x*cos(t)+y*sin(t)*flat)*w*wob[i]*u(1-j*.35,1+j*.35))
   m=start+n*h+i;l=start+n*h+(i+1)%n
   if h:face([m-n,l-n,l,m],c,u(.981,1.019)*(.88+.12*h/(len(pts)-1)))
 face(list(range(start,start+n))[::-1],c,.7);face(list(range(len(verts)-n,len(verts))),c,1.14)
 if bone:groups.setdefault(bone,[]).extend(range(start,len(verts)))
def ring(x,y,z,profile,c,n=10,j=.04,flat=1,a=0):
 tube([(x,y,z+h) for h,w in profile],[w for h,w in profile],c,n,j,flat,a)
def rock(x,y,z,w,h,c,n=7,j=.24,flat=1):
 ring(x,y,z,[(0,w*.71),(h*.26,w),(h*.78,w*.88),(h,w*.5)],c,n,j,flat,u(0,6))
def rod(p,q,w,c,e=.65,n=6):
 tube([p,q],[w,w*e],c,n)
def mesh(name):
 m=b.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update()
 ob=b.data.objects.new(name,m);b.context.collection.objects.link(ob)
 att=m.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
 for p,(key,col) in zip(m.polygons,cols):
  p.use_smooth=key!='E'
  if key not in mats:
   mat=b.data.materials.new(name+key);mat.use_nodes=True
   tree=mat.node_tree;bs=tree.nodes.get('Principled BSDF')
   bs.inputs['Metallic'].default_value=.55 if key=='M' else 0
   bs.inputs['Roughness'].default_value=.38 if key=='M' else .87
   if key=='E':
    bs.inputs['Emission Color'].default_value=col;bs.inputs['Emission Strength'].default_value=4
   mats[key]=len(m.materials);m.materials.append(mat)
  p.material_index=mats[key]
 att.data.foreach_set('color',np.repeat(np.array([c for _,c in cols],dtype='f'),[len(f) for f in faces],axis=0).flatten())
 for g,ids in groups.items():ob.vertex_groups.new(name=g).add(ids,1,'REPLACE')
 return ob
def save(name):
 b.ops.export_scene.gltf(filepath=__import__('os').path.abspath(name+'.glb'),export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_animations=bool(groups),export_force_sampling=True)
 reset()
stone='777882';dark='343346';gold='d8a557M';iron='474458M';cyan='53ffffE';fire='ff6719E'
if "watcher" in __import__("sys").argv:
 fine=True
 exec(compile(open("arena/watcher.py").read(),"arena/watcher.py","exec"))
 __import__("sys").exit(0)
